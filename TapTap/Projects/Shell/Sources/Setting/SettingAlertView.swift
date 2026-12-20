//
//  SettingAlertView.swift
//  TapTapMac
//
//  Created by 여성일 on 7/15/26.
//

import SwiftUI

import Core
import DesignSystem

enum SettingDestination: Hashable {
  case privacy
  case terms
  case opensource
}

struct SettingAlertView: View {
  var guides: [ShellGuide] = []
  var onGuideTap: (ShellGuide) -> Void = { _ in }
  let onClose: () -> Void
  @State private var path = NavigationPath()

  var body: some View {
    NavigationStack(path: $path) {
      VStack {
        HStack {
          Text(String(localized: "Settings"))
            .font(.B1_SB)
            .foregroundStyle(.text1)
          Spacer()
          Button(action: onClose) {
            Image(icon: MacIcon.close)
              .resizable()
              .scaledToFit()
              .frame(width: 20, height: 20)
              .padding(10)
              .macHoverBackground(cornerRadius: 8, normal: .clear, hovered: .n30)
          }
          .padding(.trailing, -8)
          .buttonStyle(.plain)
        }
        .frame(height: 40)

        ScrollView {
          VStack(spacing: guides.isEmpty ? 20 : 8) {
            ForEach(guides) { guide in
              SettingRowButton(icon: guide.icon, title: guide.title) {
                onGuideTap(guide)
              }
            }

            if !guides.isEmpty {
              Rectangle()
                .fill(.divider1)
                .frame(height: 1)
            }

            infoRows
          }
          .padding(.top, 10)
        }
        .scrollBounceBehavior(.basedOnSize)
        .scrollIndicators(.never)
      }
      .padding(.top, 10)
      .padding(.horizontal, 20)
      .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
      .background(Color.n0)
      .navigationDestination(for: SettingDestination.self) { destination in
        page(for: destination)
          #if os(iOS)
          .toolbar(.hidden, for: .navigationBar)
          #endif
      }
    }
    .toolbar(.hidden)
    .frame(maxWidth: 560, maxHeight: 600)
    // 다크 모드에서 딤 배경과 명도가 같아지지 않도록 한 단계 위 면(n0)을 쓴다.
    .background(Color.n0)
    .clipShape(RoundedRectangle(cornerRadius: 16))
    .onAppear { ShellEvents.send(.screenViewed(.setting)) }
  }

  @ViewBuilder
  private func page(for destination: SettingDestination) -> some View {
    switch destination {
    case .privacy:
      SettingPrivacyView(onClose: onClose)
    case .terms:
      SettingTermsView(onClose: onClose)
    case .opensource:
      SettingOpensourceView(onClose: onClose)
    }
  }

  private var appVersion: String {
    Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""
  }

  @ViewBuilder
  private var infoRows: some View {
    SettingRowButton(type: .text(appVersion), icon: MacIcon.info, title: String(localized: "App version"))

    SettingRowButton(icon: MacIcon.shield, title: String(localized: "Privacy policy")) {
      path.append(SettingDestination.privacy)
    }

    SettingRowButton(icon: MacIcon.file, title: String(localized: "Terms of use")) {
      path.append(SettingDestination.terms)
    }

    SettingRowButton(icon: MacIcon.opensource, title: String(localized: "Open source licenses")) {
      path.append(SettingDestination.opensource)
    }
  }
}
