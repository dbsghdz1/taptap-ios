//
//  Constants.swift
//  Domain
//
//  Created by 이안 on 11/5/25.
//

import Foundation

public struct Constants {
  public static var showsKoreanGuideVideos: Bool {
    supportsKoreanGuideVideos(Bundle.main.preferredLocalizations.first)
  }

  static func supportsKoreanGuideVideos(_ language: String?) -> Bool {
    guard let language else { return false }
    return language == "ko" || language == "ko-KR"
  }

  public static var appVersion: String {
    let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "Unknown"
    return "\(version)"
  }
  
  public static var notionLink: String = "https://nettle-check-e5b.notion.site/taptap"

  public static let practiceArticleURL = "https://dbsghdz1.github.io/taptap-docs/practice/"
  public static let practiceArticleSafariURL = "x-safari-" + practiceArticleURL
  
  public struct AppInfo {
    public static let privacyPolicy = Bundle.main.localizedString(forKey: "privacy.body", value: nil, table: "Privacy")
    
    public static let termsOfService = Bundle.main.localizedString(forKey: "terms.body", value: nil, table: "Terms")
  }
  
  public static let settingFavoriteVideoURL = Bundle.module.url(forResource: "SettingFavorite", withExtension: "mov")

  public static let settingShareVideoURL = Bundle.module.url(forResource: "SafariShare", withExtension: "mov")
}
