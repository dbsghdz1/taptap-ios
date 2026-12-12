//
//  Example.swift
//  SearchFeature
//
//  Created by 여성일 on 1/4/26.
//

import SwiftUI

import Core
import MacSearchFeature

@main
struct SearchFeatureExampleApp: App {
  @StateObject private var viewModel = SearchViewModel(
    searchService: DefaultSearchService(),
    recentService: DefaultRecentSearchService()
  )

  var body: some Scene {
    WindowGroup {
      SearchView(viewModel: viewModel, onArticleTap: { _ in })
    }
  }
}

