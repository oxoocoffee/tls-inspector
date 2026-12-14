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
MAKE_DMG=0
IDENTITY_ARG=""

usage() {
    cat <<USAGE
Usage: $0 [--cert-local] [--identity NAME] [--debug] [--dmg] [--clean] [-h]
  --cert-local     require a locally installed signing identity
  --identity NAME  use the installed identity matching NAME
  --debug          build the Debug configuration (default: Release)
  --clean          remove build artifacts (build/, SwiftPM .build dirs, DerivedData) and exit
  --dmg            also package the app into build/TLS-Inspector-<version>.dmg
USAGE
}

while [ $# -gt 0 ]; do
    case "$1" in
        --cert-local) CERT_LOCAL=1 ;;
        --identity)   IDENTITY_ARG="${2:?--identity needs a value}"; shift ;;
        --debug)      CONFIG=Debug ;;
        --dmg)        MAKE_DMG=1 ;;
        --clean)
            rm -rf build tlskit/.build tlsui/.build "$HOME"/Library/Developer/Xcode/DerivedData/tls-inspector-*
            find . -name .DS_Store -not -path './.git/*' -delete
            echo "Cleaned build artifacts."; exit 0 ;;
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

if [ "$MAKE_DMG" -eq 1 ]; then
    VERSION=$(/usr/libexec/PlistBuddy -c 'Print CFBundleShortVersionString' "$OUT/TLS Inspector.app/Contents/Info.plist")
    DMG="$OUT/TLS-Inspector-$VERSION.dmg"
    STAGE=$(mktemp -d)
    trap 'rm -rf "$STAGE"' EXIT
    cp -R "$OUT/TLS Inspector.app" "$STAGE/"
    ln -s /Applications "$STAGE/Applications"
    ICON=$(find "$OUT/TLS Inspector.app/Contents/Resources" -maxdepth 1 -name '*.icns' -print -quit)
    [ -n "$ICON" ] && cp "$ICON" "$STAGE/.VolumeIcon.icns"
    rm -f "$DMG" "$OUT/rw.dmg"
    hdiutil create -quiet -volname "TLS Inspector" -srcfolder "$STAGE" -format UDRW -ov "$OUT/rw.dmg"
    if [ -n "$ICON" ]; then
        RW=$(mktemp -d)
        hdiutil attach -quiet -nobrowse -mountpoint "$RW" "$OUT/rw.dmg"
        SetFile -a C "$RW"
        hdiutil detach -quiet "$RW"
    fi
    hdiutil convert -quiet "$OUT/rw.dmg" -format UDZO -o "$DMG"
    rm -f "$OUT/rw.dmg"
    # File icon in Finder (extended attribute: local to this Mac, lost when the file is copied elsewhere).
    [ -n "$ICON" ] && ICON_PATH="$PWD/$ICON" DMG_PATH="$PWD/$DMG" osascript -l JavaScript -e 'ObjC.import("AppKit"); var e=$.NSProcessInfo.processInfo.environment; $.NSWorkspace.sharedWorkspace.setIconForFileOptions($.NSImage.alloc.initWithContentsOfFile(e.objectForKey("ICON_PATH")), e.objectForKey("DMG_PATH"), 0)' >/dev/null 2>&1 || true
    hdiutil verify -quiet "$DMG"
    MNT=$(mktemp -d)
    hdiutil attach -quiet -readonly -nobrowse -mountpoint "$MNT" "$DMG"
    codesign --verify --deep --strict "$MNT/TLS Inspector.app" && echo "DMG app signature OK"
    [ -f "$MNT/.VolumeIcon.icns" ] && GetFileInfo -a "$MNT" | grep -q C && echo "DMG volume icon OK"
    hdiutil detach -quiet "$MNT"
    echo "Built: $PWD/$DMG"
fi
