// swift-tools-version: 6.1

// TLSKit
// Copyright (C) Ian Spence and other TLSKit Contributors
// 
// This program is free software: you can redistribute it and/or modify
// it under the terms of the GNU Lesser General Public License as published by
// the Free Software Foundation, either version 3 of the License, or
// (at your option) any later version.
// 
// This program is distributed in the hope that it will be useful,
// but WITHOUT ANY WARRANTY; without even the implied warranty of
// MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
// GNU Lesser General Public License for more details.
// 
// You should have received a copy of the GNU Lesser General Public License
// along with this program.  If not, see <https://www.gnu.org/licenses/>.

import PackageDescription

let package = Package(
    name: "TLSKit",
    platforms: [
        .iOS(.v15),
        .macOS("26.0")
    ],
    products: [
        .library(
            name: "TLSKit",
            targets: ["TLSKit"]
        )
    ],
    dependencies: [
        .package(url: "https://github.com/oxoocoffee/tlskit-external-dependencies", revision: "137cc94dc6b4f5133aa431547aa54823c47b593c"),
        .package(url: "https://github.com/dns-inspector/dnskit", revision: "1277f41964f29c4b088815fdc98d2b358a2c163e"),
    ],
    targets: [
        .target(
            name: "TLSKit",
            dependencies: [
                .product(name: "OpenSSL", package: "tlskit-external-dependencies"),
                .product(name: "Curl", package: "tlskit-external-dependencies"),
                .product(name: "DNSKit", package: "dnskit"),
            ],
            exclude: [
                "External/Anchors/apple_ca_bundle.pem.mldsa.sig",
                "External/Anchors/bundle_metadata.json.mldsa.sig",
                "External/Anchors/bundle_version.txt",
                "External/Anchors/google_ca_bundle.pem.mldsa.sig",
                "External/Anchors/microsoft_ca_bundle.pem.mldsa.sig",
                "External/Anchors/mldsa_signing_key.pem",
                "External/Anchors/mozilla_ca_bundle.pem.mldsa.sig",
                "External/Anchors/tlsinspector_ca_bundle.pem.mldsa.sig",
                "External/CT-Logs/ct_log_list_pubkey.pem",
                "External/CT-Logs/ct_log_version.txt",
            ],
            resources: [
                .copy("External/Anchors/apple_ca_bundle.pem"),
                .copy("External/Anchors/google_ca_bundle.pem"),
                .copy("External/Anchors/microsoft_ca_bundle.pem"),
                .copy("External/Anchors/mozilla_ca_bundle.pem"),
                .copy("External/Anchors/tlsinspector_ca_bundle.pem"),
                .copy("External/Anchors/bundle_metadata.json"),
                .copy("External/CT-Logs/ct_log_list.min.json"),
            ],
            linkerSettings: [
                .linkedLibrary("z"),
                .linkedFramework("SystemConfiguration", .when(platforms: [.macOS]))
            ]
        ),
        .testTarget(
            name: "TLSKitTests",
            dependencies: [
                "TLSKit",
                .product(name: "OpenSSL", package: "tlskit-external-dependencies"),
                .product(name: "Curl", package: "tlskit-external-dependencies"),
            ],
            exclude: [
                "TestServer/"
            ],
            linkerSettings: [
                .linkedLibrary("z"),
                .linkedFramework("SystemConfiguration", .when(platforms: [.macOS]))
            ]
        )
    ]
)
