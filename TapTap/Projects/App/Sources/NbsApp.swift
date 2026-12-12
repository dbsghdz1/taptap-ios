import SwiftUI
import SwiftData
import UIKit

import AnalyticsKit
import Core
import DesignSystem
import Shared
import MacSearchFeature
import Shell

import ComposableArchitecture

@main
struct NbsApp: App {
  @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

  let store = Store(initialState: AppFeature.State()) {
    AppFeature()
  }

  @Environment(\.scenePhase) private var scenePhase
  /// iPad는 macOS 앱과 같은 셸(사이드바 + 목록 + 상세)을 쓴다. 검색 뷰모델도 그쪽 것을 그대로 쓴다.
  @StateObject private var searchViewModel = SearchViewModel(
    searchService: DefaultSearchService(),
    recentService: DefaultRecentSearchService()
  )

  private var isPad: Bool {
    UIDevice.current.userInterfaceIdiom == .pad
  }

  var body: some Scene {
    WindowGroup {
      if isPad {
        RootView(searchViewModel: searchViewModel)
          .modelContainer(AppGroupContainer.shared)
      } else {
        AppView(store: store)
          .ignoresSafeArea()
      }
    }
    .onChange(of: scenePhase) { _, phase in
      guard phase == .active else { return }
      appDelegate.deliverPendingExtensionEvents(trigger: .foreground)
    }
  }
}

final class AppDelegate: NSObject, UIApplicationDelegate {
  @Dependency(\.analytics) private var analytics
  @Dependency(\.userDefaultsClient) private var userDefaultsClient

  func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
  ) -> Bool {
    analytics.start()
    analytics.setUserProperty(.deviceShell(UIDevice.current.userInterfaceIdiom == .pad ? "pad" : "phone"))
    deliverPendingExtensionEvents(trigger: .appLaunch)
    return true
  }

  func deliverPendingExtensionEvents(trigger: ExtensionEvent.DeliveryTrigger) {
    let queuedEvents = ExtensionAnalyticsQueue.drain()

    for queued in queuedEvents {
      analytics.track(
        ExtensionEvent(
          name: queued.name,
          properties: queued.properties,
          occurredAt: queued.occurredAt,
          deliveredBy: trigger
        )
      )
    }

    if queuedEvents.contains(where: { $0.name == "highlight_created" }) {
      analytics.setUserProperty(.hasHighlighted(true))
    }

    if queuedEvents.contains(where: { $0.name == "extension_activated" }) {
      analytics.setUserProperty(.hasActivatedExtension(true))
    }

    if queuedEvents.contains(where: { $0.properties["surface"] == "safari_extension" }) {
      userDefaultsClient.saveExtensionActivated()
      NotificationCenter.default.post(name: .extensionActivated, object: nil)
    }
  }
}
