import SwiftUI

import ComposableArchitecture

import AnalyticsKit
import Core
import DesignSystem
import HomeFeature
import MacSearchFeature
import Shared
import Shell

struct PadHomeView: View {
  let store: StoreOf<AppCoordinator>

  @Dependency(\.analytics) private var analytics
  @Environment(\.openURL) private var openURL
  @StateObject private var searchViewModel = SearchViewModel(
    searchService: DefaultSearchService(),
    recentService: DefaultRecentSearchService()
  )
  @State private var addLinkRequest: String?
  @State private var presentedGuide: ShellGuide?

  private let minimumShellWidth: CGFloat = 640
  private let windowControlsHeight: CGFloat = 28

  private var homeStore: StoreOf<HomeFeature> {
    store.scope(state: \.home, action: \.home)
  }

  var body: some View {
    GeometryReader { geometry in
      Group {
        if geometry.size.width >= minimumShellWidth {
          shell
        } else {
          AppCoordinatorView(store: store)
        }
      }
      .padding(.top, isWindowed(geometry) ? windowControlsHeight : 0)
    }
    .background(Color.background.ignoresSafeArea())
  }

  private func isWindowed(_ geometry: GeometryProxy) -> Bool {
    let insets = geometry.safeAreaInsets
    let windowWidth = geometry.size.width + insets.leading + insets.trailing
    return windowWidth < UIScreen.main.bounds.width - 1
  }

  private var shell: some View {
    RootView(
      searchViewModel: searchViewModel,
      options: ShellOptions(
        listHeader: homeStore.state.isGuideCardVisible ? AnyView(HomeGuideCard(store: homeStore)) : nil,
        guides: ShellGuide.allCases,
        onGuideTap: openGuide
      ),
      addLinkRequest: $addLinkRequest
    )
    .modelContainer(AppGroupContainer.shared)
    .overlay(alignment: .bottom) {
      HomeLinkBanner(store: homeStore) { addLinkRequest = $0 }
        .frame(maxWidth: 480)
        .padding(.horizontal, 20)
        .padding(.bottom, 24)
    }
    .homeLifecycle(store: homeStore)
    .onAppear {
      ShellEvents.handler = { event in
        event.tracked.forEach { analytics.track($0) }
        if case .linkSaved = event { homeStore.send(.refresh) }
        if case .linksDeleted = event { homeStore.send(.refresh) }
      }
    }
    .sheet(item: $presentedGuide) { guide in
      PadGuideView(guide: guide) { presentedGuide = nil }
    }
  }

  private func openGuide(_ guide: ShellGuide) {
    analytics.track(UsageEvent.settingRowTapped(row: guide.analyticsRow))

    guard guide == .highlight else {
      presentedGuide = guide
      return
    }

    guard let safariURL = URL(string: Constants.practiceArticleSafariURL) else { return }
    openURL(safariURL) { isOpened in
      if !isOpened, let url = URL(string: Constants.practiceArticleURL) { openURL(url) }
    }
  }
}

private extension ShellGuide {
  var analyticsRow: String {
    switch self {
    case .safariExtension: return "safari_extension_tip"
    case .highlight: return "highlight_tip"
    case .share: return "share_tip"
    }
  }
}
