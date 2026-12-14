import SwiftData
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
  @State private var openArticleRequest: String?
  @State private var presentedGuide: ShellGuide?
  @State private var presentedLayout: Layout?
  @State private var hasPresentedLayout = false

  private enum Layout {
    case shell
    case compact
  }

  private let minimumShellWidth: CGFloat = 640
  private let windowControlsHeight: CGFloat = 28

  private var homeStore: StoreOf<HomeFeature> {
    store.scope(state: \.home, action: \.home)
  }

  var body: some View {
    GeometryReader { geometry in
      let layout: Layout = geometry.size.width >= minimumShellWidth ? .shell : .compact
      let topPadding = isWindowed(geometry) ? windowControlsHeight : 0

      Group {
        switch presentedLayout {
        case .shell:
          shell
            .safeAreaPadding(.top, topPadding)
        case .compact:
          AppCoordinatorView(store: store)
            .padding(.top, topPadding)
        case nil:
          Color.background
            .task(id: layout) { present(layout) }
        }
      }
      .onChange(of: layout) { _, _ in presentedLayout = nil }
    }
    .background(Color.background.ignoresSafeArea())
    .onChange(of: StoreChanges.shared.revision) { _, _ in
      homeStore.send(.refresh)
    }
  }

  private func present(_ layout: Layout) {
    if hasPresentedLayout {
      store.send(.layoutChanged)
      searchViewModel.clearSearch()
    }
    hasPresentedLayout = true
    presentedLayout = layout
  }

  private func isWindowed(_ geometry: GeometryProxy) -> Bool {
    guard #available(iOS 26.0, *) else { return false }
    let insets = geometry.safeAreaInsets
    let windowWidth = geometry.size.width + insets.leading + insets.trailing
    let windowHeight = geometry.size.height + insets.top + insets.bottom
    let screen = UIScreen.main.bounds
    return windowWidth < screen.width - 1 || windowHeight < screen.height - 1
  }

  private var shell: some View {
    RootView(
      searchViewModel: searchViewModel,
      options: ShellOptions(
        listHeader: homeStore.state.isGuideCardVisible ? AnyView(HomeGuideCard(store: homeStore)) : nil,
        guides: ShellGuide.allCases,
        onGuideTap: openGuide
      ),
      addLinkRequest: $addLinkRequest,
      openArticleRequest: $openArticleRequest
    )
    .modelContainer(AppGroupContainer.shared)
    .overlay(alignment: .bottom) {
      HomeLinkBanner(store: homeStore) { addLinkRequest = $0 }
        .frame(maxWidth: 480)
        .padding(.horizontal, 20)
        .padding(.bottom, 24)
    }
    .homeLifecycle(store: homeStore)
    .onChange(of: ArticleReminderRouter.shared.articleID, initial: true) { _, articleID in
      guard articleID != nil, let articleID = ArticleReminderRouter.shared.take() else { return }
      openArticleRequest = articleID
    }
    .onAppear {
      ShellEvents.handler = { event in
        event.tracked.forEach { analytics.track($0) }

        switch event {
        case .linkSaved:
          let links = FetchDescriptor<ArticleItem>()
          let count = (try? AppGroupContainer.shared.mainContext.fetchCount(links)) ?? -1
          analytics.setUserProperty(.savedLinkCount(count))
          homeStore.send(.refresh)
        case .categoryCreated(let totalCount):
          analytics.setUserProperty(.categoryCount(totalCount))
        case .linksDeleted(let ids):
          ArticleReminder.cancel(articleIDs: ids)
          homeStore.send(.refresh)
        default:
          break
        }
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
