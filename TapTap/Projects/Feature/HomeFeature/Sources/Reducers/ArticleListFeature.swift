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

    var reminderCard: ReminderCard?
    var hasTrackedReminderCardView = false

    public enum ReminderCard: Equatable {
      case question(sentence: String)
      case scheduled(dateText: String)
    }

    var isReminderCardVisible: Bool {
      reminderCard != nil && hasLoadedArticles && !isFirstHighlightCardVisible
    }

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
    case checkReminderCard
    case reminderCardLoaded(String?)
    case reminderCardAppeared
    case reminderCardAnswered(Bool)
    case reminderPermissionAnswered(isGranted: Bool, dateText: String?)
    case reminderCardClosed
    
    case delegate(Delegate)
    public enum Delegate: Equatable {
      case route(AppRoute)
    }
  }
  
  @Dependency(\.analytics) var analytics
  @Dependency(\.openURL) var openURL
  @Dependency(\.userDefaultsClient) var userDefaultsClient
  @Dependency(\.reminderClient) var reminderClient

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
        
      case .checkReminderCard:
        if case .scheduled = state.reminderCard { return .none }
        return .run { [reminderClient] send in
          await send(.reminderCardLoaded(reminderClient.cardSentence()))
        }

      case .reminderCardLoaded(let sentence):
        state.reminderCard = sentence.map { .question(sentence: $0) }
        return .none

      case .reminderCardAppeared:
        guard !state.hasTrackedReminderCardView, case .question = state.reminderCard else { return .none }
        state.hasTrackedReminderCardView = true
        analytics.track(UsageEvent.reminderCardViewed)
        return .none

      case .reminderCardAnswered(let isAccepted):
        analytics.track(UsageEvent.reminderCardAnswered(isAccepted: isAccepted))
        guard isAccepted else {
          state.reminderCard = nil
          return .run { [reminderClient] _ in await reminderClient.decline() }
        }
        return .run { [reminderClient] send in
          let isGranted = await reminderClient.enable()
          let date = await reminderClient.status().nextDate
          await send(.reminderPermissionAnswered(
            isGranted: isGranted,
            dateText: date.map { ReminderDateText.dayAndTime($0) }
          ))
        }

      case let .reminderPermissionAnswered(isGranted, dateText):
        analytics.track(UsageEvent.reminderPermissionAnswered(isGranted: isGranted))
        analytics.setUserProperty(.hasReminder(isGranted))
        state.reminderCard = isGranted ? dateText.map { .scheduled(dateText: $0) } : nil
        return .none

      case .reminderCardClosed:
        state.reminderCard = nil
        return .none

      case .delegate:
        return .none
      }
    }
  }
  
  public init() {}
}
