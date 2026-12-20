
//
//  EditCategoryIconName.swift
//  Feature
//
//  Created by 홍 on 10/21/25.
//

import SwiftUI

import ComposableArchitecture

import DesignSystem
import Core
import Shared

public struct EditCategoryIconNameView {
  @Bindable var store: StoreOf<EditCategoryIconNameFeature>
  
  public init(store: StoreOf<EditCategoryIconNameFeature>) {
    self.store = store
  }
  
  @FocusState private var isFocused: Bool
  
  let columns = [
    GridItem(.flexible(), spacing: 16),
    GridItem(.flexible(), spacing: 16),
    GridItem(.flexible(), spacing: 16),
    GridItem(.flexible(), spacing: 16)
  ]
}

extension EditCategoryIconNameView: View {
  public var body: some View {
    ZStack(alignment: .leading) {
      VStack(spacing: 0) {
        TopAppBarDefaultRightIconx(title: String(localized: "Edit category")) {
          store.send(.backButtonTapped)
        }
        
        JNTextField(
          text: $store.categoryName.sending(\.setCategoryName),
          style: $store.textFieldStyle.sending(\.setTextFieldStyle),
          placeholder: String(localized: "Enter a category name"),
          caption: String(localized: "This category already exists"),
          header: String(localized: "Category name")
        )
        .focused($isFocused)

        CategoryIconScrollView(selectedIcon: $store.selectedIcon.sending(\.selectIcon))
        MainButton(
          String(localized: "Done"),
          isDisabled: store.categoryName.isEmpty,
          hasGradient: true
        ) {
          store.send(.compeleteButtonTapped)
        }
      }
      .background(DesignSystemAsset.background.swiftUIColor)
      .onTapGesture {
        isFocused = false
      }
      
      Color.clear
        .frame(width: 50)
        .padding(.top, 60)
        .contentShape(Rectangle())
        .allowsHitTesting(false)
        .gesture(
          DragGesture()
            .onEnded { value in
              if value.translation.width > 80 {
                store.send(.backGestureSwiped)
              }
            }
        )
    }
    .toolbar(.hidden)
    .ignoresSafeArea(.keyboard)
    .overlay {
      if store.isAlert {
        ZStack {
          Color.dim.ignoresSafeArea()
          AlertDialog(
            title: String(localized: "Discard changes to this category?"),
            subtitle: String(localized: "If you leave, your changes won’t be saved."),
            cancelTitle: String(localized: "Cancel"),
            onCancel: { store.send(.confirmAlertDismissed) },
            buttonType: .move(title: String(localized: "Leave"), action: {
              store.send(.confirmAlertConfirmButtonTapped)
            })
          )
        }
      }
    }
  }
}
