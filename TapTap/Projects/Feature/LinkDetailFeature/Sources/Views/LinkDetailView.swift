//
//  LinkDetailView.swift
//  Feature
//
//  Created by 이안 on 10/19/25.
//

import SwiftUI

import ComposableArchitecture

import DesignSystem
import Core
import OriginalFeature

public struct LinkDetailView {
  @Environment(\.dismiss) private var dismiss
  @Environment(\.scenePhase) private var scenePhase
  @Bindable var store: StoreOf<LinkDetailFeature>
  
  public init(store: StoreOf<LinkDetailFeature>) {
    self.store = store
  }
  
  @State private var selectedTab: LinkDetailSegment.Tab = .summary
  @FocusState private var titleFocused: Bool
  @State private var showAlertDialog = false
  @State private var startWebViewLoading = false
  @State private var isPickingReminderDate = false
}

extension LinkDetailView: View {
  public var body: some View {
    ZStack {
      Color.background
        .ignoresSafeArea()
      VStack {
        navigationBar
        ScrollView(.vertical, showsIndicators: false) {
          LazyVStack(spacing: 24) {
            articleContensts
            LazyVStack(spacing: .zero, pinnedViews: [.sectionHeaders]) {
              Section(header:  LinkDetailSegment(selectedTab: $selectedTab)) {
                bottomContents
              }
            }
          }
        }
        .scrollIndicators(.hidden)
      }
      .navigationBarHidden(true)
      .onAppear { store.send(.onAppear) }
      .onChange(of: titleFocused) { _, hasFocus in
        store.send(.titleFocusChanged(hasFocus))
      }
      .onChange(of: store.isDeleted) { _, deleted in
        if deleted { dismiss() }
      }
      .onChange(of: scenePhase) { _, phase in
        if phase == .active { store.send(.reminderStatusRequested) }
      }
      .task(id: store.reminderDate) {
        guard let date = store.reminderDate else { return }
        do {
          try await Task.sleep(for: .seconds(max(0, date.timeIntervalSinceNow) + 1))
          store.send(.reminderStatusRequested)
        } catch {}
      }
      .sheet(
        isPresented: Binding(
          get: { store.isReminderPickerPresented },
          set: { isPresented in
            if !isPresented { store.send(.reminderPickerDismissed) }
          }
        )
      ) {
        reminderSheet
      }
      
      if showAlertDialog {
        Color.dim
          .ignoresSafeArea()
          .onTapGesture { showAlertDialog = false }
        
        AlertDialog(
          title: String(localized: "Delete this link?"),
          subtitle: String(localized: "Deleted links can’t be recovered."),
          cancelTitle: String(localized: "Cancel"),
          onCancel: { showAlertDialog = false },
          buttonType: .delete(title: String(localized: "Delete")) {
            showAlertDialog = false
            store.send(.deleteTapped)
          }
        )
      }
      
      VStack {
        Spacer()
        if(store.showToast) {
          AlertIconBanner(
            icon: Image(icon: Icon.badgeCheck),
            title: String(localized: "Link updated"),
            iconColor: .badgeColor
          )
          .zIndex(1)
          .padding(.horizontal, 20)
          .padding(.bottom, 12)
        }
      }
      .animation(.easeInOut, value: store.showToast)
    }
  }
  
  /// 네비게이션바
  private var navigationBar: some View {
    TopAppBarDefaultDetail(
      title: "",
      onTapBackButton: { dismiss() },
      onTapSearchButton: {},
      onTapSettingButton: { showAlertDialog = true }
    )
  }
  
  /// 상단 컨텐츠
  private var articleContensts: some View {
    VStack(alignment: .leading, spacing: 24) {
      articleInfo
      articleLink
    }
    .padding(.horizontal, 20)
  }
  
  /// 기사 타이틀 + 정보 섹션
  private var articleInfo: some View {
    VStack(alignment: .leading, spacing: 24) {
      // 기사 타이틀
      HStack(alignment: .firstTextBaseline, spacing: 12) {
        // 편집중 일때
        if store.isEditingTitle || titleFocused {
          TextField(
            String(localized: "Title"),
            text: Binding(
              get: { store.editedTitle },
              set: { store.send(.titleChanged($0)) }
            )
          )
          .focused($titleFocused)
          .submitLabel(.done)
          .onSubmit { titleFocused = false }
        } else {
          Button {
            store.send(.editButtonTapped)
            DispatchQueue.main.async { titleFocused = true }
          } label: {
            Text(store.link.title)
              .font(.H1)
              .foregroundStyle(.text1)
              .multilineTextAlignment(.leading)
              .lineLimit(nil)
          }
          .buttonStyle(.plain)
        }
        
        Spacer()
        
        if !store.isEditingTitle && !titleFocused {
          Button {
            store.send(.editButtonTapped)
            DispatchQueue.main.async { titleFocused = true }
          } label: {
            Image(icon: Icon.edit)
              .resizable()
              .renderingMode(.template)
              .aspectRatio(contentMode: .fit)
              .frame(width: 24, height: 24)
              .contentShape(Rectangle())
              .foregroundStyle(.iconGray)
          }
          .buttonStyle(.plain)
        }
      }
      
      // 정보 섹션
      VStack(alignment: .leading, spacing: 12) {
        ArticleInfoItem(icon: Icon.calendar, text: store.link.createAt.formattedKoreanDate())
        ArticleInfoItem(icon: Icon.tag, text: store.link.category?.categoryName ?? String(localized: "All"))
        reminderInfoRow
      }
    }
  }
  
