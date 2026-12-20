//
//  OnboardingSafariSetting.swift
//  DesignSystem
//
//  Created by 홍 on 11/25/25.
//

import SwiftUI

import DesignSystem

public struct OnboardingSafariSetting {
  @Binding var currentPage: Int
  let showPage: Bool = true
  let guide: SafariSettingGuide
  
 public init(currentPage: Binding<Int>, showsFullPath: Bool) {
   self._currentPage = currentPage
   self.guide = SafariSettingGuide(showsFullPath: showsFullPath)
  }
}

extension OnboardingSafariSetting: View {
  public var body: some View {
    VStack(spacing: 0) {
      HStack(spacing: 8) {
        Text(String(localized: "Set up Safari permissions"))
          .font(.H2)
          .foregroundStyle(.text1)
        if showPage {
          Text("\(1)/\(3)")
            .font(.C2)
            .foregroundStyle(.caption1)
            .offset(y: 5)
        }
      }
      .frame(maxWidth: .infinity, alignment: .leading)
      .padding(.leading, 20)
      
      Text(String(localized: "To highlight and take notes in Safari"))
        .font(.C1)
        .foregroundStyle(.caption2)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.leading, 20)
        .padding(.top, 8)
      
      HStack {
        Text(guide.highlightedText)
          .font(.B1_SB)
          .foregroundStyle(.caption1)
        Text(guide.followingText)
          .font(.C1)
          .foregroundStyle(.caption2)
      }
      .frame(maxWidth: .infinity, alignment: .leading)
      .padding(.leading, 20)
      
      TabView(selection: $currentPage) {
        ForEach(guide.steps.indices, id: \.self) { index in
          VStack(spacing: 0) {
            Text(guide.steps[index].text)
              .font(.B1_SB)
              .foregroundStyle(.text1)
              .multilineTextAlignment(.center)
              .padding(.bottom, 20)
            
            guide.steps[index].image
              .resizable()
              .scaledToFit()
              .frame(height: 323)
              .padding(.horizontal, 20)
          }
          .tag(index)
        }
      }
      .tabViewStyle(.page(indexDisplayMode: .never))
      .frame(height: 367)
      .padding(.top, 55)
      
      PageControl(numberOfPages: guide.steps.count, currentPage: $currentPage)
        .padding(.top, 40)
    }
    .background(Color.background)
  }
}

//#Preview {
//  OnboardingSafariSetting()
//}
