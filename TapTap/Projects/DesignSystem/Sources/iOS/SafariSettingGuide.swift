import SwiftUI

public struct SafariSettingGuide {
  public struct Step {
    public let text: String
    public let image: Image
  }

  public let highlightedText: String
  public let followingText: String
  public let steps: [Step]
  private let videoPrefix: String

  public init(showsFullPath: Bool) {
    let path = [
      Step(text: String(localized: "In Settings, open Safari and select Extensions."), image: DesignSystemAsset.onboardingSafari1.swiftUIImage),
      Step(text: String(localized: "Choose TapTap."), image: DesignSystemAsset.onboardingSafari2.swiftUIImage)
    ]
    let permissions = [
      Step(text: String(localized: "Allow the extension."), image: DesignSystemAsset.onboardingSafari3.swiftUIImage),
      Step(text: String(localized: "Allow access to all websites."), image: DesignSystemAsset.onboardingSafari4.swiftUIImage)
    ]

    highlightedText = showsFullPath ? String(localized: "Settings > Safari") : String(localized: "Set up")
    followingText = showsFullPath ? String(localized: "→ Extensions") : String(localized: "opens TapTap settings.")
    videoPrefix = showsFullPath ? "safariSetting" : "safariPermission"
    steps = (showsFullPath ? path + permissions : permissions).enumerated().map { index, step in
      Step(text: "\(index + 1).  \(step.text)", image: step.image)
    }
  }

  public func videoURL(for colorScheme: ColorScheme) -> URL? {
    Bundle.main.url(forResource: videoPrefix + (colorScheme == .dark ? "Dark" : "Light"), withExtension: "MP4")
  }
}
