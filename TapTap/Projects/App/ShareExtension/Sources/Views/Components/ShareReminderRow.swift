import SwiftUI

import DesignSystem

struct ShareReminderRow: View {
  let timeText: String?

  var body: some View {
    HStack(spacing: 8) {
      Image(systemName: timeText == nil ? "bell" : "bell.fill")
        .font(.system(size: 16, weight: .semibold))
        .foregroundStyle(timeText == nil ? Color.caption1 : Color.bl6)
      Text(String(localized: "Reminder"))
        .font(.B1_SB)
        .foregroundStyle(.text1)
      Spacer()
      Text(timeText ?? String(localized: "None"))
        .font(.B1_M)
        .foregroundStyle(timeText == nil ? Color.caption1 : Color.bl6)
      Image(systemName: "chevron.right")
        .font(.system(size: 13, weight: .semibold))
        .foregroundStyle(.caption2)
    }
    .padding(.horizontal, 16)
    .frame(height: 52)
    .background(.n0)
    .clipShape(RoundedRectangle(cornerRadius: 12))
    .overlay {
      RoundedRectangle(cornerRadius: 12)
        .stroke(.divider1, lineWidth: 1)
    }
  }
}
