//
//  ExtensionSettingFeature.swift
//  Feature
//
//  Created by 이안 on 11/12/25.
//

import ComposableArchitecture

import Core
import AnalyticsKit
import Shared

@Reducer
public struct ExtensionSettingFeature {
  @Dependency(\.analytics) var analytics
  @Dependency(\.safariExtensionClient) var safariExtensionClient
  @ObservableState
  public struct State: Equatable {
    var currentPage: Int = 1
    var opensSettingsDirectly: Bool
    var showsFullPath: Bool
    var hasOpenedSettings = false
    public init() {
      @Dependency(\.safariExtensionClient) var safariExtensionClient
      let opensDirectly = safariExtensionClient.opensSettingsDirectly()
      self.opensSettingsDirectly = opensDirectly
      self.showsFullPath = !opensDirectly
    }
  }
  
  public enum Action: Equatable {
    case onAppear
    case settingButtonTapped
    case returnedFromSettings
    case extensionStateChecked(Bool)
    case backButtonTapped
    case naviPush
    
    case delegate(Delegate)
    public enum Delegate: Equatable {
      case route(AppRoute)
    }
  }
  
  public var body: some ReducerOf<Self> {
    Reduce { state, action in
      switch action {
      case .onAppear:
        analytics.track(UsageEvent.screenViewed(.settingExtension))
        return .none

      case .backButtonTapped:
        return .send(.delegate(.route(.back)))
        
      case .settingButtonTapped:
        analytics.track(UsageEvent.settingRowTapped(row: "open_ios_settings"))
        state.hasOpenedSettings = true
        guard state.opensSettingsDirectly else { return .none }
        return .run { [safariExtensionClient] _ in
          await safariExtensionClient.openSettings()
        }

      case .returnedFromSettings:
        guard state.hasOpenedSettings else { return .none }
        state.hasOpenedSettings = false
        return .run { [safariExtensionClient] send in
          guard let isEnabled = await safariExtensionClient.isEnabled() else { return }
          await send(.extensionStateChecked(isEnabled))
        }

      case .extensionStateChecked(let isEnabled):
        analytics.track(UsageEvent.extensionSettingReturned(isEnabled: isEnabled))
        analytics.setUserProperty(.isExtensionEnabled(isEnabled))
        if !isEnabled {
          state.showsFullPath = true
        }
        return .none
        
      case .naviPush:
        analytics.track(UsageEvent.safariGuideViewed)
        return .none
        
      case .delegate:
        return .none
      }
    }
  }
  
  public init() {}
}
