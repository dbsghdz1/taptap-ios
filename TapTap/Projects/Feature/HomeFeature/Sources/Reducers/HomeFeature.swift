//
//  HomeFeature.swift
//  Feature
//
//  Created by 홍 on 10/17/25.
//

import SwiftUI

import ComposableArchitecture

import AnalyticsKit
import Core
import MyCategoryFeature
import Shared

@Reducer
public struct HomeFeature {
  @Dependency(\.clipboard) var clipboard
  @Dependency(\.swiftDataClient) var swiftDataClient
  @Dependency(\.analytics) var analytics
  @Dependency(\.userDefaultsClient) var userDefaultsClient
  
  @ObservableState
  public struct State: Equatable {
    var articleList = ArticleListFeature.State()
    var categoryList = CategoryListFeature.State()
    var alertBanner: AlertBannerState?
    var copiedLink: String?
    var myCategoryCollection = MyCategoryCollectionFeature.State()
    var lastShownClipboardLink: String?
    var showToast: Bool = false
    var deleteAlert: String? = nil
    var toastMessage: String = ""
    var isReturningFromLayoutChange = false
    
    public struct AlertBannerState: Equatable {
      let text: String
      let message: String
    }
    
    public init() {}

    public mutating func prepareForLayoutChange() {
      articleList.articles = []
      articleList.hasLoadedArticles = false
      categoryList = CategoryListFeature.State()
      isReturningFromLayoutChange = true
    }
  }
  
  public enum Action: Equatable {
    case onAppear
    case scenePhaseChangedToActive
    case clipboardResponded(String?)
    case dismissAlertBanner
    case alertBannerTapped
    case articleList(ArticleListFeature.Action)
    case categoryList(CategoryListFeature.Action)
    case floatingButtonTapped
    case fetchArticles
    case articlesResponse([ArticleItem])
    case articlesResponseFailed(String)
    case searchButtonTapped
    case settingButtonTapped
    case logoButtonTapped
    case refresh
    case extensionActivated
    case showToast(String)
    case showDeleteAlert(String)
    case hideDeleteAlert
    case hideToast
    
    case delegate(Delegate)
    public enum Delegate: Equatable {
      case route(AppRoute)
    }
  }
  
  public var body: some ReducerOf<Self> {
    Scope(state: \.articleList, action: \.articleList) {
      ArticleListFeature()
    }
    
    Scope(state: \.categoryList, action: \.categoryList) {
      CategoryListFeature()
    }
    
    Reduce { state, action in
      switch action {
      case .onAppear:
        if state.isReturningFromLayoutChange {
          state.isReturningFromLayoutChange = false
        } else {
          analytics.track(UsageEvent.screenViewed(.home))
        }
        state.articleList.isFirstHighlightCardDismissed = userDefaultsClient.loadFirstHighlightCardDismissed()
        return .run { send in
          await send(.fetchArticles)
        }
        
      case .scenePhaseChangedToActive:
        return .merge(
          .send(.fetchArticles),
          .send(.categoryList(.onAppear)),
          .run { [clipboard] send in
            await send(.clipboardResponded(clipboard.newLink()))
          }
        )
        
      case let .clipboardResponded(copiedText):
        guard let copiedText,
              let url = URL(string: copiedText),
              let _ = url.host else {
          return .none
        }
        
        guard state.lastShownClipboardLink != copiedText else {
          return .none
        }
        
        state.alertBanner = .init(
          text: "복사한 링크 바로 추가하기",
          message: copiedText
        )
        state.copiedLink = copiedText
        state.lastShownClipboardLink = copiedText
        
        return .none
        
      case .dismissAlertBanner:
        state.alertBanner = nil
        return .none
        
      case .alertBannerTapped:
        if let link = state.copiedLink {
          print(link)
          return .send(.delegate(.route(.addLink(CopiedLink(url: link)))))
        }
        state.alertBanner = nil
        return .none
        
      case .showToast(let message):
        state.showToast = true
        state.toastMessage = message
        return .run { send in
          try await Task.sleep(for: .seconds(2))
          await send(.hideToast)
        }
        
      case .hideToast:
        state.showToast = false
        state.toastMessage = ""
        return .none
        
      case .showDeleteAlert(let message):
        state.deleteAlert = message
        return .run { send in
          try await Task.sleep(for: .seconds(2))
          await send(.hideDeleteAlert)
        }
        
      case .hideDeleteAlert:
        state.deleteAlert = nil
        return .none
        
      case .fetchArticles:
        return .run { @MainActor send in
          do {
            let links = try swiftDataClient.link.fetchLinks(limit: 6)
            await send(.articlesResponse(links))
          } catch {
            await send(.articlesResponseFailed(error.localizedDescription))
          }
        }
        
      case let .articlesResponse(linkItems):
        state.articleList.articles = linkItems
        state.articleList.hasLoadedArticles = true
        state.articleList.isWaitingForExtension = userDefaultsClient.loadNeedsExtensionGuide()
          && !userDefaultsClient.loadExtensionActivated()
        return .send(.articleList(.checkReminderCard))
        
      case .articlesResponseFailed:
        state.articleList.hasLoadedArticles = true
        return .none
        
      case .refresh:
        return .merge(
          .send(.fetchArticles),
          .send(.categoryList(.onAppear))
        )
        
      case .extensionActivated:
        state.articleList.isWaitingForExtension = false
        return .none
        
      case .floatingButtonTapped:
        return .send(.delegate(.route(.addLink(nil))))
        
      case .searchButtonTapped:
        return .send(.delegate(.route(.search)))
        
      case .settingButtonTapped:
        return .send(.delegate(.route(.setting)))
      
      case .logoButtonTapped:
        return .none
      
      case .articleList(.delegate(.route(let route))):
        return .send(.delegate(.route(route)))
        
      case .categoryList(.delegate(.route(let route))):
        return .send(.delegate(.route(route)))
        
      case .categoryList, .articleList:
        return .none

      case .delegate:
        return .none
      }
    }
  }
  
  public init() {}
}
