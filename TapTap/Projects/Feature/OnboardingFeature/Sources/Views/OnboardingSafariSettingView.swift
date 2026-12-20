//
//  OnboardingSafariSettingView.swift
//  Feature
//
//  Created by 여성일 on 1/12/26.
//

import SwiftUI

import ComposableArchitecture

import DesignSystem
import Shared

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
          String(localized: "Set up"),
          style: store.opensSettingsDirectly ? .deep : .soft,
          hasGradient: false
        ) {
          playGuideVideoThenOpenSettings()
        }
        .buttonStyle(.plain)

        MainButton2(
          String(localized: "Next"),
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
            title: String(localized: "Check Safari permissions"),
            subtitle: String(localized: "Some features need Safari permissions."),
            cancelTitle: String(localized: "Cancel"),
            onCancel: { store.send(.alertCancelButtonTapped) },
            buttonType: .move(title: String(localized: "OK"), action: { store.send(.alertConfirmButtonTapped) })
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
      if Constants.showsKoreanGuideVideos {
        await playGuideVideo()
      }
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

