import Foundation

public enum LinkBrand: Equatable {
  case tapTap
  case x
  case instagram

  public init?(urlString: String?) {
    guard let urlString, let url = URL(string: urlString), let host = url.host?.lowercased() else { return nil }

    if Self.isHost(host, in: ["x.com", "twitter.com"]) {
      self = .x
    } else if Self.isHost(host, in: ["instagram.com"]) {
      self = .instagram
    } else if host == "dbsghdz1.github.io", url.path.hasPrefix("/taptap-docs") {
      self = .tapTap
    } else {
      return nil
    }
  }

  private static func isHost(_ host: String, in domains: [String]) -> Bool {
    domains.contains { host == $0 || host.hasSuffix(".\($0)") }
  }
}
