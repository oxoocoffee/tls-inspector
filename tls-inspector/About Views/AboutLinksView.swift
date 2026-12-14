// TLS Inspector
// Copyright (C) Ian Spence and other TLS Inspector Contributors
//
// This program is free software: you can redistribute it and/or modify
// it under the terms of the GNU General Public License as published by
// the Free Software Foundation, either version 3 of the License, or
// (at your option) any later version.
//
// This program is distributed in the hope that it will be useful,
// but WITHOUT ANY WARRANTY; without even the implied warranty of
// MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
// GNU General Public License for more details.
//
// You should have received a copy of the GNU General Public License
// along with this program.  If not, see <https://www.gnu.org/licenses/>.

import SwiftUI
import TLSKit
import Localization
import TLSUI

/// The About screen's list of links: the UIKit table on iOS, a SwiftUI list on macOS.
struct AboutLinksView: View {
    var body: some View {
#if os(iOS)
        AboutTableViewRepresentable()
#else
        AboutListView()
#endif
    }
}

#if os(macOS)
import WebKit

private struct LicensesWebView: NSViewRepresentable {
    let fileURL: URL

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeNSView(context: Context) -> WKWebView {
        let webView = WKWebView()
        webView.navigationDelegate = context.coordinator
        webView.loadFileURL(fileURL, allowingReadAccessTo: fileURL.deletingLastPathComponent())
        return webView
    }

    func updateNSView(_ nsView: WKWebView, context: Context) {}

    final class Coordinator: NSObject, WKNavigationDelegate {
        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            LogWriter.shared.write(.Debug, message: "[\(#fileID):\(#line)] Licenses page loaded")
        }

        func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
            LogWriter.shared.write(.Error, message: "[\(#fileID):\(#line)] Licenses page failed: \(error)")
        }

        func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
            LogWriter.shared.write(.Error, message: "[\(#fileID):\(#line)] Licenses page failed to start: \(error)")
        }

        func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
            LogWriter.shared.write(.Error, message: "[\(#fileID):\(#line)] Licenses web process terminated")
        }
    }
}

private struct LicensesItem: Identifiable {
    let url: URL
    var id: URL { url }
}

private struct LicensesView: View {
    @Environment(\.dismiss) private var dismiss
    let fileURL: URL

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text("Open Source Licenses & Attributions").font(.headline)
                Spacer()
                Button(Localize.dismiss()) { dismiss() }
                    .keyboardShortcut(.cancelAction)
            }
            .padding()
            LicensesWebView(fileURL: fileURL)
        }
        .frame(minWidth: 560, idealWidth: 800, maxWidth: .infinity, minHeight: 480, idealHeight: 640, maxHeight: .infinity)
    }
}

private struct AboutListView: View {
    @Environment(\.openURL) private var openURL
    @State private var licenses: LicensesItem?

    private let appVersion = (Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String) ?? "Unknown"
    private let appBuild = (Bundle.main.infoDictionary?[kCFBundleVersionKey as String] as? String) ?? "Unknown"
    private let campaignId = "crash-override"
    private let dnsInspectorAppId = 6470965982
    private let projectURL = URL(string: "https://tlsinspector.com/")!
    private let projectContributeURL = URL(string: "https://tlsinspector.com/github")!
    private let mastodonURL = URL(string: "https://infosec.exchange/@tlsinspector")!
    private let blueskyURL = URL(string: "https://bsky.app/profile/tlsinspector.com")!

    private func storeURL(_ productId: Int) -> URL {
        URL(string: "https://apps.apple.com/app/id\(productId)?ct=\(campaignId)")!
    }

    private func linkRow(_ text: String, image: Image, url: URL) -> some View {
        Button {
            openURL(url)
        } label: {
            Label { Text(text) } icon: { image.resizable().scaledToFit().frame(width: 20, height: 20) }
        }
        .buttonStyle(.plain)
    }

    var body: some View {
        List {
            Section {
                ShareLink(item: projectURL) {
                    Label(Localize.sharetlsinspector(), systemImage: "square.and.arrow.up")
                }
                .buttonStyle(.plain)
                linkRow(Localize.rateinappstore(), image: Image(systemName: "star.fill"), url: storeURL(appId))
            } header: {
                Text(Localize.sharefeedback())
            } footer: {
                Text(Localize.appversionbuildopensslversioncurlversion(version: appVersion, build: appBuild, opensslversion: Versions.openssl.string, curlversion: Versions.curl.string))
            }
            Section(Localize.followus()) {
                linkRow(Localize.followusonmastodon(), image: Image(.mastodon), url: mastodonURL)
                linkRow(Localize.followusonbluesky(), image: Image(.bluesky), url: blueskyURL)
            }
            Section(Localize.getinvolved()) {
                linkRow(Localize.contributetotlsinspector(), image: Image(systemName: "terminal"), url: projectContributeURL)
                Button {
                    if let url = Bundle.main.url(forResource: "attr", withExtension: "html") {
                        licenses = LicensesItem(url: url)
                    }
                } label: {
                    Label(Localize.opensourcelicensesattributions(), systemImage: "heart.fill")
                }
                .buttonStyle(.plain)
            }
            Section {
                linkRow("DNS Inspector", image: Image(.dnsInspector), url: storeURL(dnsInspectorAppId))
            } header: {
                Text(Localize.morefromthedeveloper())
            } footer: {
                Text(Localize.licensefooter())
            }
            Section {} footer: {
                Text("🏳️‍⚧️ Trans Rights!")
            }
        }
        .sheet(item: $licenses) { item in
            LicensesView(fileURL: item.url)
        }
    }
}
#endif
