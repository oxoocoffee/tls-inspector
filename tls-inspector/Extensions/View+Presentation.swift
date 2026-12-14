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

extension View {
    /// Full-screen cover on iOS; a regular sheet on macOS, which has no full-screen covers.
    @ViewBuilder
    func fullScreenCoverOrSheet<Content: View>(isPresented: Binding<Bool>, @ViewBuilder content: @escaping () -> Content) -> some View {
#if os(iOS)
        self.fullScreenCover(isPresented: isPresented, content: content)
#else
        self.sheet(isPresented: isPresented) {
            content().resizableSheetFrame()
        }
#endif
    }

    @ViewBuilder
    func fullScreenCoverOrSheet<Item: Identifiable, Content: View>(item: Binding<Item?>, @ViewBuilder content: @escaping (Item) -> Content) -> some View {
#if os(iOS)
        self.fullScreenCover(item: item, content: content)
#else
        self.sheet(item: item) { value in
            content(value).resizableSheetFrame()
        }
#endif
    }
}

extension View {
    /// `onChange` without the old-value parameter, using the non-deprecated form where available (iOS 15 still needs the old one).
    @ViewBuilder
    func onValueChange<V: Equatable>(of value: V, perform action: @escaping () -> Void) -> some View {
        if #available(iOS 17, macOS 14, *) {
            self.onChange(of: value) { action() }
        } else {
            self.onChange(of: value) { _ in action() }
        }
    }
}

#if os(macOS)
extension View {
    /// A flexible frame lets the user resize the sheet; ideal size is the starting size.
    func resizableSheetFrame() -> some View {
        self.frame(minWidth: 600, idealWidth: 900, maxWidth: .infinity,
                   minHeight: 500, idealHeight: 700, maxHeight: .infinity)
    }
}
#endif
