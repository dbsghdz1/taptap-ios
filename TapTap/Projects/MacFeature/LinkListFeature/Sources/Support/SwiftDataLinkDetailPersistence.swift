//
//  SwiftDataLinkDetailPersistence.swift
//  MacLinkListFeature
//
//  Created by 이승진 on 6/3/26.
//

import Foundation
import SwiftData

import Core
import MacLinkDetailFeature

/// 링크 상세 화면의 저장/삭제 요청을 LinkListFeature의 SwiftData context에 연결합니다.
struct SwiftDataLinkDetailPersistence: LinkDetailPersistence {
  private let modelContext: ModelContext

  init(modelContext: ModelContext) {
    self.modelContext = modelContext
  }

  func save() throws {
    try modelContext.save()
  }

  func refresh(articleID: String) -> Bool {
    let descriptor = FetchDescriptor<ArticleItem>(predicate: #Predicate { $0.id == articleID })

    do {
      guard
        let current = try modelContext.fetch(descriptor).first,
        let stored = try ModelContext(modelContext.container).fetch(descriptor).first
      else { return false }

      if current.userMemo != stored.userMemo {
        current.userMemo = stored.userMemo
      }

      let storedComments = Dictionary(
        (stored.highlights ?? []).map { ($0.id, $0.comments) },
        uniquingKeysWith: { _, latest in latest }
      )
      for highlight in current.highlights ?? [] {
        guard let comments = storedComments[highlight.id], comments != highlight.comments else { continue }
        highlight.comments = comments
      }
      return true
    } catch {
      print("refresh link detail failed: \(error)")
      return true
    }
  }

  func delete(_ highlight: HighlightItem) {
    modelContext.delete(highlight)
  }

  func delete(_ article: ArticleItem) {
    modelContext.delete(article)
  }
}
