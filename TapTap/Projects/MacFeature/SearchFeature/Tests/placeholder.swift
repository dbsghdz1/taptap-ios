import XCTest

import Core
@testable import MacSearchFeature

@MainActor
final class SearchViewModelTests: XCTestCase {
  func test_검색_이벤트는_검색했을_때만_보낸다() {
    var events: [ShellEvent] = []
    let previousHandler = ShellEvents.handler
    ShellEvents.handler = { events.append($0) }
    defer { ShellEvents.handler = previousHandler }

    let article = ArticleItem(urlString: "https://example.com", title: "읽을 글")
    let viewModel = SearchViewModel(
      searchService: DefaultSearchService(),
      recentService: DefaultRecentSearchService()
    )
    viewModel.updateArticles([article])
    viewModel.selectRecentKeyword("글")
    XCTAssertEqual(events, [.searchSubmitted(queryLength: 1, resultCount: 1)])

    viewModel.updateArticles([article, ArticleItem(urlString: "https://example.com/2", title: "다른 글")])
    XCTAssertEqual(events.count, 1)
    XCTAssertEqual(viewModel.searchResults.count, 2)
  }
}
