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
import TLSUI
import Localization

@main
struct TLSInspectorApp: App {
#if os(iOS)
    @UIApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
#else
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
#endif

    var body: some Scene {
        WindowGroup {
            MainView()
        }
#if os(macOS)
        WindowGroup("Certificate", id: "result", for: UUID.self) { $id in
            InspectionResultWindow(id: id)
        }
        .defaultSize(width: 900, height: 700)
        .restorationBehavior(.disabled)

        // Not a `Settings` scene: SwiftUI keeps those fixed-size. ⌘, is re-pointed here by `OptionsCommands`.
        Window(Localize.options(), id: "options") {
            OptionsView()
                .frame(minWidth: 520, minHeight: 480)
        }
        .defaultSize(width: 640, height: 700)
        .restorationBehavior(.disabled)
        .commands {
            OptionsCommands()
        }
#endif
    }
}

#if os(macOS)
/// Replaces the standard Settings menu item (⌘,) so it opens the Options window.
struct OptionsCommands: Commands {
    @Environment(\.openWindow) private var openWindow

    var body: some Commands {
        CommandGroup(replacing: .appSettings) {
            Button(Localize.options() + "…") {
                openWindow(id: "options")
            }
            .keyboardShortcut(",", modifiers: .command)
        }
    }
}
#endif
