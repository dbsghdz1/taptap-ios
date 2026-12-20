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
  @Dependency(\.date.now) var now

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
    var reminderRevision = 0
    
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
    case reminderStatusLoaded(date: Date?, isDenied: Bool, revision: Int)
    case reminderRowTapped
    case reminderPickerDismissed
    case reminderPicked(date: Date, option: ArticleReminderOption)
    case reminderPermissionAnswered(isGranted: Bool)
    case reminderAuthorizationDenied
    case reminderScheduled(date: Date, option: ArticleReminderOption, isChange: Bool)
    case reminderClearTapped
    case reminderCancelled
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
          reminderStatus(articleID: state.link.id, revision: state.reminderRevision)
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
        return reminderStatus(articleID: state.link.id, revision: state.reminderRevision)
        
      case let .reminderStatusLoaded(date, isDenied, revision):
        state.isReminderDenied = isDenied
        if revision == state.reminderRevision {
          state.reminderDate = date
        }
        return .none
        
      case .reminderRowTapped:
        state.isReminderPickerPresented = true
        analytics.track(ArticleReminderEvent.pickerViewed(surface: .linkDetail))
        return reminderStatus(articleID: state.link.id, revision: state.reminderRevision)
        
      case .reminderPickerDismissed:
        state.isReminderPickerPresented = false
        return .none
        
      case let .reminderPicked(date, option):
        let title = ArticleReminder.title(for: state.link.title, urlString: state.link.urlString)
        return .run { [articleID = state.link.id] send in
          let authorization = await articleReminder.authorize()
          if authorization.didPrompt {
            await send(.reminderPermissionAnswered(isGranted: authorization.isGranted))
          }
          guard authorization.isGranted else {
            await send(.reminderAuthorizationDenied)
            return
          }
          let isChange = await articleReminder.scheduledDate(articleID) != nil
          guard await articleReminder.schedule(articleID, title, date) else { return }
          await send(.reminderScheduled(date: date, option: option, isChange: isChange))
        }
        
      case .reminderPermissionAnswered(let isGranted):
        analytics.track(ArticleReminderEvent.permissionAnswered(surface: .linkDetail, isGranted: isGranted))
        return .none
        
      case .reminderAuthorizationDenied:
        state.isReminderDenied = true
        return .none
        
      case let .reminderScheduled(date, option, isChange):
        state.reminderDate = date
        state.reminderRevision += 1
        state.isReminderPickerPresented = false
        analytics.track(
          ArticleReminderEvent.set(
            surface: .linkDetail,
            option: option.analyticsOption,
            leadHours: ArticleReminderTime.leadHours(from: now, to: date),
            isChange: isChange
          )
        )
        return .none
        
      case .reminderClearTapped:
        state.reminderDate = nil
        state.reminderRevision += 1
        state.isReminderPickerPresented = false
        return .run { [articleID = state.link.id] send in
          let wasScheduled = await articleReminder.scheduledDate(articleID) != nil
          await articleReminder.cancel([articleID])
          if wasScheduled {
            await send(.reminderCancelled)
          }
        }
        
      case .reminderCancelled:
        analytics.track(ArticleReminderEvent.cancelled(surface: .linkDetail))
        return .none
        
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
  
  private func reminderStatus(articleID: String, revision: Int) -> Effect<Action> {
    .run { send in
      async let date = articleReminder.scheduledDate(articleID)
      async let isDenied = articleReminder.isDenied()
      await send(.reminderStatusLoaded(date: await date, isDenied: await isDenied, revision: revision))
    }
  }
}

private extension ArticleReminderOption {
  var analyticsOption: ArticleReminderEvent.Option {
    switch self {
    case .tomorrowEvening: return .tomorrowEvening
    case .custom: return .custom
    }
  }
}
