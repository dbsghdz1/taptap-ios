//
//  SafariInfoView.swift
//  Feature
//
//  Created by 홍 on 10/19/25.
//

import SwiftUI

import DesignSystem
import OnboardingFeature

struct SafariInfoView: View {
  let onConfirm: () -> Void
  @State var isOn: Bool = false
  
  var body: some View {
    VStack(spacing: 0) {
      Text(String(localized: "Adding a link manually"))
        .font(.B1_SB)
        .foregroundStyle(.text1)
        .padding(.top, 28)
        .padding(.bottom, 20)
      Text(String(localized: "To save highlights and notes,"))
        .font(.C1)
        .foregroundStyle(.caption1)
      Text(String(localized: "share directly from Safari."))
        .font(.B1_SB)
        .foregroundStyle(.caption1)
      OnboardingSafariShare()
        .padding(.top, 48)
        .padding(.horizontal, 20)
      Button {
        isOn.toggle()
      } label: {
        HStack(spacing: 8) {
          Image(icon: isOn ? Icon.checkFill : Icon.checkUnfill)
            .resizable()
            .scaledToFit()
            .frame(width: 15, height: 15)
          Text(String(localized: "Don’t show again"))
            .font(.B2_M)
            .foregroundStyle(.caption1)
        }
      }
      .frame(height: 32)
      .padding(.vertical, 24)

      MainButton(String(localized: "Got it"), hasGradient: true) {
        if isOn {
          UserDefaults.standard.set(true, forKey: "safariInfo")
        }
        onConfirm()
      }
      .padding(.bottom, 40)
    }
    .background(Color.background)
  }
}

#Preview {
  SafariInfoView(onConfirm: {})
}
