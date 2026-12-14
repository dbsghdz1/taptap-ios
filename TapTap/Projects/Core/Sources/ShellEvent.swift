import Foundation

public enum ShellEvent: Equatable {
  public enum Screen: Equatable {
    case linkDetail
    case addLink
    case search
    case setting
  }

  case screenViewed(Screen)
  case linkOpened(isFromSearch: Bool)
  case linkOpenedFromReminder
  case linkSaved(hasCategory: Bool)
  case linksDeleted(ids: [String])
  case linksMoved(count: Int)
  case categoryCreated(totalCount: Int)
  case categoryEdited
  case categoryDeleted(linkCount: Int)
  case categoryFavoriteToggled(isFavorite: Bool)
  case memoSaved(isEdit: Bool)
  case memoDeleted
  case highlightDeleted
  case searchSubmitted(queryLength: Int, resultCount: Int)
}

public enum ShellEvents {
  public static var handler: (ShellEvent) -> Void = { _ in }

  public static func send(_ event: ShellEvent) {
    handler(event)
  }
}
