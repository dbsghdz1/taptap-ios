//
//  HighlightEmptyView.swift
//  MacLinkDetailFeature
//
//  Created by 이승진 on 6/17/26.
//

import SwiftUI

import DesignSystem

struct HighlightEmptyView: View {
  let onOpenOriginalLink: () -> Void

  var body: some View {
    VStack(alignment: .center, spacing: 10) {
      DesignSystemAsset.emptyImage.swiftUIImage
        .resizable()
        .scaledToFit()
        .frame(width: 160, height: 160)
      
      Text(String(localized: "No highlights yet"))
        .font(.B1_SB)
        .foregroundStyle(.caption1)
        .frame(maxWidth: .infinity)
      
      Text(String(localized: "Highlight key passages and take notes as you read."))
        .font(.B1_M)
        .foregroundStyle(.caption3)
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)

      Button(action: onOpenOriginalLink) {
        HStack(spacing: 8) {
          Image(icon: Icon.linkMac)
            .resizable()
            .renderingMode(.template)
            .frame(width: 20, height: 20)

          Text(String(localized: "View original"))
            .font(.H4_SB)
        }
        .foregroundStyle(.textw)
        .padding(.horizontal, 18)
        .frame(height: 44)
        .macHoverBackground(cornerRadius: 10, normal: .bgBtn, hovered: .bl7)
      }
      .buttonStyle(.plain)
      .padding(.top, 70)
    }
    .frame(maxWidth: .infinity)
    .padding(.vertical, 160)
  }
}

#Preview {
  HighlightEmptyView {}
    .frame(width: 600, height: 500)
}
