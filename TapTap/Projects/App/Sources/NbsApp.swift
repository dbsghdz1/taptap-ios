import SwiftUI
import SwiftData
import UIKit
import UserNotifications

import AnalyticsKit
import Core
import DesignSystem
import Shared

import ComposableArchitecture

@main
struct NbsApp: App {
  @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

  let store = Store(initialState: AppFeature.State()) {
    AppFeature()
  } withDependencies: {
    if UIDevice.current.userInterfaceIdiom == .pad {
      $0.swiftDataClient = SwiftDataClient(context: AppGroupContainer.shared.mainContext)
    }
  }

  @Environment(\.scenePhase) private var scenePhase

  private var isPad: Bool {
    UIDevice.current.userInterfaceIdiom == .pad
  }

  var body: some Scene {
    WindowGroup {
      AppView(store: store)
        .ignoresSafeArea(edges: isPad ? [] : .all)
    }
    .onChange(of: scenePhase) { _, phase in
      guard phase == .active else { return }
      appDelegate.deliverPendingExtensionEvents(trigger: .foreground)
      appDelegate.updateExtensionState()
      appDelegate.updateAppLanguage()
    }
  }
}

final class AppDelegate: NSObject, UIApplicationDelegate {
  @Dependency(\.analytics) private var analytics
  @Dependency(\.userDefaultsClient) private var userDefaultsClient
  @Dependency(\.safariExtensionClient) private var safariExtensionClient

  func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
  ) -> Bool {
    UNUserNotificationCenter.current().delegate = self
    analytics.start()
    analytics.setUserProperty(.deviceShell(UIDevice.current.userInterfaceIdiom == .pad ? "pad" : "phone"))
    updateAppLanguage()
    shareAnalyticsStateWithExtensions()
    deliverPendingExtensionEvents(trigger: .appLaunch)
    return true
  }

  private func shareAnalyticsStateWithExtensions() {
    ExtensionEventUploader.setDebugRemoteDeliveryEnabled(AnalyticsConfiguration.fromMainBundle().isRemoteDeliveryEnabled)
    ExtensionEventUploader.saveDeviceID(analytics.deviceIdentifier(AmplitudeAnalyticsProvider.providerIdentifier))
  }

  func updateAppLanguage() {
    guard let language = DisplayLanguage.current() else { return }
    analytics.setUserProperty(.appLanguage(language))
  }

  func updateExtensionState() {
    Task { [analytics, safariExtensionClient] in
      guard let isEnabled = await safariExtensionClient.isEnabled() else { return }
      analytics.setUserProperty(.isExtensionEnabled(isEnabled))
    }
  }

  func deliverPendingExtensionEvents(trigger: ExtensionEvent.DeliveryTrigger) {
    let queuedEvents = ExtensionAnalyticsQueue.drain()

    for queued in queuedEvents {
      analytics.track(
        ExtensionEvent(
          name: queued.name,
          parameters: queued.typedProperties.mapValues(\.analyticsValue),
          occurredAt: queued.occurredAt,
          deliveredBy: trigger,
          isSentDirectly: queued.isSentDirectly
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

    ExtensionEventUploader.shared.flush(timeout: 30)
  }
}

extension AppDelegate: UNUserNotificationCenterDelegate {
  func userNotificationCenter(
    _ center: UNUserNotificationCenter,
    didReceive response: UNNotificationResponse,
    withCompletionHandler completionHandler: @escaping () -> Void
  ) {
    if response.actionIdentifier == UNNotificationDefaultActionIdentifier,
       let articleID = ArticleReminder.articleID(from: response.notification.request.content.userInfo) {
      Task { @MainActor in ArticleReminderRouter.shared.request(articleID: articleID) }
    }
    completionHandler()
  }

  func userNotificationCenter(
    _ center: UNUserNotificationCenter,
    willPresent notification: UNNotification,
    withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
  ) {
    completionHandler([.banner, .list, .sound])
  }
}

private extension ExtensionEventValue {
  var analyticsValue: AnalyticsValue {
    switch self {
    case .string(let value): return .string(value)
    case .int(let value): return .int(value)
    case .bool(let value): return .bool(value)
    }
  }
}
