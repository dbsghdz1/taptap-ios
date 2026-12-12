import Foundation

public enum ReminderDateText {
  public static func time(hour: Int, minute: Int) -> String {
    let period: String
    switch hour {
    case 0..<6: period = "새벽"
    case 6..<12: period = "아침"
    case 12..<18: period = "오후"
    default: period = "저녁"
    }
    let displayHour = hour % 12 == 0 ? 12 : hour % 12
    return minute == 0 ? "\(period) \(displayHour)시" : "\(period) \(displayHour)시 \(minute)분"
  }

  public static func dayAndTime(_ date: Date, calendar: Calendar = .current) -> String {
    let parts = calendar.dateComponents([.month, .day, .hour, .minute], from: date)
    return "\(parts.month ?? 1)월 \(parts.day ?? 1)일 \(time(hour: parts.hour ?? 0, minute: parts.minute ?? 0))"
  }
}
