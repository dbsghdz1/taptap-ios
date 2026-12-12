//
//  OnboardingSafariSettingFeature.swift
//  Feature
//
//  Created by 여성일 on 1/12/26.
//

import ComposableArchitecture

import AnalyticsKit
import Shared

@Reducer
public struct OnboardingSafariSettingFeature {
  @Dependency(\.analytics) var analytics
  @Dependency(\.safariExtensionClient) var safariExtensionClient

  @ObservableState
  public struct State: Equatable {
    var isAlert: Bool = false
    var hasOpenedSettings: Bool = false
    var opensSettingsDirectly: Bool
    var showsFullPath: Bool
    
    public init() {
      @Dependency(\.safariExtensionClient) var safariExtensionClient
      let opensDirectly = safariExtensionClient.opensSettingsDirectly()
      self.opensSettingsDirectly = opensDirectly
      self.showsFullPath = !opensDirectly
    }
  }
  
  public enum Action: Equatable {
    case onAppear
    case nextButtonTapped
    case alertCancelButtonTapped
    case alertConfirmButtonTapped
    case settingButtonTapped
    case settingsOpened
    case returnedFromSettings
    case extensionStateChecked(Bool?)
    case openOnboardingHighlightMemo
    
    case delegate(Delegate)
    public enum Delegate: Equatable {
      case route(AppRoute)
    }
  }
  
  public var body: some ReducerOf<Self> {
    Reduce { state, action in
      switch action {
      case .onAppear:
        state.hasOpenedSettings = false
        analytics.track(UsageEvent.onboardingStepViewed(step: 2, name: "safari_setting"))
        return .none
        
      case .settingButtonTapped:
        state.hasOpenedSettings = true
        return .run { [safariExtensionClient] _ in
          await safariExtensionClient.openSettings()
        }

      case .settingsOpened:
        state.hasOpenedSettings = true
        return .none

      case .returnedFromSettings:
        return .run { [safariExtensionClient] send in
          await send(.extensionStateChecked(safariExtensionClient.isEnabled()))
        }

      case .extensionStateChecked(let isEnabled):
        if let isEnabled {
          analytics.track(UsageEvent.extensionSettingReturned(isEnabled: isEnabled))
          analytics.setUserProperty(.isExtensionEnabled(isEnabled))
        }
        guard isEnabled != false else {
          state.hasOpenedSettings = false
          state.showsFullPath = true
          state.isAlert = true
          return .none
        }
        return .send(.delegate(.route(.onboardingHighlightMemo)))
        
      case .nextButtonTapped:
        if !state.hasOpenedSettings {
          state.isAlert = true
          return .none
        }
        return .send(.delegate(.route(.onboardingHighlightMemo)))
        
      case .alertCancelButtonTapped:
        state.isAlert = false
        return .none
        
      case .alertConfirmButtonTapped:
        state.isAlert = false
        return .send(.delegate(.route(.onboardingHighlightMemo)))
        
      case .openOnboardingHighlightMemo:
        return .send(.delegate(.route(.onboardingHighlightMemo)))
        
      case .delegate:
        return .none
      }
    }
  }
  
  public init() {}
}
