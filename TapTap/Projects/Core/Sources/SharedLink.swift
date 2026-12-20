import Foundation

public enum SharedLink {
  public static func isWeb(_ url: URL) -> Bool {
    guard let scheme = url.scheme?.lowercased(), scheme == "http" || scheme == "https" else { return false }
    return url.host()?.isEmpty == false
  }

  public static func firstWebURL(in text: String) -> URL? {
    guard let detector = try? NSDataDetector(types: NSTextCheckingResult.CheckingType.link.rawValue) else { return nil }
    let matches = detector.matches(in: text, range: NSRange(text.startIndex..., in: text))
    for match in matches {
      guard let url = match.url, isWeb(url),
            let range = Range(match.range, in: text),
            text[range].lowercased().hasPrefix("http") else { continue }
      return url
    }
    return nil
  }
}
