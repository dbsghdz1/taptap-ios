import SwiftUI

import ComposableArchitecture

import DesignSystem
import Shared

public struct HomeGuideCard: View {
  let store: StoreOf<HomeFeature>

  public init(store: StoreOf<HomeFeature>) {
    self.store = store
  }

  public var body: some View {
    let listStore = store.scope(state: \.articleList, action: \.articleList)
    if listStore.isFirstHighlightCardVisible {
      FirstHighlightCard(store: listStore)
    } else {
      ReminderCard(store: listStore)
    }
  }
}

public struct HomeLinkBanner: View {
  let store: StoreOf<HomeFeature>
  let onAddLink: (String) -> Void

  public init(store: StoreOf<HomeFeature>, onAddLink: @escaping (String) -> Void) {
    self.store = store
    self.onAddLink = onAddLink
  }

  public var body: some View {
    if let alertBanner = store.state.alertBanner {
      AlertBanner(
        text: alertBanner.text,
        message: alertBanner.message,
        style: .close {
          store.send(.dismissAlertBanner)
        }
      )
      .onTapGesture {
        if let link = store.state.copiedLink {
          onAddLink(link)
        }
        store.send(.dismissAlertBanner)
      }
    }
  }
}

public extension HomeFeature.State {
  var isGuideCardVisible: Bool { articleList.isFirstHighlightCardVisible || articleList.isReminderCardVisible }
}

private struct HomeLifecycle: ViewModifier {
  let store: StoreOf<HomeFeature>
  @Environment(\.scenePhase) private var scenePhase

  func body(content: Content) -> some View {
    content
      .onAppear {
        store.send(.onAppear)
      }
      .onChange(of: scenePhase) { _, newPhase in
        if newPhase == .active {
          store.send(.scenePhaseChangedToActive)
        }
      }
      .onReceive(NotificationCenter.default.publisher(for: .extensionActivated)) { _ in
        store.send(.extensionActivated)
      }
  }
}

public extension View {
  func homeLifecycle(store: StoreOf<HomeFeature>) -> some View {
    modifier(HomeLifecycle(store: store))
  }
}
