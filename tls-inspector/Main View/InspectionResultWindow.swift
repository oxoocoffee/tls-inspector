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

#if os(macOS)
import SwiftUI
import TLSKit
import TLSUI

/// Keeps inspection results alive while their windows are open. `WindowGroup(for:)` needs a
/// Codable value, which `InspectionResponse` is not, so windows carry the response's ID instead.
@MainActor
final class InspectionResultStore {
    static let shared = InspectionResultStore()
    private var responses: [UUID: InspectionResponse] = [:]

    func add(_ response: InspectionResponse) -> UUID {
        responses[response.id] = response
        return response.id
    }

    func response(for id: UUID) -> InspectionResponse? {
        responses[id]
    }
}

/// Content of a macOS inspection result window.
struct InspectionResultWindow: View {
    let id: UUID?

    var body: some View {
        Group {
            if let id, let response = InspectionResultStore.shared.response(for: id) {
                InspectionResponseView(response: response)
            } else {
                Text("This result is no longer available.")
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .frame(minWidth: 640, minHeight: 480)
    }
}
#endif
