//
//  HighlightEditFeature.swift
//  Feature
//
//  Created by 여성일 on 11/10/25.
//

import ComposableArchitecture

import Core
import Shared

@Reducer
public struct HighlightEditFeature {
  @Dependency(\.dismiss) var dismiss
  
  @ObservableState
  public struct State: Equatable {
    public enum Context: Equatable {
      case comment(Comment)
      case highlight(HighlightItem)
    }
    
    var context: Context
    var isShowDeleteModal: Bool = false
    
    var title: String {
      switch context {
      case .highlight:
        return String(localized: "Edit highlight")
      case .comment:
        return String(localized: "Edit note")
      }
    }
    
    var alertTitle: String {
      switch context {
      case .highlight:
        return String(localized: "Delete this highlight?")
      case .comment:
        return String(localized: "Delete this note?")
      }
    }
    
    var alertSubTitle: String {
      switch context {
      case .highlight:
        return String(localized: "This also deletes its notes. You can’t undo this.")
      case .comment:
        return String(localized: "Deleted notes can’t be recovered.")
      }
    }
  }
  
  public enum Action: Equatable {
    case dismissButtonTapped
    case editButtonTapped
    case deleteButtonTapped
    case confirmDeleteButtonTapped
    case canceleDeleteButtonTapped
    
    public enum Delegate: Equatable {
      case dismiss
      case add(HighlightItem)
      case edit(Comment)
      case delete(State.Context)
    }
    
    case delegate(Delegate)
  }
  
  public var body: some ReducerOf<Self> {
    Reduce { state, action in
      switch action {
      case .dismissButtonTapped:
        return .send(.delegate(.dismiss))
      case .editButtonTapped:
        switch state.context {
        case .comment(let comment):
          return .send(.delegate(.edit(comment)))
        case .highlight(let highlight):
          return .send(.delegate(.add(highlight)))
        }
      case .deleteButtonTapped:
        state.isShowDeleteModal = true
        return .none
      case .confirmDeleteButtonTapped:
        state.isShowDeleteModal = false
        return .merge(
          .send(.delegate(.delete(state.context))),
          .send(.delegate(.dismiss))
        )
      case .canceleDeleteButtonTapped:
        state.isShowDeleteModal = false
        return .none
      case .delegate:
        return .none
      }
    }
  }
  
  public init() {}
}
