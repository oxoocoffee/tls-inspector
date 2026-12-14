# Building TLS Inspector

This document will describe the process for building TLS Inspector.

# Requirements

- The latest release of Xcode
- An Apple Developer Membership (only required for distribution or installing on physical devices)
- [SwiftLint](https://github.com/realm/SwiftLint) (`brew install swiftlint`). It runs on every build and a missing install fails the build.
  To apply automatic fixes, run `swiftlint --fix` yourself and review the diff.

> [!NOTE]
> While it may be _possible_ to build the project on a virtual machine or "hackintosh", it is untested
and not _supported_. Furthermore, it may violate the Apple Developer rules to submit apps from unauthorized copies
of macOS.

# External Dependencies

## Certificate Transparancy Logs

The app depends on, but does not include in its source code, lists of certificate transparancy logs. This list is provided by Google on Github.

The first time you check out the app, or to update the list, run:

```bash
cd tlskit/Scripts
./update-ctlogs.sh ../Sources/TLSKit/External/CT-Logs
```

## Root CA Certificate Bundles

The app depends on, but does not include in its source code, collections of root CA certificates.

The first time you check out the app, or to update the list, run:

```bash
cd tlskit/Scripts
./update-rootca-bundles.sh ../Sources/TLSKit/External/Anchors
```

## Curl & OpenSSL

The first time you open the TLS Inspector project, Xcode will download the required libraries from our [dedicated repo](https://github.com/tls-inspector/tlskit-external-dependencies). Refer to that repo for build instructions.

# Building from the command line

iOS (simulator, no signing):

```bash
xcodebuild build -project tls-inspector.xcodeproj -scheme "TLS Inspector" \
    -destination 'generic/platform=iOS Simulator' CODE_SIGNING_ALLOWED=NO
```

Xcode may print an `IDESchemeActionsInvocationRecord ... missing operatingSystemVersion` line with the generic destination; it is harmless.

macOS 26 or later (native app, no signing):

```bash
xcodebuild build -project tls-inspector.xcodeproj -scheme "TLS Inspector" \
    -destination 'generic/platform=macOS' CODE_SIGNING_ALLOWED=NO
```

The macOS app is sandboxed (`tls-inspector/tls-inspector-macos.entitlements`: outgoing network and user-selected files). An unsigned build runs on the machine that built it. To sign it with your own identity, add `DEVELOPMENT_TEAM=<your team ID>` and, if needed, `PRODUCT_BUNDLE_IDENTIFIER=<your bundle ID>` to the command and drop `CODE_SIGNING_ALLOWED=NO`. The share extension is iOS-only.

# Configuring the Project

By default the project is configured to use the Development team and codesigning certificate for [Ian Spence](https://github.com/ecnepsnai).

Unless you're Ian Spence, you will need to change this to your own team and codesigning certificate (if applicable) to
deploy the app to a physical iOS device.

This requires that you have an Apple Developer Membership, which can be purchased here: https://developer.apple.com/programs/
