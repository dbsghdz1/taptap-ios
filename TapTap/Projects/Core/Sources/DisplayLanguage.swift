import Foundation

public enum DisplayLanguage {
  public static let supported = ["ko", "en", "ja", "es", "zh-Hans", "zh-Hant"]

  public static func identifier(from localizations: [String]) -> String? {
    guard let first = localizations.first else { return nil }
    let matches = supported.filter { first == $0 || first.hasPrefix($0 + "-") }
    return matches.max(by: { $0.count < $1.count }) ?? first
  }

  public static func current(bundle: Bundle = .main) -> String? {
    identifier(from: bundle.preferredLocalizations)
  }
}
