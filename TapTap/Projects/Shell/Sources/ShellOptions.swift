import SwiftUI

import DesignSystem

public enum ShellGuide: String, CaseIterable, Identifiable {
  case safariExtension
  case highlight
  case share

  public var id: String { rawValue }

  var title: String {
    switch self {
    case .safariExtension: return String(localized: "Enable the Safari extension")
    case .highlight: return String(localized: "Practice highlighting")
    case .share: return String(localized: "Save via Safari sharing")
    }
  }

  var icon: String {
    switch self {
    case .safariExtension: return MacIcon.setting
    case .highlight: return MacIcon.squareEdit
    case .share: return MacIcon.link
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
