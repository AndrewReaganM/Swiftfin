//
// Swiftfin is subject to the terms of the Mozilla Public
// License, v2.0. If a copy of the MPL was not distributed with this
// file, you can obtain one at https://mozilla.org/MPL/2.0/.
//
// Copyright (c) 2026 Jellyfin & Jellyfin Contributors
//

import JellyfinAPI
import SwiftUI

struct CinematicItemSelector<Item: Poster, TopContent: View>: View {

    @Environment(\.frameForParentView)
    private var frameForParentView

    @FocusState
    private var isSectionFocused

    @State
    private var selectedPoster: AnyPoster?

    private let action: (Item) -> Void
    private let items: [Item]
    private let topContent: (Item) -> TopContent

    init(
        items: [Item],
        action: @escaping (Item) -> Void,
        @ContentBuilder topContent: @escaping (Item) -> TopContent
    ) {
        self.items = items
        self.action = action
        self.topContent = topContent
    }

    private var parentFrame: CGRect {
        frameForParentView[.scrollView, default: .zero].frame
    }

    private var resolvedSelectedPoster: AnyPoster? {
        selectedPoster ?? items.first.map { AnyPoster($0) }
    }

    private var selectedItem: Item? {
        resolvedSelectedPoster?._poster as? Item
    }

    @ContentBuilder
    var body: some View {
        CinematicContentGroupContainer {
            VStack(alignment: .leading, spacing: 10) {
                if let selectedItem {
                    topContent(selectedItem)
                        .id(selectedItem.hashValue)
                        .transition(.opacity)
                }

                // TODO: fix intrinsic content sizing without frame
                PosterHStack(
                    elements: items,
                    displayType: .landscape,
                    size: .medium
                ) { item, _ in
                    action(item)
                }
                .frame(height: 400)
            }
        }
        .background(alignment: .top) {
            FadeContentTransitionView(
                item: resolvedSelectedPoster,
                debounce: 0.5
            ) { item in
                ImageView(item?.imageSources(for: .landscape, environment: .init(viewContext: .isBackdrop)) ?? [])
                    .failure {
                        EmptyView()
                    }
                    .aspectRatio(contentMode: .fill)
            }
            .overlay {
                Color.black
                    .mask(gradient: .linear) {
                        (location: 0.5, opacity: 0)
                        (location: 0.6, opacity: 0.4)
                        (location: 1, opacity: 1)
                    }
            }
            .frame(height: parentFrame.height)
            .mask(gradient: .linear) {
                (location: 0.82, opacity: 1)
                (location: 0.94, opacity: 0.55)
                (location: 1, opacity: 0)
            }
        }
        .background {
            FocusedPosterObserver(
                isSectionFocused: isSectionFocused,
                selectedPoster: $selectedPoster
            )
        }
        .focusSection()
        .focused($isSectionFocused)
    }
}

/// Isolates the focused poster observation so unrelated focus changes only re-render this view
private struct FocusedPosterObserver: View {

    @FocusedValue(\.focusedPoster)
    private var focusedPoster

    let isSectionFocused: Bool

    @Binding
    var selectedPoster: AnyPoster?

    private func updateSelectedPoster() {
        guard isSectionFocused, let focusedPoster else { return }

        selectedPoster = focusedPoster
    }

    @ContentBuilder
    var body: some View {
        Color.clear
            .onChange(of: focusedPoster) {
                updateSelectedPoster()
            }
            .onChange(of: isSectionFocused) {
                updateSelectedPoster()
            }
    }
}

extension CinematicItemSelector where TopContent == EmptyView {

    init(
        items: [Item],
        action: @escaping (Item) -> Void = { _ in }
    ) {
        self.init(
            items: items,
            action: action
        ) { _ in
            EmptyView()
        }
    }
}
