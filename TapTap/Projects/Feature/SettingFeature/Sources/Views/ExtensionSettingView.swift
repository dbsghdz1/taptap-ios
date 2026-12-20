//
//  ExtensionSettingView.swift
//  Feature
//
//  Created by 이안 on 11/12/25.
//

import AVKit
import SwiftUI

import ComposableArchitecture

import DesignSystem
import Shared

public struct ExtensionSettingView {
  @Bindable var store: StoreOf<ExtensionSettingFeature>
  
  public init(store: StoreOf<ExtensionSettingFeature>) {
    self.store = store
  }
  
  @Environment(\.colorScheme) private var colorScheme
  @Environment(\.scenePhase) private var scenePhase
  @State private var currentPage: Int = 0
  @State private var pip: SimplePiPController?
  @State private var isOpeningSettings = false

  private var guide: SafariSettingGuide {
    SafariSettingGuide(showsFullPath: store.showsFullPath)
  }
}

extension ExtensionSettingView: View {
  public var body: some View {
    VStack(spacing: 0) {
      TopAppBarDefaultRightIconx(title: String(localized: "Enable the Safari extension")) {
        store.send(.backButtonTapped)
      }
      VStack(spacing: 0) {
        Group {
          Text(String(localized: "Allow Safari access"))
          Text(String(localized: "to highlight and take notes"))
        }
        .font(.B1_M)
        .foregroundStyle(.caption1)
        TabView(selection: $currentPage) {
          ForEach(guide.steps.indices, id: \.self) { index in
            VStack(spacing: 0) {
              Text(guide.steps[index].text)
                .font(.B1_SB)
                .foregroundStyle(.text1)
                .multilineTextAlignment(.center)
                .padding(.bottom, 20)
              
              guide.steps[index].image
                .resizable()
                .scaledToFit()
                .frame(height: 323)
                .padding(.horizontal, 20)
            }
            .tag(index)
          }
        }
        .tabViewStyle(.page(indexDisplayMode: .never))
        .frame(height: 367)
        .padding(.top, 45)
        
        OnboardingPageControl(numberOfPages: guide.steps.count, currentPage: $currentPage)
          .padding(.top, 40)
      }
      .padding(.top)
      .padding(.horizontal, 20)
      Spacer()
        MainButton2(
          String(localized: "Set up"),
          style: .deep,
          hasGradient: false
        ) {
          playGuideVideoThenOpenSettings()
        }
        .buttonStyle(.plain)
        .padding(.horizontal, 20)
        .padding(.bottom, 8)
    }
    .background(Color.background)
    .toolbar(.hidden)
    .onAppear {
      store.send(.onAppear)
    }
    .onChange(of: scenePhase) { _, newValue in
      if newValue == .active {
        pip?.stopPiP()
        pip = nil
        store.send(.returnedFromSettings)
      }
    }
    .onChange(of: store.showsFullPath) { _, _ in
      currentPage = 0
    }
  }
}

extension ExtensionSettingView {
  @MainActor
  private func playGuideVideoThenOpenSettings() {
    guard !isOpeningSettings else { return }
    isOpeningSettings = true

    Task {
      if Constants.showsKoreanGuideVideos {
        await playGuideVideo()
      }
      store.send(.settingButtonTapped)
      if !store.opensSettingsDirectly {
        openSettings()
      }
      isOpeningSettings = false
    }
  }

  @MainActor
  private func playGuideVideo() async {
    guard pip == nil, let url = guide.videoURL(for: colorScheme) else { return }

    let pip = SimplePiPController(url: url)
    self.pip = pip
    await pip.playInPiP()
  }

  private func openSettings() {
    guard let url = URL(string: "App-prefs:SAFARI") else { return }
    UIApplication.shared.open(url)
  }
}

struct OnboardingPageControl: View {
  
  var numberOfPages: Int
  @Binding var currentPage: Int
  
  var body: some View {
    HStack(spacing: 8) {
      ForEach(0..<numberOfPages, id: \.self) { pagingIndex in
        
        let isCurrentPage = currentPage == pagingIndex
        let height = 8.0
        let width = isCurrentPage ? height * 2 : height
        
        Capsule()
          .fill(
            isCurrentPage ? .bl6 : .bl3.opacity(0.7)
          )
          .frame(width: width, height: height)
      }
    }
    .animation(.linear, value: currentPage)
  }
}
