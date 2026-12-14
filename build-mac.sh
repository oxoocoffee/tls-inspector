#!/bin/bash
# Build TLS Inspector as a signed native macOS app into ./build.
#
# Signing identity (no certificate is stored in this script):
#   default       auto-detect an installed local code-signing identity; if none is
#                 found, fall back to the signing settings in the Xcode project
#   --cert-local  require a local identity (error if none is installed)
#   --identity N  use the installed identity whose name contains N
# Overrides, highest first: --identity, $CODESIGN_IDENTITY / $DEVELOPMENT_TEAM,
# build-mac.local.env (untracked, may set those two variables).
set -euo pipefail
cd "$(dirname "$0")"

CONFIG=Release
CERT_LOCAL=0
IDENTITY_ARG=""

usage() {
    cat <<USAGE
Usage: $0 [--cert-local] [--identity NAME] [--debug] [-h]
  --cert-local     require a locally installed signing identity
  --identity NAME  use the installed identity matching NAME
  --debug          build the Debug configuration (default: Release)
USAGE
}

while [ $# -gt 0 ]; do
    case "$1" in
        --cert-local) CERT_LOCAL=1 ;;
        --identity)   IDENTITY_ARG="${2:?--identity needs a value}"; shift ;;
        --debug)      CONFIG=Debug ;;
        -h|--help)    usage; exit 0 ;;
        *) echo "Unknown option: $1" >&2; usage >&2; exit 2 ;;
    esac
    shift
done

[ -f build-mac.local.env ] && . ./build-mac.local.env
IDENTITY="${IDENTITY_ARG:-${CODESIGN_IDENTITY:-}}"
TEAM="${DEVELOPMENT_TEAM:-}"

# Auto-detect: prefer Apple Distribution, then Developer ID Application, then Apple Development.
if [ -z "$IDENTITY" ]; then
    LIST=$(security find-identity -v -p codesigning 2>/dev/null || true)
    for kind in "Apple Distribution" "Developer ID Application" "Apple Development"; do
        IDENTITY=$(printf '%s\n' "$LIST" | sed -n "s/.*\"\\($kind:.*\\)\".*/\\1/p" | head -n1)
        [ -n "$IDENTITY" ] && break
    done
fi

SIGN_ARGS=()
if [ -n "$IDENTITY" ]; then
    # Team ID is the OU of the certificate subject.
    if [ -z "$TEAM" ]; then
        TEAM=$(security find-certificate -c "$IDENTITY" -p 2>/dev/null \
            | openssl x509 -noout -subject -nameopt multiline 2>/dev/null \
            | awk -F'= *' '/organizationalUnitName/ {print $2; exit}')
    fi
    [ -n "$TEAM" ] || { echo "Could not determine team ID for '$IDENTITY'; set DEVELOPMENT_TEAM." >&2; exit 1; }
    echo "Signing with local identity: $IDENTITY (team $TEAM)"
    SIGN_ARGS=(CODE_SIGN_STYLE=Automatic "PROVISIONING_PROFILE_SPECIFIER=" "CODE_SIGN_IDENTITY=${IDENTITY%%:*}" "DEVELOPMENT_TEAM=$TEAM" -allowProvisioningUpdates)
elif [ "$CERT_LOCAL" -eq 1 ]; then
    echo "--cert-local: no local code-signing identity installed." >&2
    exit 1
else
    echo "No local identity found; using the project's signing settings."
fi

export PATH="$PATH:/opt/homebrew/bin"
command -v swiftlint >/dev/null || { echo "SwiftLint not installed: brew install swiftlint" >&2; exit 1; }

SCHEME="TLS Inspector (Release)"
[ "$CONFIG" = Debug ] && SCHEME="TLS Inspector"
OUT=build
rm -rf "$OUT/DerivedData" "$OUT/TLS Inspector.app"

xcodebuild build \
    -project tls-inspector.xcodeproj \
    -scheme "$SCHEME" \
    -configuration "$CONFIG" \
    -destination 'generic/platform=macOS' \
    -derivedDataPath "$OUT/DerivedData" \
    ${SIGN_ARGS[@]+"${SIGN_ARGS[@]}"} \
    | tail -n 25

APP=$(find "$OUT/DerivedData/Build/Products" -maxdepth 2 -name '*.app' -print -quit)
[ -n "$APP" ] || { echo "Build produced no .app" >&2; exit 1; }
cp -R "$APP" "$OUT/TLS Inspector.app"
codesign --verify --deep --strict "$OUT/TLS Inspector.app"
echo "Built: $PWD/$OUT/TLS Inspector.app"
codesign -dv "$OUT/TLS Inspector.app" 2>&1 | grep -E 'Identifier|Authority|TeamIdentifier' || true
