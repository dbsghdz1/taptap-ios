//
//  FirstParnassusView.swift
//  Feature
//
//  Created by 여성일 on 1/13/26.
//

import SwiftUI

import DesignSystem

struct FirstParnassusView {
  
}

extension FirstParnassusView: View {
  var body: some View {
    ZStack(alignment: .top) {
      VStack(alignment: .leading, spacing: 0) {
        Rectangle()
          .frame(height: 24)
          .padding(.bottom, 8)
          .foregroundStyle(.n40)
        
        Rectangle()
          .frame(height: 24)
          .padding(.trailing, 111)
          .padding(.bottom, 48)
          .foregroundStyle(.n40)
        
        Group {
          Text(String(localized: "Pause to highlight a sentence that catches your eye."))
          Text(String(localized: "That’s how information becomes knowledge."))
        }
        .font(.B1_M_HL)
        .foregroundStyle(.text1)
      }
      .padding(.top, 30)
      .padding(.horizontal, 20)
    }
  }
}
