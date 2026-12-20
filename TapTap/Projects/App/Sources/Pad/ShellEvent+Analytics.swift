import AnalyticsKit
import Core

extension ShellEvent {
  var tracked: [any AnalyticsEventConvertible] {
    switch self {
    case .screenViewed(let screen):
      return [UsageEvent.screenViewed(screen.analyticsScreen)]
    case .linkOpened(let isFromSearch):
      return [ConversionEvent.linkOpened(source: isFromSearch ? .search : .app)]
    case .linkOpenedFromReminder:
      return [ArticleReminderEvent.opened, ConversionEvent.linkOpened(source: .reminder)]
    case .linkSaved(let hasCategory):
      return [ConversionEvent.linkSaved(source: .app, hasCategory: hasCategory)]
    case .linksDeleted(let ids):
      return [ConversionEvent.linkDeleted(count: ids.count)]
    case .linksMoved(let count):
      return [ConversionEvent.linkMovedToCategory(count: count)]
    case .categoryCreated(let totalCount):
      return [ConversionEvent.categoryCreated(totalCount: totalCount)]
    case .categoryEdited:
      return [UsageEvent.categoryEdited(field: "name_icon")]
    case .categoryDeleted(let linkCount):
      return [ConversionEvent.categoryDeleted(linkCount: linkCount)]
    case .categoryFavoriteToggled(let isFavorite):
      return [UsageEvent.categoryFavoriteToggled(isFavorite: isFavorite)]
    case .memoSaved(let isEdit):
      return [ConversionEvent.memoSaved(isEdit: isEdit)]
    case .memoDeleted:
      return [ConversionEvent.memoDeleted]
    case .highlightDeleted:
      return [ConversionEvent.highlightDeleted]
    case .searchSubmitted(let queryLength, let resultCount):
      return [ConversionEvent.searchSubmitted(queryLength: queryLength, resultCount: resultCount)]
    }
  }
}

private extension ShellEvent.Screen {
  var analyticsScreen: UsageEvent.Screen {
    switch self {
    case .linkDetail: return .linkDetail
    case .addLink: return .addLink
    case .search: return .search
    case .setting: return .setting
    }
  }
}
