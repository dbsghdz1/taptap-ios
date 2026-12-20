//
//  AppCoordinator.swift
//  TapTap
//
//  Created by 여성일 on 2/23/26.
//

import ComposableArchitecture

import AddLinkFeature
import AnalyticsKit
import Core
import HomeFeature
import LinkDetailFeature
import SettingFeature
import OnboardingFeature
import OriginalFeature
import Shared

@Reducer
public struct AppCoordinator {
  @Dependency(\.analytics) var analytics
  @Dependency(\.swiftDataClient) var swiftDataClient

  public struct State: Equatable {
    var path = StackState<Path.State>()
    var home = HomeFeature.State()
    
    public init() {}
  }
  
  public enum Action: Equatable {
    case path(StackActionOf<Path>)
    case home(HomeFeature.Action)
    case layoutChanged
    case openReminder(articleID: String)
    case reminderArticleLoaded(ArticleItem?)
  }
  
  public var body: some ReducerOf<Self> {
    Scope(state: \.home, action: \.home) { HomeFeature() }
    Reduce { state, action in
      switch action {
      case .layoutChanged:
        let drafts = state.path.compactMap { element -> LinkDetailDraft? in
          guard case let .linkDetail(detail) = element else { return nil }
          return detail.draft
        }
        state.path.removeAll()
        state.home.prepareForLayoutChange()
        guard !drafts.isEmpty else { return .none }
        return .run { @MainActor _ in
          for draft in drafts {
            do {
              try draft.save(using: swiftDataClient, analytics: analytics)
            } catch {
              print("save draft failed: \(error)")
            }
          }
        }

      case .openReminder(let articleID):
        return .run { @MainActor send in
          let article = try? swiftDataClient.link.fetchLink(id: articleID)
          send(.reminderArticleLoaded(article))
        }

      case .reminderArticleLoaded(let article):
        guard let article else { return .none }
        analytics.track(ArticleReminderEvent.opened)
        let openDetailID = state.path.ids.last { id in
          guard case .linkDetail(let detail)? = state.path[id: id] else { return false }
          return detail.linkID == article.id
        }
        if let openDetailID {
          state.path.pop(to: openDetailID)
          return .none
        }
        analytics.track(ConversionEvent.linkOpened(source: .reminder))
        state.path.append(.linkDetail(.init(article: article)))
        return .none

      case .home(.delegate(.route(.setting))):
        state.path.append(.setting(.init()))
        return .none
        
      case .home(.delegate(.route(.addLink(let copiedLink)))):
        state.path.append(.addLink(.init(linkURL: copiedLink?.url ?? "")))
        return .none
        
      case .home(.delegate(.route(.search))):
        state.path.append(.search(.init()))
        return .none
        
      case .home(.delegate(.route(.linkList(let categoryName)))):
        state.path.append(.linkList(.init(initialCategoryName: categoryName)))
        return .none
        
      case .home(.delegate(.route(.linkDetail(let article)))):
        state.path.append(.linkDetail(.init(article: article)))
        return .none
        
      case .home(.delegate(.route(.addCategory))):
        state.path.append(.addCategory(.init()))
        return .none
        
      case .home(.delegate(.route(.myCategoryCollection))):
        state.path.append(.myCategoryCollection(.init()))
        return .none
    
      case .home, .path:
        return .none
      }
    }
    .forEach(\.path, action: \.path)
    
    AddLinkCoordinatorReducer()
    MyCategoryCoordinator()
    SettingCoordinatorReducer()
    SearchCoordinator()
    LinkDetailCoordinator()
    LinkListCoordinator()
    OriginalCoordinator()
  }

  public init() {}
}
