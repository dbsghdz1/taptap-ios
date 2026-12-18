//
//  FavoriteSettingView.swift
//  Feature
//
//  Created by 이안 on 11/12/25.
//

import AVKit
import SwiftUI

import ComposableArchitecture

import DesignSystem
import Shared

public struct FavoriteSettingView: View {
  let store: StoreOf<FavoriteSettingFeature>
  
  public init(store: StoreOf<FavoriteSettingFeature>) {
    self.store = store
  }
  
  @State private var isReady = false
}

extension FavoriteSettingView {
  public var body: some View {
    ZStack {
      Color.background.ignoresSafeArea()
      VStack(spacing: 16) {
        TopAppBarDefaultRightIconx(title: String(localized: "Set up favorites")) {
          store.send(.backButtonTapped)
        }
        
        VStack(spacing: 30) {
          Text(String(localized: "Add TapTap to favorites for easier sharing."))
            .font(.B1_M)
            .foregroundStyle(.caption1)
            .multilineTextAlignment(.center)
          
          ZStack {
            if let videoURL = Constants.settingFavoriteVideoURL {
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
                onReady: { isReady = true }, videoGravity: .resizeAspectFill
              )
              .opacity(isReady ? 1: 0)
              .cornerRadius(32)
              .clipped()
              .overlay {
                RoundedRectangle(cornerRadius: 32)
                  .stroke(Color.divider2, lineWidth: 3)
              }
              .padding(14)
            } else {
              Text(String(localized: "Couldn’t load the video"))
                .font(.B1_M)
                .foregroundStyle(.caption1)
            }
          }
        }
        .padding(.horizontal, 52)
      }
    }
    .toolbar(.hidden)
    .onAppear {
      store.send(.onAppear)
    }
  }
}

#Preview {
  FavoriteSettingView(
    store: Store(
      initialState: FavoriteSettingFeature.State(),
      reducer: {
        FavoriteSettingFeature()
      }))
}
