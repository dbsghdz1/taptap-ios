import SwiftUI

import DesignSystem

struct UnsupportedShareView: View {
  let closeAction: () -> Void

  var body: some View {
    VStack(spacing: 0) {
      Separator()
      Text(String(localized: "Only text with a link can be saved"))
        .font(.B1_SB)
        .foregroundStyle(.text1)
        .multilineTextAlignment(.center)
        .fixedSize(horizontal: false, vertical: true)
        .padding(.horizontal, 20)
        .padding(.vertical, 40)
      MainButton(String(localized: "Close"), action: closeAction)
        .buttonStyle(.plain)
        .padding(.bottom, 16)
    }
    .padding(.top, 8)
    .frame(maxWidth: .infinity)
    .background(Color(uiColor: .systemBackground))
    .clipShape(RoundedRectangle(cornerRadius: 16))
  }
}

#Preview {
  UnsupportedShareView(closeAction: {})
}
