//
//  ShareBottomSheetView.swift
//  Nbs
//
//  Created by 여성일 on 10/18/25.
//

import SwiftData
import SwiftUI

import DesignSystem
import Core

// MARK: - Properties
struct ShareBottomSheetView: View {
  @Query(sort: [SortDescriptor<CategoryItem>(\.createdAt, order: .reverse)]) private var categories: [CategoryItem]
  @State private var selectedCategory: CategoryItem? = nil
  @State private var reminder: ShareReminder?
  let saveAction: (CategoryItem?) -> Void
  let onReminderChange: (ShareReminder?) -> Void
}

// MARK: - View
extension ShareBottomSheetView {
  var body: some View {
    NavigationStack {
      ZStack(alignment: .topLeading) {
        VStack(alignment: .center, spacing: 0) {
          Separator()
          HeaderView
          Spacer()
          CategoryListView
            .frame(height: 109)
          Spacer()
          ReminderRowLink
            .padding(.bottom, 12)
          MainButton(String(localized: "Save")) {
            saveAction(selectedCategory)
          }
          .padding(.bottom, 16)
        }
        .padding(.top, 8)
      }
    }
    .frame(minHeight: 404)
    .clipShape(RoundedRectangle(cornerRadius: 16))
    .onChange(of: reminder) { _, reminder in
      onReminderChange(reminder)
    }
  }
  
  private var HeaderView: some View {
    HStack {
      Text(String(localized: "Choose a category"))
        .font(.B1_SB)
        .foregroundStyle(.text1)
      Spacer()
      HStack {
        NavigationLink {
          ShareInputTitleView()
        } label: {
          HStack(spacing: 4) {
            Image(icon: Icon.plus)
              .renderingMode(.template)
              .resizable()
              .frame(width: 15, height: 15)
              .foregroundStyle(.bl6)
              .padding(.leading, 10)
            
            Text(String(localized: "New category"))
              .font(.B2_SB)
              .foregroundStyle(.bl6)
              .padding(.trailing, 16)
          }
          .frame(width: 113)
          .padding(.vertical, 6)
          .background(.bl1)
          .clipShape(.capsule)
        }
      }
    }
    .padding(.top, 16)
    .padding(.horizontal, 20)
  }
  
  private var ReminderRowLink: some View {
    NavigationLink {
      ShareReminderPickerView(selection: $reminder)
    } label: {
      ShareReminderRow(
        timeText: reminder.map { ArticleReminderTime.text(for: $0.date, now: Date()) }
      )
      .padding(.horizontal, 20)
    }
  }

  private var CategoryListView: some View {
    ScrollView(.horizontal, showsIndicators: false) {
      LazyHStack(spacing: 16) {
        CategoryButton(
          title: String(localized: "All"),
          icon: "primaryCategoryIcon16",
          isOn: Binding(
            get: { self.selectedCategory == nil},
            set: { isOn in
              if isOn {
                self.selectedCategory = nil
              }
            })
        )
        ForEach(categories) { category in
          CategoryButton(
            title: category.categoryName,
            icon: category.icon.name,
            isOn: Binding(
              get: { self.selectedCategory == category },
              set: { isOn in
                if isOn {
                  self.selectedCategory = category
                }
              }
            )
          )
        }
      }
      .padding(.horizontal, 20)
    }
  }
}
