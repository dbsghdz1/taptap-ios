//
//  RootWrapperView.swift
//  Nbs
//
//  Created by 여성일 on 10/19/25.
//

import SwiftData
import SwiftUI

import DesignSystem
import Core

struct RootWrapperView: View {
  let container: ModelContainer
  let isURLExisting: Bool
  let saveAction: (CategoryItem?) -> Void
  let onReminderChange: (ShareReminder?) -> Void
  
  var body: some View {
    ZStack(alignment: .topLeading) {
      if isURLExisting {
        ReadyExistSheetView()
      } else {
        ShareBottomSheetView(saveAction: saveAction, onReminderChange: onReminderChange)
      }
    }
    .clipShape(RoundedRectangle(cornerRadius: 16))
    .modelContainer(container)
    .ignoresSafeArea(edges: .bottom)
  }
}
