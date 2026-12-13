//
//  OnboardingSafariSettingView.swift
//  Feature
//
//  Created by 여성일 on 1/12/26.
//

import SwiftUI

import ComposableArchitecture

import DesignSystem

public struct OnboardingSafariSettingView {
  @Bindable var store: StoreOf<OnboardingSafariSettingFeature>
  
  public init(store: StoreOf<OnboardingSafariSettingFeature>) {
    self.store = store
  }
  
  @Environment(\.colorScheme) private var colorScheme
  @Environment(\.scenePhase) private var scenePhase
  
  @State private var currentPage: Int = 0
  @State private var pip: SimplePiPController?
  @State private var isOpeningSettings = false
}

extension OnboardingSafariSettingView: View {
  public var body: some View {
    VStack(spacing: 0) {
      OnboardingSafariSetting(currentPage: $currentPage, showsFullPath: store.showsFullPath)
      .padding(.top, 60)
      Spacer()
      HStack(spacing: 8) {
        MainButton2(
          "설정하기",
          style: store.opensSettingsDirectly ? .deep : .soft,
          hasGradient: false
        ) {
          playGuideVideoThenOpenSettings()
        }
        .buttonStyle(.plain)

        MainButton2(
          "다음",
          style: store.opensSettingsDirectly ? .soft : .deep,
          isDisabled: false
        ) {
          if currentPage < SafariSettingGuide(showsFullPath: store.showsFullPath).steps.count - 1 {
            withAnimation { currentPage += 1 }
          } else {
            store.send(.nextButtonTapped)
          }
        }
        .buttonStyle(.plain)
      }
      .background(Color.background)
      .padding(.bottom, 8)
      .padding(.horizontal, 20)
    }
    .background(Color.background)
    .toolbar(.hidden)
    .overlay {
      if store.isAlert && !store.hasOpenedSettings {
        ZStack {
          Color.dim.ignoresSafeArea()
          AlertDialog(
            title: "Safari 권한 허용을 확인해주세요",
            subtitle: "권한을 설정하지 않으면\n제공하는 기능 사용이 제한돼요!",
            cancelTitle: "취소",
            onCancel: { store.send(.alertCancelButtonTapped) },
            buttonType: .move(title: "확인", action: { store.send(.alertConfirmButtonTapped) })
          )
          .offset(y: 4)
        }
      }
    }
    .onChange(of: scenePhase) { _, newValue in
      if newValue == .active && store.hasOpenedSettings {
        pip?.stopPiP()
        pip = nil
        store.send(.returnedFromSettings)
      }
    }
    .onChange(of: store.showsFullPath) { _, _ in
      currentPage = 0
    }
    .onAppear {
      store.send(.onAppear)
    }
  }
}

extension OnboardingSafariSettingView {
  @MainActor
  private func playGuideVideoThenOpenSettings() {
    guard !isOpeningSettings else { return }
    isOpeningSettings = true

    Task {
      await playGuideVideo()
      if store.opensSettingsDirectly {
        store.send(.settingButtonTapped)
      } else {
        openSettings()
      }
      isOpeningSettings = false
    }
  }

  @MainActor
  private func playGuideVideo() async {
    let guide = SafariSettingGuide(showsFullPath: store.showsFullPath)
    guard pip == nil, let url = guide.videoURL(for: colorScheme) else { return }

    let pip = SimplePiPController(url: url)
    self.pip = pip
    await pip.playInPiP()
  }

  private func openSettings() {
    if let url = URL(string: "App-prefs:SAFARI") {
      UIApplication.shared.open(url)
    }
    
    store.send(.settingsOpened)
  }
}

