import SwiftUI

import ComposableArchitecture

import DesignSystem
import Shared

public struct ReminderSettingView: View {
  let store: StoreOf<ReminderSettingFeature>

  @Environment(\.openURL) private var openURL
  @Environment(\.scenePhase) private var scenePhase

  private let weekdays = ["일", "월", "화", "수", "목", "금", "토"]

  public init(store: StoreOf<ReminderSettingFeature>) {
    self.store = store
  }

  public var body: some View {
    VStack(spacing: 0) {
      TopAppBarDefaultRightIconx(title: "남긴 문장 알림") {
        store.send(.backButtonTapped)
      }

      ScrollView {
        VStack(alignment: .leading, spacing: 24) {
          Text("내가 하이라이트한 문장을 일주일에 한 번 다시 보여 드려요.\n일주일 안에 탭탭을 열었다면 그 주는 쉬어요.")
            .font(.B2_M)
            .foregroundStyle(.caption1)

          if store.needsSystemSetting {
            systemSettingCard
          } else {
            toggleRow
          }

          if store.isOn {
            weekdayPicker
            timePicker
            if let nextDate = store.nextDate {
              Text("다음 알림은 \(ReminderDateText.dayAndTime(nextDate))에 가요.")
                .font(.B2_M)
                .foregroundStyle(.caption1)
            } else {
              Text("하이라이트한 문장이 생기면 알림을 보내 드려요.")
                .font(.B2_M)
                .foregroundStyle(.caption1)
            }
          }
        }
        .padding(.horizontal, 20)
        .padding(.top, 12)
        .padding(.bottom, 40)
        .opacity(store.hasLoaded ? 1 : 0)
      }
    }
    .background(Color.background.ignoresSafeArea())
    .toolbar(.hidden)
    .animation(.easeInOut(duration: 0.2), value: store.isOn)
    .onAppear { store.send(.onAppear) }
    .onChange(of: scenePhase) { _, phase in
      if phase == .active { store.send(.becameActive) }
    }
  }

  private var toggleRow: some View {
    Toggle(isOn: Binding(
      get: { store.isOn },
      set: { store.send(.toggled($0)) }
    )) {
      Text("알림 받기")
        .font(.B1_SB)
        .foregroundStyle(.text1)
    }
    .tint(.bl6)
    .frame(minHeight: 44)
  }

  private var systemSettingCard: some View {
    VStack(alignment: .leading, spacing: 16) {
      Text("iOS 설정에서 탭탭 알림이 꺼져 있어요.\n알림을 허용하면 이곳에서 시간을 고를 수 있어요.")
        .font(.B1_M)
        .foregroundStyle(.text1)

      MainButton2("iOS 설정 열기", hasGradient: false) {
        if let url = URL(string: UIApplication.openNotificationSettingsURLString) {
          openURL(url)
        }
      }
      .buttonStyle(.plain)
    }
    .padding(20)
    .frame(maxWidth: .infinity, alignment: .leading)
    .background(.bl2)
    .clipShape(RoundedRectangle(cornerRadius: 12))
  }

  private var weekdayPicker: some View {
    VStack(alignment: .leading, spacing: 12) {
      Text("요일")
        .font(.B2_M)
        .foregroundStyle(.caption1)

      HStack(spacing: 6) {
        ForEach(Array(weekdays.enumerated()), id: \.offset) { index, name in
          let isSelected = store.settings.weekday == index + 1
          Button {
            store.send(.weekdaySelected(index + 1))
          } label: {
            Text(name)
              .font(.B1_SB)
              .foregroundStyle(isSelected ? Color.white : Color.text1)
              .frame(maxWidth: .infinity)
              .frame(height: 44)
              .background(isSelected ? Color.bl6 : Color.n30)
              .clipShape(RoundedRectangle(cornerRadius: 12))
          }
          .buttonStyle(.plain)
          .accessibilityLabel("\(name)요일")
          .accessibilityAddTraits(isSelected ? .isSelected : [])
        }
      }
    }
  }

  private var timePicker: some View {
    HStack {
      Text("시간")
        .font(.B2_M)
        .foregroundStyle(.caption1)
      Spacer()
      DatePicker(
        "시간",
        selection: Binding(
          get: {
            Calendar.current.date(
              bySettingHour: store.settings.hour,
              minute: store.settings.minute,
              second: 0,
              of: Date()
            ) ?? Date()
          },
          set: { date in
            let time = Calendar.current.dateComponents([.hour, .minute], from: date)
            store.send(.timeChanged(hour: time.hour ?? 20, minute: time.minute ?? 0))
          }
        ),
        displayedComponents: .hourAndMinute
      )
      .labelsHidden()
      .tint(.bl6)
    }
    .frame(minHeight: 44)
  }
}
