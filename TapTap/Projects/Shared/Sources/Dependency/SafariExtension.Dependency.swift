import SafariServices
import UIKit

import ComposableArchitecture

public struct SafariExtensionClient: Sendable {
  public var opensSettingsDirectly: @Sendable () -> Bool
  public var openSettings: @Sendable () async -> Void
  public var isEnabled: @Sendable () async -> Bool?

  public init(
    opensSettingsDirectly: @escaping @Sendable () -> Bool,
    openSettings: @escaping @Sendable () async -> Void,
    isEnabled: @escaping @Sendable () async -> Bool?
  ) {
    self.opensSettingsDirectly = opensSettingsDirectly
    self.openSettings = openSettings
    self.isEnabled = isEnabled
  }
}

extension SafariExtensionClient: DependencyKey {
  public static let liveValue: Self = {
    let identifier = (Bundle.main.bundleIdentifier ?? "") + ".safariExtension"

    return Self(
      opensSettingsDirectly: {
        if #available(iOS 26.2, *) { return true }
        return false
      },
      openSettings: {
        if #available(iOS 26.2, *) {
          do {
            try await SFSafariSettings.openExtensionsSettings(forIdentifiers: [identifier])
            return
          } catch {
            print("open extension settings failed: \(error)")
          }
        }
        await openSafariSettings()
      },
      isEnabled: {
        guard #available(iOS 26.2, *) else { return nil }
        do {
          return try await SFSafariExtensionManager.stateOfExtension(withIdentifier: identifier).isEnabled
        } catch {
          print("read extension state failed: \(error)")
          return nil
        }
      }
    )
  }()

  public static let testValue = Self(
    opensSettingsDirectly: unimplemented("SafariExtensionClient.opensSettingsDirectly", placeholder: false),
    openSettings: unimplemented("SafariExtensionClient.openSettings"),
    isEnabled: unimplemented("SafariExtensionClient.isEnabled", placeholder: nil)
  )

  public static let previewValue = Self(
    opensSettingsDirectly: { true },
    openSettings: {},
    isEnabled: { nil }
  )

  @MainActor
  private static func openSafariSettings() async {
    guard let url = URL(string: "App-prefs:SAFARI") else { return }
    await UIApplication.shared.open(url)
  }
}

extension DependencyValues {
  public var safariExtensionClient: SafariExtensionClient {
    get { self[SafariExtensionClient.self] }
    set { self[SafariExtensionClient.self] = newValue }
  }
}
