//
//  SettingView.swift
//  Feature
//
//  Created by 이안 on 11/5/25.
//

import SwiftUI

import ComposableArchitecture

import DesignSystem
import Core
import Shared

/// 앱 메인 설정뷰
public struct SettingView {
  @Environment(\.openURL) private var openURL
  
  @Bindable var store: StoreOf<SettingFeature>
  
  public init(store: StoreOf<SettingFeature>) {
    self.store = store
  }
}

// MARK: View
extension SettingView: View {
  public var body: some View {
    ZStack {
      Color.background.ignoresSafeArea()
      
      VStack {
        navigationBar
        scrollView
      }
    }
    .toolbar(.hidden)
    .onAppear {
      store.send(.onAppear)
    }
  }
  
  private var navigationBar: some View {
    TopAppBarDefaultRightIconx(title: String(localized: "Settings")) {
      store.send(.backButtonTapped)
    }
  }
  
  private var scrollView: some View {
    ScrollView(.vertical, showsIndicators: false) {
      topContents
      
      Rectangle()
        .fill(.divider1)
        .frame(height: 1)
      
      bottomContents
    }
    .padding(.horizontal, 20)
  }
  
  private var topContents: some View {
    VStack(alignment: .leading, spacing: 10) {
      Text(String(localized: "Tips"))
        .font(.B2_M)
        .foregroundStyle(.caption1)
        .multilineTextAlignment(.leading)
        .frame(height: 32)
      
      tipGrid
    }
    .padding(.bottom, 24)
  }
  
  private var tipGrid: some View {
    LazyVGrid(
      columns: [
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12)
      ],
      spacing: 12
    ) {
      SettingTipCard(
        icon: DesignSystemAsset.settingSafari.swiftUIImage,
        title: String(localized: "Enable the Safari extension")
      ) {
        store.send(.safariExtensionTipTapped)
      }
      
      SettingTipCard(
        icon: DesignSystemAsset.settingHighlight.swiftUIImage,
        title: String(localized: "Practice highlighting and taking notes")
      ) {
        store.send(.highlightTipTapped)
      }
      
      if Constants.showsKoreanGuideVideos {
        SettingTipCard(
          icon: DesignSystemAsset.settingShare.swiftUIImage,
          title: String(localized: "Share to TapTap")
        ) {
          store.send(.shareTipTapped)
        }

        SettingTipCard(
          icon: DesignSystemAsset.settingFavorite.swiftUIImage,
          title: String(localized: "Set up favorites")
        ) {
          store.send(.favoriteTipTapped)
        }
      }
    }
  }
  
  private var bottomContents: some View {
    VStack(alignment: .leading, spacing: .zero) {
      Text(String(localized: "About"))
        .font(.B2_M)
        .foregroundStyle(.caption1)
        .multilineTextAlignment(.leading)
        .frame(height: 32)
      
      infoList
        .padding(.bottom, 16)
      teamInfo
    }
    .padding(.top, 12)
  }
  
  private var infoList: some View {
    VStack(spacing: .zero) {
      InfoListItem(
        icon: Icon.info,
        title: String(localized: "App version"),
        trailing: .text { Constants.appVersion }
      )
      
      InfoListItem(
        icon: Icon.shield, title: String(localized: "Privacy policy"),
        trailing: .chevron
      ) {
        store.send(.privacyPolicyTapped)
      }
      
      InfoListItem(
        icon: Icon.file, title: String(localized: "Terms of use"),
        trailing: .chevron
      ) {
        store.send(.termsOfServiceTapped)
      }
      
      InfoListItem(
        icon: Icon.opensource,
        title: String(localized: "Open source licenses"),
        trailing: .chevron
      ) {
        store.send(.openSourceTapped)
      }
      
      InfoListItem(
        icon: Icon.heart,
        title: String(localized: "About TapTap"),
        trailing: .chevron
      ) {
        if let url = URL(string: Constants.notionLink) {
          openURL(url)
        }
        
        store.send(.serviceOpenLinkTapped)
      }
    }
  }
  
  private var teamInfo: some View {
    VStack(alignment: .leading, spacing: .zero) {
      Rectangle()
        .fill(.divider1)
        .frame(height: 1)
        .padding(.bottom, 24)
      
      Group{
        Text("Designed by 조혜준, 진서영.")
        Text("Developed by 김윤홍, 여성일, 이승진.")
        Text("Managed by 신지현.")
      }
      .font(.C2)
      .foregroundStyle(.caption3)
    }
    .padding(.bottom, 68)
  }
}

#Preview {
  SettingView(store: Store(initialState: SettingFeature.State(), reducer: {
    SettingFeature()
  }))
}
