import Observation

@MainActor
@Observable
public final class ArticleReminderRouter {
  public static let shared = ArticleReminderRouter()

  public var articleID: String?

  private init() {}

  public func take() -> String? {
    defer { articleID = nil }
    return articleID
  }
}
