//
//  HighlightEditSheetView.swift
//  Feature
//
//  Created by 여성일 on 11/10/25.
//

import SwiftUI

import ComposableArchitecture

import DesignSystem

// MARK: - Properties
struct HighlightEditSheetView: View {
  let store: StoreOf<HighlightEditFeature>
}

// MARK: - View
extension HighlightEditSheetView {
  var body: some View {
    ZStack(alignment: .topLeading) {
      Color.background.ignoresSafeArea()
      VStack(spacing: 0) {
        SheetHeader(title: store.title) {
          store.send(.dismissButtonTapped)
        }
        
        switch store.context {
        case .comment:
          VStack(spacing: 8) {
            ActionSheetButton(icon: Icon.edit2, title: String(localized: "Edit")) {
              store.send(.editButtonTapped)
            }
            .padding(.vertical, 8)
            ActionSheetButton(icon: Icon.trash, title: String(localized: "Delete"), style: .danger) {
              store.send(.deleteButtonTapped)
            }
            .padding(.vertical, 8)
          }
          .padding(.bottom, 12)
        case .highlight:
          VStack(spacing: 8) {
            ActionSheetButton(icon: Icon.edit2, title: String(localized: "Add note")) {
              store.send(.editButtonTapped)
            }
            .padding(.vertical, 8)
            ActionSheetButton(icon: Icon.trash, title: String(localized: "Delete"), style: .danger) {
              store.send(.deleteButtonTapped)
            }
            .padding(.vertical, 8)
          }
          .padding(.bottom, 12)
        }
        
      }
    }
    .fullScreenCover(isPresented: .constant(store.isShowDeleteModal)) {
      ZStack(alignment: .center) {
        Color.dim.ignoresSafeArea()
        
        AlertDialog(
          title: store.alertTitle,
          subtitle: store.alertSubTitle,
          onCancel: { store.send(.canceleDeleteButtonTapped)},
          buttonType: .delete(title: String(localized: "Delete"), action: {
            store.send(.confirmDeleteButtonTapped)
          })
        )
      }
      .background(AlertClearBackgroundView())
    }
    .transaction { transaction in
      transaction.disablesAnimations = true
    }
  }
}

