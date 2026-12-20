//
//  OnboardingSafariShare.swift
//  DesignSystem
//
//  Created by 홍 on 11/12/25.
//

import SwiftUI

import DesignSystem

public struct OnboardingSafariShare {
  public init() {}
}

extension OnboardingSafariShare: View {
  public var body: some View {
    HStack(spacing: 10) {
      VStack {
        Text(String(localized: "Share from Safari"))
          .font(.B2_SB)
          .foregroundStyle(.bl6)
        
        VStack(spacing: 0) {
          Group {
            Text(String(localized: "Highlights and notes"))
              .padding(.top, 24)
            Text(String(localized: "are saved together"))
          }
          .font(.B2_M)
          .foregroundStyle(.caption1)
          
          DesignSystemAsset.safariShareLight.swiftUIImage
            .resizable()
            .frame(width: 132, height: 200)
            .padding(.horizontal)
            .padding(.vertical)
        }
        .background(.bl1)
        .clipShape(RoundedRectangle(cornerRadius: 16))
      }
      
      VStack {
        Text(String(localized: "Add in TapTap"))
          .font(.B2_SB)
          .foregroundStyle(.caption1)
        
        VStack(spacing: 0) {
          Group {
            Text(String(localized: "Without highlights or notes,"))
              .padding(.top, 24)
            Text(String(localized: "only the link is saved"))
          }
          .font(.B2_M)
          .foregroundStyle(.caption1)
          
          DesignSystemAsset.safariShare.swiftUIImage
            .resizable()
            .frame(width: 132, height: 200)
            .padding(.horizontal)
            .padding(.vertical)
        }
        .background(Color.c14)
        .clipShape(RoundedRectangle(cornerRadius: 16))
      }
    }
  }
}

#Preview {
  OnboardingSafariShare()
}
