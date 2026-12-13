import SwiftUI

public struct SafariSettingGuide {
  public struct Step {
    public let text: String
    public let image: Image
  }

  public let highlightedText: String
  public let followingText: String
  public let steps: [Step]
  private let videoPrefix: String

  public init(showsFullPath: Bool) {
    let path = [
      Step(text: "설정 > Safari에서 확장 프로그램을 선택해주세요", image: DesignSystemAsset.onboardingSafari1.swiftUIImage),
      Step(text: "탭탭 > 확장 프로그램 ‘탭탭'을 선택해주세요", image: DesignSystemAsset.onboardingSafari2.swiftUIImage)
    ]
    let permissions = [
      Step(text: "확장 프로그램을 ‘허용' 해주세요", image: DesignSystemAsset.onboardingSafari3.swiftUIImage),
      Step(text: "모든 웹사이트를 ‘허용' 해주세요", image: DesignSystemAsset.onboardingSafari4.swiftUIImage)
    ]

    highlightedText = showsFullPath ? "설정 > Safari" : "설정하기"
    followingText = showsFullPath ? "에서 권한 설정을 함께 진행할게요" : "버튼을 누르면 탭탭 설정이 바로 열려요"
    videoPrefix = showsFullPath ? "safariSetting" : "safariPermission"
    steps = (showsFullPath ? path + permissions : permissions).enumerated().map { index, step in
      Step(text: "\(index + 1).  \(step.text)", image: step.image)
    }
  }

  public func videoURL(for colorScheme: ColorScheme) -> URL? {
    Bundle.main.url(forResource: videoPrefix + (colorScheme == .dark ? "Dark" : "Light"), withExtension: "MP4")
  }
}
