#if os(iOS)
import Foundation

struct OutboxEvent: Codable, Equatable, Sendable {
  let insertID: String
  let name: String
  let properties: [String: String]
  let occurredAt: Date
}

struct StoredOutboxEvent: Equatable, Sendable {
  let url: URL
  let event: OutboxEvent
}

struct ExtensionEventOutbox: Sendable {
  static let directoryName = "AnalyticsOutbox"

  private let directory: URL
  private let maxCount: Int

  init(directory: URL, maxCount: Int = 500) {
    self.directory = directory
    self.maxCount = maxCount
  }

  static func appGroup(_ appGroupID: String) -> ExtensionEventOutbox? {
    guard let container = FileManager.default.containerURL(
      forSecurityApplicationGroupIdentifier: appGroupID
    ) else { return nil }
    return ExtensionEventOutbox(directory: container.appendingPathComponent(directoryName, isDirectory: true))
  }

  @discardableResult
  func enqueue(_ event: OutboxEvent) -> Bool {
    let fileManager = FileManager.default
    do {
      try fileManager.createDirectory(at: directory, withIntermediateDirectories: true)
      let data = try Self.encoder.encode(event)
      try data.write(to: fileURL(for: event), options: .atomic)
    } catch {
      return false
    }
    trim()
    return true
  }

  func pending(limit: Int) -> [StoredOutboxEvent] {
    var result: [StoredOutboxEvent] = []
    for url in sortedFiles() {
      guard result.count < limit else { break }
      guard let data = try? Data(contentsOf: url) else { continue }
      guard let event = try? Self.decoder.decode(OutboxEvent.self, from: data) else {
        try? FileManager.default.removeItem(at: url)
        continue
      }
      result.append(StoredOutboxEvent(url: url, event: event))
    }
    return result
  }

  func remove(_ events: [StoredOutboxEvent]) {
    for stored in events {
      try? FileManager.default.removeItem(at: stored.url)
    }
  }

  var count: Int {
    sortedFiles().count
  }

  private func trim() {
    let files = sortedFiles()
    guard files.count > maxCount else { return }
    for url in files.prefix(files.count - maxCount) {
      try? FileManager.default.removeItem(at: url)
    }
  }

  private func sortedFiles() -> [URL] {
    let urls = (try? FileManager.default.contentsOfDirectory(
      at: directory,
      includingPropertiesForKeys: nil,
      options: [.skipsHiddenFiles]
    )) ?? []
    return urls
      .filter { $0.pathExtension == Self.fileExtension }
      .sorted { $0.lastPathComponent < $1.lastPathComponent }
  }

  private func fileURL(for event: OutboxEvent) -> URL {
    let milliseconds = max(0, Int64((event.occurredAt.timeIntervalSince1970 * 1000).rounded()))
    let prefix = String(format: "%015lld", milliseconds)
    return directory.appendingPathComponent("\(prefix)-\(event.insertID).\(Self.fileExtension)")
  }

  private static let fileExtension = "json"

  private static let encoder: JSONEncoder = {
    let encoder = JSONEncoder()
    encoder.dateEncodingStrategy = .millisecondsSince1970
    return encoder
  }()

  private static let decoder: JSONDecoder = {
    let decoder = JSONDecoder()
    decoder.dateDecodingStrategy = .millisecondsSince1970
    return decoder
  }()
}
#endif
