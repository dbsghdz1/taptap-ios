//
//  Date + Extension.swift
//  Domain
//
//  Created by 여성일 on 10/21/25.
//

import Foundation

extension Date {
  private static let koreanDateFormatter: DateFormatter = {
    let formatter = DateFormatter()
    formatter.setLocalizedDateFormatFromTemplate("yMMMd")
    formatter.locale = .current
    return formatter
  }()
  
  public func formattedKoreanDate() -> String {
    return Self.koreanDateFormatter.string(from: self)
  }
}
