//
//  Clipboard.swift
//  Feature
//
//  Created by 홍 on 11/11/25.
//

import SwiftUI

import ComposableArchitecture

extension DependencyValues {
  public var clipboard: ClipboardClient {
    get { self[ClipboardClient.self] }
    set { self[ClipboardClient.self] = newValue }
  }
}

public struct ClipboardClient: Sendable {
  public var newLink: @Sendable () async -> String?
}

extension ClipboardClient: DependencyKey {
  public static let liveValue: Self = {
    let checkedChangeCount = LockIsolated<Int?>(nil)

    return Self(
      newLink: { @MainActor in
        let pasteboard = UIPasteboard.general
        let changeCount = pasteboard.changeCount
        guard checkedChangeCount.value != changeCount else { return nil }

        guard let patterns = try? await pasteboard.detectedPatterns(for: [\.probableWebURL]) else { return nil }
        checkedChangeCount.setValue(changeCount)
        guard patterns.contains(\.probableWebURL) else { return nil }
        return pasteboard.string
      }
    )
  }()

  public static let testValue = Self(
    newLink: unimplemented("ClipboardClient.newLink", placeholder: nil)
  )
}
