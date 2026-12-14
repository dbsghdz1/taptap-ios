//
//  LinkDetailFeature.swift
//  Feature
//
//  Created by 이안 on 10/19/25.
//

import SwiftUI

import ComposableArchitecture

import AnalyticsKit
import DesignSystem
import Core
import Shared

@Reducer
public struct LinkDetailFeature {
  @Dependency(\.swiftDataClient) var swiftDataClient
  @Dependency(\.analytics) var analytics
  @Dependency(\.articleReminder) var articleReminder

  private enum CancelID { case editNotification }
  
  @ObservableState
  public struct State: Equatable {
    var link: ArticleItem
    var isEditingTitle = false
    var editedTitle = ""
    var editedMemo = ""
    var hasEditedMemo = false
    var isDeleted = false
    var showToast: Bool = false
    var reminderDate: Date?
    var isReminderPickerPresented = false
    var isReminderDenied = false
    
    var summary: SummaryFeature.State
    
    public var linkID: String { link.id }
    
    public init(article: ArticleItem) {
      self.link = article
      self.isEditingTitle = false
      self.editedTitle = article.title
      self.editedMemo = article.userMemo
      self.isDeleted = false
      self.showToast = false
      self.summary = SummaryFeature.State(article: article)
    }
  }
  
  public enum Action: Equatable {
    case onAppear
    
    case editButtonTapped
    case titleChanged(String)
    case titleFocusChanged(Bool)
    case saveIfNeeded
    case saveSucceeded
    case saveFailed(String)
    
    case memoChanged(String)
    case memoFocusChanged(Bool)
    case saveMemoIfNeeded
    case saveMemoSucceeded
    case saveMemoFailed(String)
    
    case deleteTapped
    case deleteSucceeded
    case deleteFailed(String)
    
    case originalArticleTapped
    case refreshed(ArticleItem?)
    
    case editCompletedNotification
    case showToast
    case dismissToast
    
    case reminderStatusRequested
    case reminderStatusLoaded(date: Date?, isDenied: Bool)
    case reminderRowTapped
    case reminderPickerDismissed
    case reminderPicked(Date)
    case reminderAuthorizationDenied
    case reminderScheduled(Date)
    case reminderClearTapped
    case reminderSettingsTapped
    
    case summary(SummaryFeature.Action)
    
    case delegate(Delegate)
    public enum Delegate: Equatable {
      case route(AppRoute)
    }
  }
  
