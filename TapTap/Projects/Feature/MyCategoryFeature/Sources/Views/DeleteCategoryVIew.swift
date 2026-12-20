//
//  DeleteCategoryVIew.swift
//  Feature
//
//  Created by 홍 on 10/21/25.
//

import SwiftUI

import ComposableArchitecture

import DesignSystem
import Shared

public struct DeleteCategoryView {
  let store: StoreOf<DeleteCategoryFeature>
  
  public init(store: StoreOf<DeleteCategoryFeature>) {
    self.store = store
  }
}

extension DeleteCategoryView: View {
  public var body: some View {
    VStack(spacing: 15) {
      TopAppBarDefaultRightIconx(
        title: String(localized: "Delete category"),
        onTapBackButton: { store.send(.backButtonTapped) }
      )
      CategoryGridView(
        store: store.scope(
          state: \.categoryGrid,
          action: \.categoryGrid
        )
      )
      MainButton(
        String(format: String(localized: "Delete (%@)"), String(describing: store.selectedCategories.count)),
        style: .danger,
        isDisabled: store.selectedCategories.isEmpty
      ) {
        store.send(.deleteButtonTapped)
      }
    }
    .background(DesignSystemAsset.background.swiftUIColor)
    .toolbar(.hidden)
    .overlay {
      if store.isAlert {
        ZStack {
          Color.dim.ignoresSafeArea()
          AlertDialog(
            title: String(format: String(localized: "Delete selected categories (%@)?"), String(describing: store.selectedCategories.count)),
            subtitle: String(localized: "Links will stay in All."),
            cancelTitle: String(localized: "Cancel"),
            onCancel: { store.send(.confirmAlertDismissed) },
            buttonType: .delete(title: String(localized: "Delete"), action: {
              store.send(.confirmAlertConfirmButtonTapped)
            })
          )
        }
      }
    }
  }
}
