import XCTest

@testable import DesignSystem

final class LinkBrandTests: XCTestCase {
  func test_X와_옛_트위터_주소는_X다() {
    for url in ["https://x.com/a/status/1", "https://www.x.com/a", "https://mobile.twitter.com/a", "https://X.com"] {
      XCTAssertEqual(LinkBrand(urlString: url), .x, url)
    }
  }

  func test_인스타그램_주소는_인스타그램이다() {
    for url in ["https://www.instagram.com/p/abc/", "https://instagram.com/a"] {
      XCTAssertEqual(LinkBrand(urlString: url), .instagram, url)
    }
  }

  func test_연습용_글은_탭탭이다() {
    XCTAssertEqual(LinkBrand(urlString: "https://dbsghdz1.github.io/taptap-docs/practice/"), .tapTap)
  }

  func test_이름만_비슷하거나_알_수_없는_주소는_로고가_없다() {
    for url in ["https://netflix.com", "https://x.com.example.com", "https://dbsghdz1.github.io/other/", "notImage", ""] {
      XCTAssertNil(LinkBrand(urlString: url), url)
    }
    XCTAssertNil(LinkBrand(urlString: nil))
  }
}
