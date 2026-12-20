#if os(iOS)
import SwiftUI

import DesignSystem

public extension ReminderPicker {
  init(
    current: Date?,
    isDenied: Bool,
    showsSettingsButton: Bool,
    isPickingDate: Binding<Bool>,
    onPick: @escaping (Date, ArticleReminderOption) -> Void,
    onClear: @escaping () -> Void,
    onOpenSettings: @escaping () -> Void = {}
  ) {
    let now = Date()
    let tomorrowEvening = ArticleReminderTime.tomorrowEvening(from: now)

    self.init(
      hasSelection: current != nil,
      initialDate: current ?? tomorrowEvening,
      tomorrowEveningText: ArticleReminderTime.text(for: tomorrowEvening, now: now),
      earliestDate: { ArticleReminderTime.earliestSelectable(after: Date()) },
      isDenied: isDenied,
      showsSettingsButton: showsSettingsButton,
      isPickingDate: isPickingDate,
      onPickTomorrowEvening: { onPick(tomorrowEvening, .tomorrowEvening) },
      onPickCustom: { onPick(ArticleReminderTime.fireDate(for: $0), .custom) },
      onClear: onClear,
      onOpenSettings: onOpenSettings
    )
  }
}
#endif
