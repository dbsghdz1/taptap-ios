//
//  UserDefaults.Dependency.swift
//  Shared
//
//  Created by 여성일 on 2/2/26.
//

import Foundation
import ComposableArchitecture

import Core

public struct UserDefaultsClient {
  private enum UserDefaultsKey: String, CaseIterable {
    case onboarding
    case hasDismissedFirstHighlightCard
    case needsExtensionGuide
    case hasActivatedExtension
  }
  
  public var saveOnboardingState: () throws -> Void
  public var loadOnboardingState: () throws -> Bool
  public var saveFirstHighlightCardDismissed: () -> Void
  public var loadFirstHighlightCardDismissed: () -> Bool
  public var saveNeedsExtensionGuide: () -> Void
  public var loadNeedsExtensionGuide: () -> Bool
  public var saveExtensionActivated: () -> Void
  public var loadExtensionActivated: () -> Bool
}

extension UserDefaultsClient: DependencyKey {
  static public let liveValue: Self = {
    let userDefaults: UserDefaults = .standard
    
    return Self(
      saveOnboardingState: {
        userDefaults.set(true, forKey: UserDefaultsKey.onboarding.rawValue)
      },
      
      loadOnboardingState: {
        let state = userDefaults.bool(forKey: UserDefaultsKey.onboarding.rawValue)
        return state
      },

      saveFirstHighlightCardDismissed: {
        userDefaults.set(true, forKey: UserDefaultsKey.hasDismissedFirstHighlightCard.rawValue)
      },

      loadFirstHighlightCardDismissed: {
        userDefaults.bool(forKey: UserDefaultsKey.hasDismissedFirstHighlightCard.rawValue)
      },

      saveNeedsExtensionGuide: {
        userDefaults.set(true, forKey: UserDefaultsKey.needsExtensionGuide.rawValue)
      },

      loadNeedsExtensionGuide: {
        userDefaults.bool(forKey: UserDefaultsKey.needsExtensionGuide.rawValue)
      },

      saveExtensionActivated: {
        userDefaults.set(true, forKey: UserDefaultsKey.hasActivatedExtension.rawValue)
      },

      loadExtensionActivated: {
        userDefaults.bool(forKey: UserDefaultsKey.hasActivatedExtension.rawValue)
      }
    )
  }()

  static public let testValue = Self(
    saveOnboardingState: unimplemented("UserDefaultsClient.saveOnboardingState"),
    loadOnboardingState: unimplemented("UserDefaultsClient.loadOnboardingState", placeholder: false),
    saveFirstHighlightCardDismissed: unimplemented("UserDefaultsClient.saveFirstHighlightCardDismissed"),
    loadFirstHighlightCardDismissed: unimplemented("UserDefaultsClient.loadFirstHighlightCardDismissed", placeholder: false),
    saveNeedsExtensionGuide: unimplemented("UserDefaultsClient.saveNeedsExtensionGuide"),
    loadNeedsExtensionGuide: unimplemented("UserDefaultsClient.loadNeedsExtensionGuide", placeholder: false),
    saveExtensionActivated: unimplemented("UserDefaultsClient.saveExtensionActivated"),
    loadExtensionActivated: unimplemented("UserDefaultsClient.loadExtensionActivated", placeholder: false)
  )
}

extension DependencyValues {
  public var userDefaultsClient: UserDefaultsClient {
    get { self[UserDefaultsClient.self] }
    set { self[UserDefaultsClient.self] = newValue }
  }
}
