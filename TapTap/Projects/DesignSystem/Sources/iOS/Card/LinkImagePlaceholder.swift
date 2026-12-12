#if os(iOS)
import SwiftUI

public struct LinkImagePlaceholder: View {
  private let brand: LinkBrand?
  private let width: CGFloat
  private let height: CGFloat
  private let cornerRadius: CGFloat

  public init(linkURL: String?, width: CGFloat, height: CGFloat, cornerRadius: CGFloat = 6) {
    self.brand = LinkBrand(urlString: linkURL)
    self.width = width
    self.height = height
    self.cornerRadius = cornerRadius
  }

  public var body: some View {
    content
      .frame(width: width, height: height)
      .clipShape(RoundedRectangle(cornerRadius: cornerRadius))
      .accessibilityHidden(true)
  }

  @ViewBuilder
  private var content: some View {
    switch brand {
    case .tapTap:
      logo(DesignSystemAsset.brandTapTap, widthRatio: 0.56)
        .background(Color.bl6)
    case .x:
      logo(DesignSystemAsset.brandX, widthRatio: 0.36)
        .background(Color.black)
    case .instagram:
      logo(DesignSystemAsset.brandInstagram, widthRatio: 0.42)
        .background(instagramGradient)
    case nil:
      DesignSystemAsset.notImage.swiftUIImage
        .resizable()
        .aspectRatio(contentMode: .fill)
    }
  }

  private func logo(_ asset: DesignSystemImages, widthRatio: CGFloat) -> some View {
    asset.swiftUIImage
      .resizable()
      .aspectRatio(contentMode: .fit)
      .frame(width: width * widthRatio)
      .foregroundStyle(.white)
      .frame(maxWidth: .infinity, maxHeight: .infinity)
  }

  private var instagramGradient: LinearGradient {
    LinearGradient(
      colors: [
        Color(red: 0.996, green: 0.855, blue: 0.459),
        Color(red: 0.980, green: 0.494, blue: 0.118),
        Color(red: 0.839, green: 0.161, blue: 0.463),
        Color(red: 0.588, green: 0.184, blue: 0.749),
        Color(red: 0.310, green: 0.357, blue: 0.835)
      ],
      startPoint: .bottomLeading,
      endPoint: .topTrailing
    )
  }
}
#endif
