//
//  AppView.swift
//  TapTap
//
//  Created by 여성일 on 1/12/26.
//

import SwiftUI

import ComposableArchitecture

import Core
import DesignSystem
import OnboardingFeature
import Shared

struct AppView {
  @Bindable var store: StoreOf<AppFeature>

  private var isPad: Bool {
    UIDevice.current.userInterfaceIdiom == .pad
  }
}

extension AppView: View {
  var body: some View {
    ZStack {
      switch store.state.launchState {
      case .splash:
        SplashView()
        
      case .home:
        if let coordinatorStore = store.scope(state: \.appCoordinator, action: \.appCoordinator) {
          if isPad {
            PadHomeView(store: coordinatorStore)
          } else {
            AppCoordinatorView(store: coordinatorStore)
              .ignoresSafeArea()
          }
        }

      case .onboarding:
        if let onboardingStore = store.scope(state: \.onboardingCoordinator, action: \.onboardingCoordinator) {
          if isPad {
            Color.background.ignoresSafeArea()
            OnboardingCoordinatorView(store: onboardingStore)
              .frame(maxWidth: 520, maxHeight: 940)
              .clipShape(RoundedRectangle(cornerRadius: 24))
          } else {
            OnboardingCoordinatorView(store: onboardingStore)
              .ignoresSafeArea()
          }
        }
      }
    }
    .alert($store.scope(state: \.alert, action: \.alert))
    .animation(.easeInOut(duration: 0.3), value: store.state.launchState)
    .onAppear {
      store.send(.onAppear)
    }
  }
}