  private var reminderInfoRow: some View {
    Button {
      isPickingReminderDate = false
      store.send(.reminderRowTapped)
    } label: {
      HStack(spacing: 8) {
        Image(systemName: store.reminderDate == nil ? "bell" : "bell.fill")
          .font(.system(size: 18, weight: .medium))
          .frame(width: 24, height: 24)
          .foregroundStyle(.bl4)
        
        Text(reminderRowText)
          .font(.B1_M)
          .foregroundStyle(store.reminderDate == nil ? Color.caption1 : Color.bl6)
        
        Image(systemName: "chevron.right")
          .font(.system(size: 12, weight: .semibold))
          .foregroundStyle(.caption2)
      }
      .contentShape(Rectangle())
    }
    .buttonStyle(.plain)
  }
  
  private var reminderRowText: String {
    guard let date = store.reminderDate else { return String(localized: "Set reminder") }
    return String(format: String(localized: "Reminder: %@"), String(describing: ArticleReminderTime.text(for: date, now: Date())))
  }
  
  private var reminderSheetHeight: CGFloat {
    var height: CGFloat = 220
    if store.isReminderDenied { height += 104 }
    if isPickingReminderDate { height += 124 }
    if store.reminderDate != nil { height += 56 }
    return height
  }
  
  private var reminderSheet: some View {
    VStack(spacing: 0) {
      SheetHeader(title: String(localized: "When should we remind you?")) {
        store.send(.reminderPickerDismissed)
      }
      ReminderPicker(
        current: store.reminderDate,
        isDenied: store.isReminderDenied,
        showsSettingsButton: true,
        isPickingDate: $isPickingReminderDate,
        onPick: { date, option in store.send(.reminderPicked(date: date, option: option)) },
        onClear: { store.send(.reminderClearTapped) },
        onOpenSettings: { store.send(.reminderSettingsTapped) }
      )
    }
    .presentationDetents([.height(reminderSheetHeight)])
  }
  
  /// 링크 원문 보기
  private var articleLink: some View {
    Button {
      store.send(.originalArticleTapped)
    } label: {
      HStack(spacing: 12) {
        articleImage
        
        VStack(alignment: .leading, spacing: 4) {
          Text(String(localized: "View original and edit"))
            .font(.B1_M)
            .foregroundStyle(.text1)
            .lineLimit(1)
          
          Text(store.link.urlString)
            .lineLimit(1)
            .font(.C2)
            .foregroundStyle(.caption2)
        }
        
        Spacer()
        
        Image(icon: Icon.chevronRight)
          .renderingMode(.template)
          .resizable()
          .scaledToFit()
          .foregroundStyle(.icon)
          .frame(width: 24, height: 24)
      }
      .padding(12)
      .background {
        RoundedRectangle(cornerRadius: 12)
          .fill(.n0)
          .allowsHitTesting(false)
      }
    }
    .buttonStyle(.plain)
  }
  
  /// 기사 이미지
  private var articleImage: some View {
    CachedAsyncImage(url: URL(string: store.link.imageURL ?? "")) { phase in
      switch phase {
      case .empty:
        ProgressView()
          .frame(width: 48, height: 48)
          .cornerRadius(8)
      case .success(let image):
        image
          .resizable()
          .scaledToFill()
          .frame(width: 48, height: 48)
          .cornerRadius(8)
          .clipped()
          .clipShape(RoundedRectangle(cornerRadius: 6))
      case .failure:
        LinkImagePlaceholder(linkURL: store.link.urlString, width: 48, height: 48)
      }
    }
  }
  
  /// 하이라이트 + 추가메모
  private var bottomContents: some View {
    VStack {
      switch selectedTab {
      case .summary:
        if (store.link.highlights ?? []).isEmpty {
          EmptyLinkDetailView()
            .padding(.top, 80)
        } else {
          SummaryView(link: store.link, store: store.scope(state: \.summary, action: \.summary))
        }
      case .memo:
        ZStack(alignment: .bottom) {
          AddMemoView(
            text: Binding(
              get: { store.editedMemo },
              set: { store.send(.memoChanged($0)) }
            ),
            onFocusChanged: { hasFocus in
              store.send(.memoFocusChanged(hasFocus))
            },
            onDone: {
              store.send(.memoFocusChanged(false))
            }
          )
          .padding(20)
          
          Rectangle()
          //            .foregroundStyle(.clear)
            .fill(
              LinearGradient(
                stops: [
                  Gradient.Stop(color: .bgButtonGrad1, location: 0.00),
                  Gradient.Stop(color: .bgButtonGrad2, location: 0.16),
                  Gradient.Stop(color: .bgButtonGrad3, location: 0.73),
                  Gradient.Stop(color: .bgButtonGrad4, location: 1.00),
                ],
                startPoint: UnitPoint(x: 0.47, y: 1),
                endPoint: UnitPoint(x: 0.47, y: 0.15)
              )
            )
            .frame(height: 60)
        }
      }
    }
  }
}
