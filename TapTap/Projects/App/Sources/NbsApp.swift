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
      if phase != .inactive { appDelegate.refreshReminders() }
      guard phase == .active else { return }
      appDelegate.deliverPendingExtensionEvents(trigger: .foreground)
      appDelegate.updateExtensionState()
    }
  }
}

final class AppDelegate: NSObject, UIApplicationDelegate {
  @Dependency(\.analytics) private var analytics
  @Dependency(\.userDefaultsClient) private var userDefaultsClient
  @Dependency(\.safariExtensionClient) private var safariExtensionClient
  @Dependency(\.reminderClient) private var reminderClient

  func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
  ) -> Bool {
    UNUserNotificationCenter.current().delegate = self
    analytics.start()
    analytics.setUserProperty(.deviceShell(UIDevice.current.userInterfaceIdiom == .pad ? "pad" : "phone"))
    deliverPendingExtensionEvents(trigger: .appLaunch)
    return true
  }

  func refreshReminders() {
    let application = UIApplication.shared
    var backgroundTask = UIBackgroundTaskIdentifier.invalid
    backgroundTask = application.beginBackgroundTask {
      application.endBackgroundTask(backgroundTask)
      backgroundTask = .invalid
    }

    Task { @MainActor [analytics, reminderClient] in
      let sentCount = await reminderClient.refresh()
      if sentCount > 0 {
        analytics.track(UsageEvent.reminderSent(count: sentCount))
      }
      application.endBackgroundTask(backgroundTask)
      backgroundTask = .invalid
    }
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

extension AppDelegate: UNUserNotificationCenterDelegate {
  func userNotificationCenter(
    _ center: UNUserNotificationCenter,
    didReceive response: UNNotificationResponse,
    withCompletionHandler completionHandler: @escaping () -> Void
  ) {
    if response.actionIdentifier == UNNotificationDefaultActionIdentifier,
       let request = ReminderRequest(userInfo: response.notification.request.content.userInfo) {
      analytics.track(UsageEvent.reminderOpened(kind: request.kind.rawValue))
      Task { @MainActor in ReminderRouter.shared.request = request }
    }
    completionHandler()
  }

  func userNotificationCenter(
    _ center: UNUserNotificationCenter,
    willPresent notification: UNNotification,
    withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
  ) {
    completionHandler([])
  }
}
