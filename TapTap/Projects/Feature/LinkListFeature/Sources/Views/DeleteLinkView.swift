//
//  DeleteLinkView.swift
//  Feature
//
//  Created by 이안 on 10/22/25.
//

import SwiftUI

import ComposableArchitecture

import DesignSystem
import Core

public struct DeleteLinkView: View {
  @Bindable var store: StoreOf<DeleteLinkFeature>
  
  public init(store: StoreOf<DeleteLinkFeature>) {
    self.store = store
  }
  
  @State private var showScrollToTopButton = false
  @State private var showAlertDialog = false
}

extension DeleteLinkView {
  public var body: some View {
    ScrollViewReader { proxy in
      ZStack(alignment: .bottomTrailing) {
        Color.background.ignoresSafeArea()
        VStack(alignment: .leading, spacing: 0) {
          topContents
          middleContents
          bottomContents
        }
        
        ScrollFloatingButton(
          isVisible: $showScrollToTopButton,
          proxy: proxy,
          targetID: "moveTop"
        )
        .zIndex(1)
        .padding(.bottom, 50)
      }
      .onPreferenceChange(MoveScrollOffsetKey.self) { offsetY in
        withAnimation(.easeInOut(duration: 0.2)) {
          showScrollToTopButton = offsetY < -200
        }
      }
      .overlay {
        if showAlertDialog {
          Color.dim
            .ignoresSafeArea()
            .onTapGesture { showAlertDialog = false }
          
          AlertDialog(
            title: String(localized: "Delete selected links?"),
            subtitle: String(localized: "Deleted links can’t be recovered."),
            cancelTitle: String(localized: "Cancel"),
            onCancel: {
              showAlertDialog = false
            },
            buttonType: .delete(title: String(localized: "Delete")) {
              showAlertDialog = false
              store.send(.confirmDeleteTapped)
            }
          )
        }
      }
      .animation(.easeInOut(duration: 0.25), value: showAlertDialog)
    }
    .toolbar(.hidden)
    .task { store.send(.onAppear) }
  }
  
  /// 링크 삭제하기 네비게이션바
  private var topContents: some View {
    TopAppBarDefaultRightIconx(title: String(localized: "Delete link")) {
      store.send(.backButtonTapped)
    }
  }
  
  private var middleContents: some View {
    ScrollView(.vertical, showsIndicators: false) {
      VStack(spacing: 0) {
        Color.clear.frame(height: 0).id("moveTop")
        linkSelectView
        articleListView
        
          .background(
            GeometryReader { geo in
              Color.clear.preference(
                key: MoveScrollOffsetKey.self,
                value: geo.frame(in: .named("moveScroll")).minY
              )
            }
              .frame(height: 0)
          )
      }
    }
    .coordinateSpace(name: "moveScroll")
  }
  
  /// 링크 개수 + 선택
  private var linkSelectView: some View {
    HStack(spacing: 10) {
      Text(String(format: String(localized: "%@ (%@)"), String(describing: store.categoryName == "전체" ? String(localized: "All") : store.categoryName), String(describing: store.totalCount)))
        .font(.B2_M)
        .foregroundStyle(.caption3)
      
      Spacer()
      
      Text(String(localized: "Select all"))
        .font(.B2_SB)
        .foregroundStyle(.caption1)
      
      CheckboxButton(
        isOn: $store.isSelectAll,
        style: .clear,
        size: .small
      )
    }
    .padding(EdgeInsets(top: 8, leading: 24, bottom: 12, trailing: 24))
  }
  
  /// 아티클카드
  private var articleListView: some View {
    LazyVStack(spacing: 10) {
      ForEach(store.allLinks, id: \.id) { link in
        let binding = Binding<Bool>(
          get: { store.selectedLinks.contains(link.id) },
          set: { _ in store.send(.toggleSelect(link)) }
        )
        
        ArticleCard(
          title: link.title,
          categoryName: link.category?.categoryName ?? String(localized: "All"),
          imageURL: link.imageURL ?? "notImage",
          linkURL: link.urlString,
          dateString: link.createAt.formattedKoreanDate(),
          isSelected: binding,
          editMode: .active
        )
        .id(link.id)
        .contentShape(Rectangle())
        .onTapGesture {
          store.send(.toggleSelect(link))
        }
      }
    }
    .padding(.horizontal, 20)
    .padding(.bottom, 100)
  }
  
  /// 취소 + 삭제하기 버튼 모음
  private var bottomContents: some View {
    MainButton(
      store.selectedLinks.isEmpty ? String(localized: "Delete") : String(localized: "Delete") + " (\(store.selectedLinks.count))",
      style: .danger,
      isDisabled: store.selectedLinks.isEmpty,
      hasGradient: true
    ) {
      showAlertDialog = true
    }
    .padding(.bottom, 8)
  }
}

private struct MoveScrollOffsetKey: PreferenceKey {
  static var defaultValue: CGFloat = 0
  static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
    value = nextValue()
  }
}
