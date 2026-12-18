//
//  OnboardingFinishView.swift
//  Feature
//
//  Created by 여성일 on 1/15/26.
//

import SwiftUI

import ComposableArchitecture

import DesignSystem

public struct OnboardingFinishView {
  public let store: StoreOf<OnboardingFinishFeature>
  
  public init(store: StoreOf<OnboardingFinishFeature>) {
    self.store = store
  }
}

extension OnboardingFinishView: View {
  public var body: some View {
    VStack(spacing: 0) {
      HStack(spacing: 8) {
        Text(String(localized: "Get started with TapTap"))
          .font(.H2)
          .foregroundStyle(.text1)
      }
      .frame(maxWidth: .infinity, alignment: .leading)
      .padding(.leading, 20)
      .padding(.top, 60)

      Text(String(localized: "Make reading, highlighting and taking notes a daily habit with TapTap."))
        .font(.C1)
        .foregroundStyle(.caption2)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.leading, 20)
        .padding(.top, 8)

      DesignSystemAsset.appStartLight.swiftUIImage
        .resizable()
        .scaledToFit()
        .padding(.horizontal, 30)
        .padding(.top, 55)
      Spacer()
      MainButton(String(localized: "Get started")) {
        store.send(.startButtonTapped)
      }
      .buttonStyle(.plain)
      .padding(.bottom, 8)
    }
    .toolbar(.hidden)
    .background(Color.background)
    .onAppear {
      store.send(.onAppear)
    }
  }
}
