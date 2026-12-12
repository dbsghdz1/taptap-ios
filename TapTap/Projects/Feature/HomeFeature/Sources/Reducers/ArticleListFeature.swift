//
//  ArticleListFeature.swift
//  Feature
//
//  Created by 홍 on 10/17/25.
//

import Foundation

import ComposableArchitecture

import AnalyticsKit
import Core
import Shared

@Reducer
public struct ArticleListFeature {
  @ObservableState
  public struct State: Equatable {
    var articles: [ArticleItem] = []
    var hasLoadedArticles = false
    var showMoreLink: Bool = false
    var showLinkDetail: Bool = false
    var isFirstHighlightCardDismissed = false
    var isWaitingForExtension = false
    var hasTrackedFirstHighlightCardView = false

    var isFirstHighlightCardVisible: Bool {
      hasLoadedArticles && !isFirstHighlightCardDismissed && (articles.isEmpty || isWaitingForExtension)
    }
  }
  
  public enum Action: Equatable {
    case moreLinkButtonTapped
    case listCellTapped(ArticleItem)
    case firstHighlightCardAppeared
    case firstHighlightCardTapped
    case firstHighlightCardCloseTapped
    
    case delegate(Delegate)
    public enum Delegate: Equatable {
      case route(AppRoute)
    }
  }
  
  @Dependency(\.analytics) var analytics
  @Dependency(\.openURL) var openURL
  @Dependency(\.userDefaultsClient) var userDefaultsClient

  public var body: some ReducerOf<Self> {
    Reduce { state, action in
      switch action {
      case .moreLinkButtonTapped:
        return .send(.delegate(.route(.linkList(initCategory: "전체"))))
        
      case .listCellTapped(let article):
        analytics.track(ConversionEvent.linkOpened(source: .app))
        return .send(.delegate(.route(.linkDetail(article))))
        
      case .firstHighlightCardAppeared:
        guard !state.hasTrackedFirstHighlightCardView else { return .none }
        state.hasTrackedFirstHighlightCardView = true
        analytics.track(UsageEvent.firstHighlightCardViewed(hasLinks: !state.articles.isEmpty))
        return .none

      case .firstHighlightCardTapped:
        analytics.track(UsageEvent.firstHighlightCardTapped)
        return .run { [openURL] _ in
          if let safariURL = URL(string: Constants.practiceArticleSafariURL),
             await openURL(safariURL) {
            return
          }
          if let url = URL(string: Constants.practiceArticleURL) {
            await openURL(url)
          }
        }

      case .firstHighlightCardCloseTapped:
        analytics.track(UsageEvent.firstHighlightCardDismissed)
        state.isFirstHighlightCardDismissed = true
        userDefaultsClient.saveFirstHighlightCardDismissed()
        return .none
        
      case .delegate:
        return .none
      }
    }
  }
  
  public init() {}
}
