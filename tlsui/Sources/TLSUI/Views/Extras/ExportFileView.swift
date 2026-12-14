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
import Localization

public struct ExportFileView<Label: View>: View {
    private let fileUrl: URL
    private let label: Label
    @State private var showShareSheet = false

    public init(fileUrl: URL, @ViewBuilder label: () -> Label) {
        self.fileUrl = fileUrl
        self.label = label()
    }

    public var body: some View {
        #if os(iOS)
        Group {
            if #available(iOS 16.0, *) {
                ShareLink(item: fileUrl) {
                    self.label
                }
            } else {
                Button {
                    self.showShareSheet = true
                } label: {
                    self.label
                }
            }
        }
        .sheet(isPresented: $showShareSheet) {
            ExportSheet(activityItems: [fileUrl])
        }
        #else
        Button {
            MacExport.save(fileUrl)
        } label: {
            self.label
        }
        #endif
    }
}

#if os(iOS)
// Apple added ShareLink in iOS 16, so we need to break out to add support for iOS 15 by falling back
// to using a share sheet
internal struct ExportSheet: UIViewControllerRepresentable {
    let activityItems: [URL]
    let applicationActivities: [UIActivity]? = nil

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(
            activityItems: activityItems,
            applicationActivities: applicationActivities
        )
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}
#endif

extension String {
    /// A file name stem made of letters, digits, dot, dash and underscore.
    func fileNameSafe(fallback: String) -> String {
        let cleaned = String(unicodeScalars.map { scalar in
            CharacterSet.alphanumerics.contains(scalar) || "._-".unicodeScalars.contains(scalar) ? Character(scalar) : "-"
        }).trimmingCharacters(in: CharacterSet(charactersIn: "-."))
        return cleaned.isEmpty ? fallback : cleaned
    }
}

extension View {
    /// Hands an exported temporary file to the user: the share sheet on iOS, a Save dialog on macOS.
    /// Set the binding to a file URL to start; it is reset to nil when done.
    func exportSheet(url: Binding<URL?>) -> some View {
        #if os(iOS)
        self.sheet(isPresented: .init(get: {
            return url.wrappedValue != nil
        }, set: { _ in
            url.wrappedValue = nil
        })) {
            if let exportedUrl = url.wrappedValue {
                ExportSheet(activityItems: [exportedUrl])
            }
        }
        #else
        self.onChange(of: url.wrappedValue) { _, newValue in
            guard let newValue else { return }
            MacExport.save(newValue)
            url.wrappedValue = nil
        }
        #endif
    }
}

#if os(macOS)
import AppKit

internal enum MacExport {
    /// Asks the user where to save a copy of the file.
    @MainActor
    static func save(_ source: URL) {
        let panel = NSSavePanel()
        panel.nameFieldStringValue = source.lastPathComponent
        panel.canCreateDirectories = true
        let handler: (NSApplication.ModalResponse) -> Void = { response in
            guard response == .OK, let destination = panel.url else { return }
            do {
                if FileManager.default.fileExists(atPath: destination.path) {
                    try FileManager.default.removeItem(at: destination)
                }
                try FileManager.default.copyItem(at: source, to: destination)
            } catch {
                LogWriter.shared.write(.Error, message: "[\(#fileID):\(#line)] Failed to save exported file: \(error)")
            }
        }
        if let window = NSApp.keyWindow {
            panel.beginSheetModal(for: window, completionHandler: handler)
        } else {
            handler(panel.runModal())
        }
    }
}
#endif
