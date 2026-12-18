//
//  FirstHighlightCardView.swift
//  Feature
//
//  Created by 홍 on 10/29/25.
//

import SwiftUI

import DesignSystem

struct FirstHighlightCardView {
  let buttonTap: () -> Void
  let closeTap: () -> Void
}

extension FirstHighlightCardView: View {
  var body: some View {
    ZStack(alignment: .topTrailing) {
      VStack(spacing: 0) {
        Text(String(localized: "Double-tap a sentence in Safari to save it"))
          .font(.H3)
          .foregroundStyle(.text1)
          .frame(maxWidth: .infinity, alignment: .leading)
          .padding(.leading, 20)
          .padding(.top, 20)
        
        Text(String(localized: "Your highlights will appear here"))
          .font(.B2_M)
          .foregroundStyle(.caption1)
          .frame(maxWidth: .infinity, alignment: .leading)
          .padding(.leading, 20)
        
        DesignSystemAsset.tipImage.swiftUIImage
          .resizable()
          .frame(width: 300, height: 160)
          .padding(.top, 40)
        
        MainButton(String(localized: "Save your first highlight →")) {
          buttonTap()
        }
        .padding(.top, 40)
        .padding(.bottom, 24)
      }
      .background(.bl2)
      Button {
        closeTap()
      } label: {
        Image(icon: Icon.x)
          .resizable()
          .renderingMode(.template)
          .foregroundStyle(.iconGray)
          .frame(width: 24, height: 24)
          .frame(width: 44, height: 44)
          .contentShape(Rectangle())
          .padding(.trailing, 6)
      }
      .padding(.top, 12)
    }
  }
}

#Preview {
  FirstHighlightCardView() {
    
  } closeTap: {
    
  }
}
