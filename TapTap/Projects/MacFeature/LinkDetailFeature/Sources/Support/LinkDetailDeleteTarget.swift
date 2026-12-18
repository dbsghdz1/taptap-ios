import Foundation
//
//  LinkDetailDeleteTarget.swift
//  MacLinkDetailFeature
//
//  Created by 이승진 on 5/27/26.
//

/// 삭제 확인 다이얼로그가 처리할 대상과 문구를 정의합니다.
enum LinkDetailDeleteTarget: Equatable {
  case article
  case highlight(String)
  case comment(highlightID: String, commentID: Double)

  var alertTitle: String {
    switch self {
    case .article:
      return String(localized: "Delete this link?")
    case .highlight:
      return String(localized: "Delete this highlight?")
    case .comment:
      return String(localized: "Delete this note?")
    }
  }

  var alertMessage: String {
    switch self {
    case .article:
      return String(localized: "Deleted links can’t be recovered.")
    case .highlight:
      return String(localized: "This also deletes its notes. You can’t undo this.")
    case .comment:
      return String(localized: "Deleted notes can’t be recovered.")
    }
  }
}
