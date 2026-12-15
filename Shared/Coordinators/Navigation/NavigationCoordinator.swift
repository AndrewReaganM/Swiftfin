//
// Swiftfin is subject to the terms of the Mozilla Public
// License, v2.0. If a copy of the MPL was not distributed with this
// file, you can obtain one at https://mozilla.org/MPL/2.0/.
//
// Copyright (c) 2026 Jellyfin & Jellyfin Contributors
//

import SwiftUI

@MainActor
final class NavigationCoordinator: ObservableObject {

    struct PresentedRoute: Identifiable {

        let route: NavigationRoute
        let coordinator: NavigationCoordinator

        var id: String {
            route.id
        }
    }

    @Published
    var path: [NavigationRoute] = []

    @Published
    var presentedSheet: PresentedRoute?
    @Published
    var presentedFullScreen: PresentedRoute?

    private weak var parent: NavigationCoordinator?

    private func makeChild() -> NavigationCoordinator {
        let child = NavigationCoordinator()
        child.parent = self
        return child
    }

    /// Returns to `route` if it is already open in this coordinator or one presenting it,
    /// dismissing everything above it
    func returnToExisting(_ route: NavigationRoute) -> Bool {
        var coordinator: NavigationCoordinator? = self

        while let current = coordinator {
            if let index = current.path.lastIndex(where: { $0.id == route.id }) {
                current.path.removeSubrange(current.path.index(after: index)...)
                current.dismissPresented()
                return true
            }

            if let parent = current.parent,
               let presented = [parent.presentedSheet, parent.presentedFullScreen]
                .compactMap(\.self)
                .first(where: { $0.coordinator === current }),
               presented.route.id == route.id {
                current.path.removeAll()
                current.dismissPresented()
                return true
            }

            coordinator = current.parent
        }

        return false
    }

    private func dismissPresented() {
        presentedSheet = nil
        presentedFullScreen = nil
    }

    func push(
        _ route: NavigationRoute
    ) {
        #if os(tvOS)
        if let presentedCoordinator = presentedFullScreen?.coordinator ?? presentedSheet?.coordinator {
            presentedCoordinator.push(route)
            return
        }

        switch route.transitionStyle {
        case .push, .sheet:
            presentedSheet = .init(
                route: route,
                coordinator: makeChild()
            )

        case .fullscreen:
            presentedFullScreen = .init(
                route: route,
                coordinator: makeChild()
            )
        }
        #else
        switch route.transitionStyle {
        case .push:
            path.append(route)

        case .sheet:
            presentedSheet = .init(
                route: route,
                coordinator: makeChild()
            )

        case .fullscreen:
            withAnimation {
                presentedFullScreen = .init(
                    route: route,
                    coordinator: makeChild()
                )
            }
        }
        #endif
    }
}
