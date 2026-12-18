//
//  ShareSettingView.swift
//  Feature
//
//  Created by 이안 on 11/12/25.
//

import AVKit
import SwiftUI

import ComposableArchitecture

import DesignSystem
import Shared

public struct ShareSettingView: View {
  let store: StoreOf<ShareSettingFeature>

  public init(store: StoreOf<ShareSettingFeature>) {
    self.store = store
  }
  
  @State private var isReady = false
}

extension ShareSettingView {
  public var body: some View {
    ZStack {
      Color.background.ignoresSafeArea()
      VStack(spacing: 16) {
        TopAppBarDefaultRightIconx(
          title: String(localized: "Share from Safari")
        ) {
          store.send(.backButtonTapped)
        }
        
        VStack(spacing: 30) {
          Text(String(localized: "Watch how to save a link from Safari."))
            .font(.B1_M)
            .foregroundStyle(.caption1)
            .multilineTextAlignment(.center)
          
          ZStack {
            if let videoURL = Constants.settingShareVideoURL {
              ZStack(alignment: .center) {
                Color.background.ignoresSafeArea()
                Image(systemName: "progress.indicator")
                  .resizable()
                  .scaledToFit()
                  .frame(width: 24, height: 24)
              }
              .opacity(isReady ? 0 : 1)

              CustomVideoView(
                url: videoURL,
                onReady: { isReady = true },
                videoGravity: .resizeAspect
              )
              .frame(width: 279, height: 450)
              .opacity(isReady ? 1: 0)
              .clipped()
              .cornerRadius(42)
              .overlay {
                RoundedRectangle(cornerRadius: 42)
                  .stroke(Color.divider2, lineWidth: 3)
                  .offset(y: -2)
              }
              .padding(.horizontal, 20)
              .overlay(
                Rectangle()
                  .foregroundStyle(.clear)
                  .background(
                    LinearGradient(
                      stops: [
                        Gradient.Stop(color: .bgButtonGrad1, location: 0.00),
                        Gradient.Stop(color: .bgButtonGrad2, location: 0.16),
                        Gradient.Stop(color: .bgButtonGrad3, location: 0.73),
                        Gradient.Stop(color: .bgButtonGrad4, location: 1.00),
                      ],
                      startPoint: UnitPoint(x: 0.47, y: 0.1),
                      endPoint: UnitPoint(x: 0.47, y: 0.15)
                    )
                  )
                  .offset(y: -10)
              )
              .padding(.bottom, 130)
            } else {
              Text(String(localized: "Couldn’t load the video"))
                .font(.B1_M)
                .foregroundStyle(.caption1)
            }
          }
        }
      }
    }
    .toolbar(.hidden)
    .onAppear {
      store.send(.onAppear)
    }
  }
}

#Preview {
  ShareSettingView(
    store: Store(
      initialState: ShareSettingFeature.State(),
      reducer: {
        ShareSettingFeature()
      })
  )
}
