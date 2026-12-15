//
// Swiftfin is subject to the terms of the Mozilla Public
// License, v2.0. If a copy of the MPL was not distributed with this
// file, you can obtain one at https://mozilla.org/MPL/2.0/.
//
// Copyright (c) 2026 Jellyfin & Jellyfin Contributors
//

import SwiftUI

extension NavigationCoordinator {

    @MainActor
    struct Router {

        let navigationCoordinator: NavigationCoordinator?
        let isRootOfPath: Bool

        func route(
            to route: NavigationRoute,
            transition: NavigationRoute.TransitionType? = nil,
            in namespace: Namespace.ID? = nil
        ) {
            var route = route
            route.namespace = namespace
            route.transitionType = transition ?? route.transitionType
            navigationCoordinator?.push(route)
        }
    }
}

@propertyWrapper
struct Router: DynamicProperty {

    @MainActor
    struct Wrapper {

        let router: NavigationCoordinator.Router
        let dismissBox: DismissBox?

        func dismiss() {
            dismissBox?.action?()
        }

        var isRootOfPath: Bool {
            router.isRootOfPath
        }

        func route(
            to route: NavigationRoute,
            in namespace: Namespace.ID? = nil
        ) {
            router.route(
                to: route,
                transition: nil,
                in: namespace
            )
        }

        func route(
            to route: NavigationRoute,
            style: NavigationRoute.TransitionStyle,
            in namespace: Namespace.ID? = nil
        ) {
            router.route(
                to: route,
                transition: .automatic(style),
                in: namespace
            )
        }

        func route(
            to route: NavigationRoute,
            withNamespace: @escaping (Namespace.ID) -> NavigationRoute.TransitionStyle,
            in namespace: Namespace.ID? = nil
        ) {
            router.route(
                to: route,
                transition: .withNamespace(withNamespace),
                in: namespace
            )
        }
    }

    @Environment(\.router)
    private var router

    @Environment(\.dismissBox)
    private var dismissBox

    private let wrapperBox: PublishedBox<Wrapper?> = .init(initialValue: nil)

    var wrappedValue: Wrapper {
        if let wrapper = wrapperBox.value {
            return wrapper
        }

        let value = Wrapper(
            router: router,
            dismissBox: dismissBox
        )
        wrapperBox.value = value
        return value
    }
}

/// Stable holder for a navigation destination's `DismissAction`.
/// Reading `.dismiss` in `@Router` would re-render every user whenever the action changes.
@MainActor
final class DismissBox {

    var action: DismissAction?
}

private struct DismissBoxModifier: ViewModifier {

    @Environment(\.dismiss)
    private var dismiss

    @State
    private var box = DismissBox()

    func body(content: Content) -> some View {
        box.action = dismiss

        return content
            .environment(\.dismissBox, box)
    }
}

extension View {

    @ContentBuilder
    func providingDismissBox() -> some View {
        modifier(DismissBoxModifier())
    }
}

extension EnvironmentValues {

    @Entry
    var dismissBox: DismissBox? = nil

    @Entry
    var router: NavigationCoordinator.Router = .init(
        navigationCoordinator: nil,
        isRootOfPath: false
    )
}
