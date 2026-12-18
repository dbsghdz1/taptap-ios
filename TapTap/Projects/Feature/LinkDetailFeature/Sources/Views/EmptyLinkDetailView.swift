//
//  EmptyLinkDetailView.swift
//  Feature
//
//  Created by 이안 on 10/27/25.
//

import SwiftUI

import ComposableArchitecture

import DesignSystem

struct EmptyLinkDetailView: View {
  var body: some View {
    VStack(alignment: .center, spacing: 8) {
      DesignSystemAsset.edit.swiftUIImage
        .resizable()
        .renderingMode(.template)
        .aspectRatio(contentMode: .fit)
        .foregroundStyle(.bl4)
        .frame(width: 24, height: 24)
        .padding(.bottom, 8)
      
      Text(String(localized: "No highlights yet"))
        .font(.B1_SB)
        .foregroundStyle(.text1)
      
      Text(String(localized: "Highlight key passages and take notes as you read."))
        .font(.C2)
        .foregroundStyle(.caption1)
        .multilineTextAlignment(.center)
    }
  }
}

#Preview {
  EmptyLinkDetailView()
}
