import SwiftUI

import Core
import DesignSystem

struct ShareReminder: Equatable {
  let date: Date
  let option: ArticleReminderOption
}

struct ShareReminderPickerView: View {
  @Environment(\.dismiss) private var dismiss
  @Binding var selection: ShareReminder?
  @State private var isPickingDate = false
  @State private var isDenied = false

  var body: some View {
    VStack(alignment: .center, spacing: 0) {
      Separator()
        .padding(.bottom, 8)
      header
        .padding(.bottom, 8)
      ReminderPicker(
        current: selection?.date,
        isDenied: isDenied,
        showsSettingsButton: false,
        isPickingDate: $isPickingDate,
        onPick: pick,
        onClear: {
          selection = nil
          dismiss()
        }
      )
    }
    .padding(.top, 8)
    .navigationBarBackButtonHidden()
    .clipShape(RoundedRectangle(cornerRadius: 16))
    .onAppear {
      ShareReminderEvent.pickerViewed()
    }
    .task {
      isDenied = await ArticleReminder.isDenied()
    }
  }

  private var header: some View {
    ZStack {
      HStack {
        Button {
          dismiss()
        } label: {
          Image(icon: Icon.chevronLeft)
            .renderingMode(.template)
            .frame(width: 24, height: 24)
            .tint(.icon)
        }
        .padding(10)
        Spacer()
      }
      Text(String(localized: "When should we remind you?"))
        .font(.H4_SB)
        .foregroundStyle(.text1)
    }
    .padding(.vertical, 8)
    .padding(.leading, 4)
    .padding(.trailing, 20)
  }

  private func pick(_ date: Date, _ option: ArticleReminderOption) {
    Task {
      let authorization = await ArticleReminder.authorize()
      if authorization.didPrompt {
        ShareReminderEvent.permissionAnswered(isGranted: authorization.isGranted)
      }

      guard authorization.isGranted else {
        isDenied = true
        return
      }
      selection = ShareReminder(date: date, option: option)
      dismiss()
    }
  }
}