  public var body: some ReducerOf<Self> {
    Scope(state: \.summary, action: \.summary) {
      SummaryFeature()
    }
    
    Reduce { state, action in
      switch action {
      case .onAppear:
        analytics.track(UsageEvent.screenViewed(.linkDetail))
        state.editedTitle = state.link.title
        state.editedMemo  = state.link.userMemo
        state.hasEditedMemo = false
        return .merge(
          .run { @MainActor [linkID = state.link.id] send in
            do {
              try swiftDataClient.link.updateLinkLastViewed(linkID)
            } catch {
              print("Failed to update last viewed date: \(error)")
            }
            let linkItem = try swiftDataClient.link.fetchLink(id: linkID)
            await send(.refreshed(linkItem))
          },
          .run { send in
            for await _ in NotificationCenter.default.notifications(named: .editCompleted) {
              await send(.editCompletedNotification)
            }
          }
            .cancellable(id: CancelID.editNotification),
          reminderStatus(articleID: state.link.id)
        )
        
      case .editButtonTapped:
        state.isEditingTitle = true
        state.editedTitle = state.link.title
        return .none
        
      case .titleChanged(let text):
        state.editedTitle = text
        return .none
        
      case .titleFocusChanged(false):
        let current = state.link.title.trimmingCharacters(in: .whitespacesAndNewlines)
        let next = state.editedTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        state.isEditingTitle = false
        if !next.isEmpty, next != current {
          return .send(.saveIfNeeded)
        }
        return .none
        
      case .titleFocusChanged(true):
        return .none
        
      case .saveIfNeeded:
        let id = state.link.id
        let newTitle = state.editedTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !newTitle.isEmpty, newTitle != state.link.title else { return .none }
        return .run { @MainActor send in
          do {
            try swiftDataClient.link.updateLinkTitle(id, newTitle)
            await send(.saveSucceeded)
          } catch {
            await send(.saveFailed(error.localizedDescription))
          }
        }
        
      case .saveSucceeded:
        state.link.title = state.editedTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        return .none
        
      case .saveFailed(let error):
        print("제목 수정 실패:", error)
        return .none
        
      case let .memoChanged(text):
        state.editedMemo = text
        state.hasEditedMemo = true
        return .none
        
      case let .memoFocusChanged(hasFocus):
        if hasFocus == false {
          return .send(.saveMemoIfNeeded)
        }
        return .none
        
      case .saveMemoIfNeeded:
        let next = state.editedMemo.trimmingCharacters(in: .whitespacesAndNewlines)
        guard next != state.link.userMemo else { return .none }
        let id = state.link.id
        
        return .run { @MainActor send in
          do {
            try swiftDataClient.link.updateLinkMemo(id, next)
            await send(.saveMemoSucceeded)
          } catch {
            await send(.saveMemoFailed(error.localizedDescription))
          }
        }
        
      case .saveMemoSucceeded:
        let hadMemo = (state.link.userMemo ?? "").isEmpty == false
        state.link.userMemo = state.editedMemo.trimmingCharacters(in: .whitespacesAndNewlines)
        state.hasEditedMemo = false
        analytics.track(ConversionEvent.memoSaved(isEdit: hadMemo))
        return .none
        
      case .saveMemoFailed(let error):
        print("save memo failed:", error)
        return .none
        
      case .deleteTapped:
        let id = state.link.id
        return .run { @MainActor send in
          do {
            try swiftDataClient.link.deleteLinkById(id)
            await articleReminder.cancel([id])
            await send(.deleteSucceeded)
          } catch {
            await send(.deleteFailed(error.localizedDescription))
          }
        }
        
      case .deleteSucceeded:
        state.isDeleted = true
        NotificationCenter.default.post(
          name: .linkDeleted,
          object: ["deletedCount": 1]
        )
        return .none
        
      case .deleteFailed(let error):
        print("링크 삭제 실패:", error)
        return .none
        
      case .originalArticleTapped:
        return .send(.delegate(.route(.originalArticle(state.link))))
        
      case .refreshed(let item):
        if let item {
          state.link = item
          state.summary.article = item
        }
        return .none
        
      case .editCompletedNotification:
        print("수정 완료")
        return .send(.showToast)
        
      case .showToast:
        state.showToast = true
        return .run { send in
          try await Task.sleep(for: .seconds(2))
          await send(.dismissToast)
        }
        
      case .dismissToast:
        state.showToast = false
        return .none
        
      case .reminderStatusRequested:
        return reminderStatus(articleID: state.link.id)
        
      case let .reminderStatusLoaded(date, isDenied):
        state.reminderDate = date
        state.isReminderDenied = isDenied
        return .none
        
      case .reminderRowTapped:
        state.isReminderPickerPresented = true
        return reminderStatus(articleID: state.link.id)
        
      case .reminderPickerDismissed:
        state.isReminderPickerPresented = false
        return .none
        
      case .reminderPicked(let date):
        return .run { [articleID = state.link.id, title = state.link.title] send in
          guard await articleReminder.authorize().isGranted else {
            await send(.reminderAuthorizationDenied)
            return
          }
          guard await articleReminder.schedule(articleID, title, date) else { return }
          await send(.reminderScheduled(date))
        }
        
      case .reminderAuthorizationDenied:
        state.isReminderDenied = true
        return .none
        
      case .reminderScheduled(let date):
        state.reminderDate = date
        state.isReminderPickerPresented = false
        return .none
        
      case .reminderClearTapped:
        state.reminderDate = nil
        state.isReminderPickerPresented = false
        return .run { [articleID = state.link.id] _ in
          await articleReminder.cancel([articleID])
        }
        
      case .reminderSettingsTapped:
        return .run { _ in
          await articleReminder.openSettings()
        }
        
      case .summary:
        return .none
        
      case .delegate:
        return .none
      }
    }
  }
  
  public init() {}
  
  private func reminderStatus(articleID: String) -> Effect<Action> {
    .run { send in
      async let date = articleReminder.scheduledDate(articleID)
      async let isDenied = articleReminder.isDenied()
      await send(.reminderStatusLoaded(date: await date, isDenied: await isDenied))
    }
  }
}
