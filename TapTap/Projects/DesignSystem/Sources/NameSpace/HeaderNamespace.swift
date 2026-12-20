//
//  HeaderNamespace.swift
//  DesignSystem
//
//  Created by 홍 on 10/28/25.
//

public enum HeaderNamespace {}

extension HeaderNamespace {
  public enum ButtonTitle: String {
    ///더보기
    case showMore = "More"
  }
}

extension HeaderNamespace {
  public enum HeaderTitle: String {
    ///카테고리별 보기
    case showCategory = "Browse by category"
    ///최근 추가한 링크
    case recentAddLink = "Recently added"
    ///추가할 링크
    case addLink = "Link to add"
    ///카테고리 선택
    case selectCategory = "Select category"
    ///카테고리명
    case categoryName = "Category name"
    ///카테고리 아이콘
    case categoryIcon = "Category icon"
  }
}
