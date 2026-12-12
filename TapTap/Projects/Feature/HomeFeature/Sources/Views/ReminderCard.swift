import SwiftUI

import ComposableArchitecture

import DesignSystem

struct ReminderCard: View {
  let store: StoreOf<ArticleListFeature>

  var body: some View {
    VStack(alignment: .leading, spacing: 0) {
      switch store.reminderCard {
      case .question(let sentence):
        question(sentence)
      case .scheduled(let dateText):
        scheduled(dateText)
      case nil:
        EmptyView()
      }
    }
    .padding(20)
    .frame(maxWidth: .infinity, alignment: .leading)
    .background(.bl2)
    .clipShape(RoundedRectangle(cornerRadius: 12))
    .onAppear { store.send(.reminderCardAppeared) }
  }

  @ViewBuilder
  private func question(_ sentence: String) -> some View {
    Text("이 문장, 며칠 뒤에\n다시 보여 드릴까요?")
      .font(.H3)
      .foregroundStyle(.text1)

    Text("「\(sentence)」")
      .font(.B1_M)
      .foregroundStyle(.text1)
      .lineLimit(3)
      .padding(16)
      .frame(maxWidth: .infinity, alignment: .leading)
      .background(Color.n0)
      .clipShape(RoundedRectangle(cornerRadius: 8))
      .padding(.top, 16)

    Text("남긴 문장을 일주일에 한 번 알림으로 보내 드려요.\n설정에서 언제든 끌 수 있어요.")
      .font(.B2_M)
      .foregroundStyle(.caption1)
      .padding(.top, 12)

    HStack(spacing: 8) {
      MainButton2("괜찮아요", style: .soft, hasGradient: false) {
        store.send(.reminderCardAnswered(false))
      }
      .buttonStyle(.plain)

      MainButton2("좋아요", hasGradient: false) {
        store.send(.reminderCardAnswered(true))
      }
      .buttonStyle(.plain)
    }
    .padding(.top, 20)
  }

  private func scheduled(_ dateText: String) -> some View {
    HStack(alignment: .top, spacing: 8) {
      VStack(alignment: .leading, spacing: 4) {
        Text("\(dateText)에 만나요")
          .font(.H3)
          .foregroundStyle(.text1)
        Text("요일과 시간은 설정의 「남긴 문장 알림」에서 바꿀 수 있어요.")
          .font(.B2_M)
          .foregroundStyle(.caption1)
      }
      .frame(maxWidth: .infinity, alignment: .leading)

      Button {
        store.send(.reminderCardClosed)
      } label: {
        Image(icon: Icon.x)
          .resizable()
          .renderingMode(.template)
          .foregroundStyle(.iconGray)
          .frame(width: 24, height: 24)
          .frame(width: 44, height: 44)
          .contentShape(Rectangle())
      }
      .buttonStyle(.plain)
      .accessibilityLabel("닫기")
      .padding(.top, -10)
      .padding(.trailing, -10)
    }
  }
}
