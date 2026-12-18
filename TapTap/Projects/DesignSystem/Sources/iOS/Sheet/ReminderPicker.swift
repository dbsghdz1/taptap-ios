#if os(iOS)
import SwiftUI

public struct ReminderPicker: View {
  let hasSelection: Bool
  let tomorrowEveningText: String
  let earliestDate: () -> Date
  let isDenied: Bool
  let showsSettingsButton: Bool
  @Binding var isPickingDate: Bool
  let onPickTomorrowEvening: () -> Void
  let onPickCustom: (Date) -> Void
  let onClear: () -> Void
  let onOpenSettings: () -> Void
  @State private var customDate: Date

  public init(
    hasSelection: Bool,
    initialDate: Date,
    tomorrowEveningText: String,
    earliestDate: @escaping () -> Date,
    isDenied: Bool,
    showsSettingsButton: Bool,
    isPickingDate: Binding<Bool>,
    onPickTomorrowEvening: @escaping () -> Void,
    onPickCustom: @escaping (Date) -> Void,
    onClear: @escaping () -> Void,
    onOpenSettings: @escaping () -> Void = {}
  ) {
    self.hasSelection = hasSelection
    self.tomorrowEveningText = tomorrowEveningText
    self.earliestDate = earliestDate
    self.isDenied = isDenied
    self.showsSettingsButton = showsSettingsButton
    self._isPickingDate = isPickingDate
    self.onPickTomorrowEvening = onPickTomorrowEvening
    self.onPickCustom = onPickCustom
    self.onClear = onClear
    self.onOpenSettings = onOpenSettings
    self._customDate = State(initialValue: max(initialDate, earliestDate()))
  }
}

extension ReminderPicker {
  public var body: some View {
    VStack(spacing: 0) {
      VStack(spacing: 8) {
        if isDenied {
          deniedNotice
        }
        option(title: String(localized: "Tomorrow at 8 PM"), detail: tomorrowEveningText, action: onPickTomorrowEvening)
        option(title: String(localized: "Choose date and time"), detail: nil) {
          isPickingDate.toggle()
        }
        if isPickingDate {
          dateRow
        }
      }
      .padding(.horizontal, 20)

      Spacer(minLength: 8)

      if isPickingDate {
        MainButton(String(localized: "Set reminder"), isDisabled: isDenied, action: confirmCustomDate)
          .padding(.bottom, hasSelection ? 0 : 16)
      }
      if hasSelection {
        Button(action: onClear) {
          Text(String(localized: "Turn off reminder"))
            .font(.B1_SB)
            .foregroundStyle(.danger)
            .frame(maxWidth: .infinity)
            .frame(height: 48)
        }
        .padding(.bottom, 8)
      }
    }
  }

  private var dateRow: some View {
    HStack(spacing: 8) {
      Text(String(localized: "Remind me"))
        .font(.B2_SB)
        .foregroundStyle(.caption1)
        .fixedSize()
      ReminderDateField(date: $customDate, minimumDate: earliestDate())
    }
    .padding(.horizontal, 4)
    .padding(.top, 4)
  }

  private var deniedNotice: some View {
    VStack(alignment: .leading, spacing: 10) {
      HStack(alignment: .top, spacing: 8) {
        Image(systemName: "bell.slash.fill")
          .font(.system(size: 15, weight: .semibold))
          .foregroundStyle(.danger)
        Text(String(localized: "Turn on notifications for TapTap in Settings to get reminders."))
          .font(.B2_M)
          .foregroundStyle(.text1)
          .fixedSize(horizontal: false, vertical: true)
      }
      if showsSettingsButton {
        Button(action: onOpenSettings) {
          Text(String(localized: "Open Settings"))
            .font(.B2_SB)
            .foregroundStyle(.bl6)
        }
        .padding(.leading, 26)
      }
    }
    .padding(14)
    .frame(maxWidth: .infinity, alignment: .leading)
    .background(.bl1)
    .clipShape(RoundedRectangle(cornerRadius: 12))
  }

  private func option(title: String, detail: String?, action: @escaping () -> Void) -> some View {
    Button(action: action) {
      HStack(spacing: 8) {
        Text(title)
          .font(.B1_SB)
          .foregroundStyle(.text1)
        Spacer()
        if let detail {
          Text(detail)
            .font(.B2_SB)
            .foregroundStyle(.caption1)
        } else {
          Image(systemName: isPickingDate ? "chevron.up" : "chevron.down")
            .font(.system(size: 13, weight: .semibold))
            .foregroundStyle(.caption2)
        }
      }
      .padding(.horizontal, 16)
      .frame(height: 56)
      .background(.n0)
      .clipShape(RoundedRectangle(cornerRadius: 12))
      .overlay {
        RoundedRectangle(cornerRadius: 12)
          .stroke(.divider1, lineWidth: 1)
      }
    }
    .disabled(isDenied)
    .opacity(isDenied ? 0.45 : 1)
  }

  private func confirmCustomDate() {
    let earliest = earliestDate()
    guard customDate >= earliest else {
      customDate = earliest
      return
    }
    onPickCustom(customDate)
  }
}

private struct ReminderDateField: UIViewRepresentable {
  @Binding var date: Date
  let minimumDate: Date

  func makeCoordinator() -> Coordinator {
    Coordinator(date: $date)
  }

  func makeUIView(context: Context) -> UIDatePicker {
    let picker = UIDatePicker()
    picker.preferredDatePickerStyle = .compact
    picker.datePickerMode = .dateAndTime
    picker.locale = .current
    picker.contentHorizontalAlignment = .trailing
    picker.addTarget(context.coordinator, action: #selector(Coordinator.dateChanged(_:)), for: .valueChanged)
    return picker
  }

  func updateUIView(_ picker: UIDatePicker, context: Context) {
    context.coordinator.date = $date
    picker.minimumDate = minimumDate
    if picker.date != date {
      picker.date = date
    }
  }

  func sizeThatFits(_ proposal: ProposedViewSize, uiView: UIDatePicker, context: Context) -> CGSize? {
    let fitting = uiView.systemLayoutSizeFitting(UIView.layoutFittingCompressedSize)
    return CGSize(width: proposal.width ?? fitting.width, height: fitting.height)
  }

  final class Coordinator: NSObject {
    var date: Binding<Date>

    init(date: Binding<Date>) {
      self.date = date
    }

    @objc func dateChanged(_ picker: UIDatePicker) {
      date.wrappedValue = picker.date
    }
  }
}
#endif
