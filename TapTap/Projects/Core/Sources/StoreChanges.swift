import Combine
import CoreData
import Observation

@MainActor
@Observable
public final class StoreChanges {
  public static let shared = StoreChanges()

  public private(set) var revision = 0

  @ObservationIgnored private var subscription: AnyCancellable?

  private init() {
    subscription = NotificationCenter.default
      .publisher(for: .NSPersistentStoreRemoteChange)
      .throttle(for: .milliseconds(500), scheduler: DispatchQueue.main, latest: true)
      .sink { [weak self] _ in
        MainActor.assumeIsolated { self?.revision += 1 }
      }
  }
}
