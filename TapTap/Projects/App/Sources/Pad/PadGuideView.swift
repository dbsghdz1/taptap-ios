import SwiftUI

import ComposableArchitecture

import SettingFeature
import Shell

struct PadGuideView: View {
  let guide: ShellGuide
  let onClose: () -> Void

  var body: some View {
    switch guide {
    case .safariExtension:
      PadExtensionGuideView(onClose: onClose)
    case .share:
      PadShareGuideView(onClose: onClose)
    case .reminder:
      PadReminderSettingView(onClose: onClose)
    case .highlight:
      EmptyView()
    }
  }
}

private struct PadExtensionGuideView: View {
  @State private var store: StoreOf<ExtensionSettingFeature>

  init(onClose: @escaping () -> Void) {
    _store = State(
      initialValue: Store(initialState: ExtensionSettingFeature.State()) {
        CombineReducers {
          ExtensionSettingFeature()
          Reduce { _, action in
            guard action == .backButtonTapped else { return .none }
            return .run { @MainActor _ in onClose() }
          }
        }
      }
    )
  }

  var body: some View {
    ExtensionSettingView(store: store)
  }
}

private struct PadReminderSettingView: View {
  @State private var store: StoreOf<ReminderSettingFeature>

  init(onClose: @escaping () -> Void) {
    _store = State(
      initialValue: Store(initialState: ReminderSettingFeature.State()) {
        CombineReducers {
          ReminderSettingFeature()
          Reduce { _, action in
            guard action == .delegate(.route(.back)) else { return .none }
            return .run { @MainActor _ in onClose() }
          }
        }
      }
    )
  }

  var body: some View {
    ReminderSettingView(store: store)
  }
}

private struct PadShareGuideView: View {
  @State private var store: StoreOf<ShareSettingFeature>

  init(onClose: @escaping () -> Void) {
    _store = State(
      initialValue: Store(initialState: ShareSettingFeature.State()) {
        CombineReducers {
          ShareSettingFeature()
          Reduce { _, action in
            guard action == .backButtonTapped else { return .none }
            return .run { @MainActor _ in onClose() }
          }
        }
      }
    )
  }

  var body: some View {
    ShareSettingView(store: store)
  }
}
