import SwiftUI

import ComposableArchitecture

struct FirstHighlightCard: View {
  let store: StoreOf<ArticleListFeature>
  @Environment(\.scenePhase) private var scenePhase

  var body: some View {
    FirstHighlightCardView {
      store.send(.firstHighlightCardTapped)
    } closeTap: {
      store.send(.firstHighlightCardCloseTapped)
    }
    .clipShape(RoundedRectangle(cornerRadius: 12))
    .onAppear {
      if scenePhase == .active {
        store.send(.firstHighlightCardAppeared)
      }
    }
    .onChange(of: scenePhase) { _, newPhase in
      if newPhase == .active {
        store.send(.firstHighlightCardAppeared)
      }
    }
  }
}
