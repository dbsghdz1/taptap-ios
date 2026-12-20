import SwiftUI

@MainActor
@Observable
public final class ArticleReminderRouter {
  public static let shared = ArticleReminderRouter()

  public private(set) var requestCount = 0

  @ObservationIgnored private var pendingArticleID: String?

  private init() {}

  public func request(articleID: String) {
    pendingArticleID = articleID
    requestCount += 1
  }

  public func take() -> String? {
    defer { pendingArticleID = nil }
    return pendingArticleID
  }
}

public extension View {
  func onArticleReminderRequest(perform action: @escaping (String) -> Void) -> some View {
    background(ArticleReminderRequestListener(action: action))
  }
}

private struct ArticleReminderRequestListener: View {
  let action: (String) -> Void

  var body: some View {
    Color.clear
      .onChange(of: ArticleReminderRouter.shared.requestCount, initial: true) { _, _ in
        guard let articleID = ArticleReminderRouter.shared.take() else { return }
        action(articleID)
      }
  }
}
