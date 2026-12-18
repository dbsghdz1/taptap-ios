//
//  EmptySearchView.swift
//  Feature
//
//  Created by 여성일 on 10/19/25.
//

import SwiftUI

import DesignSystem

// MARK: - Properties
struct EmptySearchView: View {
  enum EmptySearchType {
    case emptyRecentSearch
    case emptyResult(searchTerm: String)
  }
  
  let type: EmptySearchType
  
  var title: String {
    switch type {
    case .emptyRecentSearch:
      return String(localized: "No recent searches")
    case .emptyResult(let searchTerm):
      return String(format: String(localized: "No links found for “%@”. Try another search."), String(describing: searchTerm.truncatedString(count: 7)))
    }
  }
}

// MARK: - View
extension EmptySearchView {
  var body: some View {
    HStack(alignment: .center) {
      VStack(alignment: .center, spacing: .zero) {
        DesignSystemAsset.emptySearchImage.swiftUIImage
          .frame(width: 120, height: 120)
          .padding(.top, 60)
          .padding(.bottom, 20)
        
        Text(title)
          .font(.B1_M)
          .multilineTextAlignment(.center)
          .lineLimit(2)
          .foregroundStyle(.caption3)
          .padding(.bottom, 50)
      }
    }
    .frame(maxWidth: .infinity)
    .frame(maxHeight: .infinity)
    .padding(.top, 8)
  }
}

#Preview {
  EmptySearchView(type: .emptyRecentSearch)
}
