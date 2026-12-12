import SwiftUI

import DesignSystem

public enum ShellGuide: String, CaseIterable, Identifiable {
  case safariExtension
  case highlight
  case share
  case reminder

  public var id: String { rawValue }

  var title: String {
    switch self {
    case .safariExtension: return "Safari 확장 켜기"
    case .highlight: return "하이라이트 연습하기"
    case .share: return "Safari에서 공유로 저장하기"
    case .reminder: return "남긴 문장 알림"
    }
  }

  var icon: String {
    switch self {
    case .safariExtension: return MacIcon.setting
    case .highlight: return MacIcon.squareEdit
    case .share: return MacIcon.link
    case .reminder: return Icon.history
    }
  }
}

public struct ShellOptions {
  public var listHeader: AnyView?
  public var guides: [ShellGuide]
  public var onGuideTap: (ShellGuide) -> Void

  public init(
    listHeader: AnyView? = nil,
    guides: [ShellGuide] = [],
    onGuideTap: @escaping (ShellGuide) -> Void = { _ in }
  ) {
    self.listHeader = listHeader
    self.guides = guides
    self.onGuideTap = onGuideTap
  }
}
