//
//  LinkEditSheetView.swift
//  Feature
//
//  Created by 이안 on 10/21/25.
//

import SwiftUI

import ComposableArchitecture

import DesignSystem

struct LinkEditSheetView: View {
  @Bindable var store: StoreOf<EditSheetFeature>
  
  var body: some View {
    VStack(spacing: 10) {
      SheetHeader(title: String(localized: "Edit links")) {
        store.send(.dismissButtonTapped)
      }
      
      VStack(spacing: 24) {
        ActionSheetButton(icon: Icon.moveThin, title: String(localized: "Move")) {
          store.send(.moveButtonTapped)
        }
        
        ActionSheetButton(icon: Icon.trash, title: String(localized: "Delete"), style: .danger) {
          store.send(.deleteButtonTapped)
        }
      }
    }
    .padding(.bottom, 58)
  }
}
