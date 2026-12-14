//
//  AnalyticsServiceTests.swift
//  AnalyticsKitTests
//
//  Created by 홍 on 9/5/26.
//

import XCTest

@testable import AnalyticsKit

final class AnalyticsServiceTests: XCTestCase {
  func test_이벤트는_붙어있는_모든_프로바이더로_간다() {
    let first = RecordingProvider(identifier: "first")
    let second = RecordingProvider(identifier: "second")
    let service = AnalyticsService(providers: [first, second])

    service.track(ConversionEvent.onboardingCompleted.event)

    XCTAssertEqual(first.trackedNames, ["onboarding_complete"])
    XCTAssertEqual(second.trackedNames, ["onboarding_complete"])
  }

  func test_빼라고_한_프로바이더에는_이벤트가_가지_않는다() {
    let amplitude = RecordingProvider(identifier: AmplitudeAnalyticsProvider.providerIdentifier)
    let mixpanel = RecordingProvider(identifier: "Mixpanel")
    let service = AnalyticsService(providers: [amplitude, mixpanel])

    service.track(
      ConversionEvent.onboardingCompleted.event,
      excluding: [AmplitudeAnalyticsProvider.providerIdentifier]
    )

    XCTAssertEqual(amplitude.trackedNames, [])
    XCTAssertEqual(mixpanel.trackedNames, ["onboarding_complete"])
  }

  func test_뺄_프로바이더가_없으면_모두에게_간다() {
    let amplitude = RecordingProvider(identifier: AmplitudeAnalyticsProvider.providerIdentifier)
    let mixpanel = RecordingProvider(identifier: "Mixpanel")
    let service = AnalyticsService(providers: [amplitude, mixpanel])

    service.track(ConversionEvent.onboardingCompleted.event, excluding: [])

    XCTAssertEqual(amplitude.trackedNames, ["onboarding_complete"])
    XCTAssertEqual(mixpanel.trackedNames, ["onboarding_complete"])
  }

  func test_프로바이더의_기기_식별자를_이름으로_꺼낸다() {
    let amplitude = RecordingProvider(identifier: "Amplitude", deviceIdentifier: "DEVICE-1")
    let mixpanel = RecordingProvider(identifier: "Mixpanel")
    let service = AnalyticsService(providers: [mixpanel, amplitude])

    XCTAssertEqual(service.deviceIdentifier(ofProvider: "Amplitude"), "DEVICE-1")
    XCTAssertNil(service.deviceIdentifier(ofProvider: "Mixpanel"))
    XCTAssertNil(service.deviceIdentifier(ofProvider: "GA4"))
  }

  func test_Amplitude는_키가_없으면_기기_식별자도_없다() {
    XCTAssertNil(AmplitudeAnalyticsProvider(apiKey: nil).deviceIdentifier)
  }

  func test_바로_보낸_확장_이벤트는_Amplitude만_건너뛴다() {
    let ga4 = RecordingProvider(identifier: "GA4")
    let amplitude = RecordingProvider(identifier: "Amplitude")
    let mixpanel = RecordingProvider(identifier: "Mixpanel")
    let client = AnalyticsClient.live(service: AnalyticsService(providers: [ga4, amplitude, mixpanel]))

    client.track(extensionEvent(isSentDirectly: true))

    XCTAssertEqual(ga4.trackedNames, ["highlight_created"])
    XCTAssertEqual(amplitude.trackedNames, [])
    XCTAssertEqual(mixpanel.trackedNames, ["highlight_created"])
  }

  func test_바로_보내지_않은_확장_이벤트는_세_곳_모두로_간다() {
    let ga4 = RecordingProvider(identifier: "GA4")
    let amplitude = RecordingProvider(identifier: "Amplitude")
    let mixpanel = RecordingProvider(identifier: "Mixpanel")
    let client = AnalyticsClient.live(service: AnalyticsService(providers: [ga4, amplitude, mixpanel]))

    client.track(extensionEvent(isSentDirectly: false))

    XCTAssertEqual(ga4.trackedNames, ["highlight_created"])
    XCTAssertEqual(amplitude.trackedNames, ["highlight_created"])
    XCTAssertEqual(mixpanel.trackedNames, ["highlight_created"])
  }

  func test_클라이언트는_프로바이더의_기기_식별자를_돌려준다() {
    let amplitude = RecordingProvider(identifier: "Amplitude", deviceIdentifier: "DEVICE-1")
    let client = AnalyticsClient.live(service: AnalyticsService(providers: [amplitude]))

    XCTAssertEqual(client.deviceIdentifier("Amplitude"), "DEVICE-1")
    XCTAssertNil(client.deviceIdentifier("Mixpanel"))
  }

  func test_실제_Amplitude_프로바이더의_이름은_빼는_이름과_같다() {
    XCTAssertEqual(AmplitudeAnalyticsProvider(apiKey: nil).identifier, "Amplitude")
    XCTAssertEqual(AmplitudeAnalyticsProvider.providerIdentifier, "Amplitude")
  }

  func test_프로바이더가_없어도_아무_일도_일어나지_않는다() {
    let service = AnalyticsService(providers: [])

    service.start()
    service.track(UsageEvent.screenViewed(.home).event)
    service.setUserProperty(.hasOnboarded(true))
  }

  func test_키가_없으면_프로바이더가_붙지_않는다() {
    let configuration = AnalyticsConfiguration(
      amplitudeAPIKey: nil,
      mixpanelToken: nil,
      hasFirebaseConfigFile: false,
      isDebugLoggingEnabled: false
    )

    let service = AnalyticsService(configuration: configuration)
    service.start()
    service.track(ConversionEvent.highlightCreated.event)
  }

  func test_원격전송이_꺼지면_키가_있어도_원격_프로바이더가_붙지_않는다() {
    let configuration = AnalyticsConfiguration(
      amplitudeAPIKey: "amplitude-key",
      mixpanelToken: "mixpanel-token",
      hasFirebaseConfigFile: true,
      isDebugLoggingEnabled: true,
      isRemoteDeliveryEnabled: false
    )

    let service = AnalyticsService(configuration: configuration)

    XCTAssertEqual(service.providerIdentifiers, ["Console"])
  }

  func test_원격전송이_켜지면_설정된_원격_프로바이더가_붙는다() {
    let configuration = AnalyticsConfiguration(
      amplitudeAPIKey: nil,
      mixpanelToken: nil,
      hasFirebaseConfigFile: true,
      isDebugLoggingEnabled: false,
      isRemoteDeliveryEnabled: true
    )

    let service = AnalyticsService(configuration: configuration)

    XCTAssertEqual(service.providerIdentifiers, ["GA4"])
  }

  func test_Debug_구성은_실행_인자가_있을_때만_원격으로_보낸다() {
    let key = AnalyticsConfiguration.remoteDeliveryArgumentName
    UserDefaults.standard.removeObject(forKey: key)
    XCTAssertFalse(AnalyticsConfiguration.fromMainBundle().isRemoteDeliveryEnabled)

    UserDefaults.standard.set(true, forKey: key)
    defer { UserDefaults.standard.removeObject(forKey: key) }
    XCTAssertTrue(AnalyticsConfiguration.fromMainBundle().isRemoteDeliveryEnabled)
  }

  func test_Amplitude는_키가_없으면_시작하지_않는다() {
    XCTAssertFalse(AmplitudeAnalyticsProvider(apiKey: nil).start())
  }

  func test_Mixpanel은_토큰이_없으면_시작하지_않는다() {
    XCTAssertFalse(MixpanelAnalyticsProvider(token: nil).start())
  }

  func test_유저프로퍼티_이름과_구간() {
    let provider = RecordingProvider(identifier: "p")
    let service = AnalyticsService(providers: [provider])

    service.setUserProperty(.savedLinkCount(23))

    XCTAssertEqual(provider.properties.first?.name, "saved_link_count")
    XCTAssertEqual(provider.properties.first?.value, .string("20-49"))
  }
}

private func extensionEvent(isSentDirectly: Bool) -> ExtensionEvent {
  ExtensionEvent(
    name: "highlight_created",
    parameters: ["surface": .string("safari_extension")],
    occurredAt: Date(timeIntervalSince1970: 0),
    deliveredBy: .appLaunch,
    isSentDirectly: isSentDirectly
  )
}

private final class RecordingProvider: AnalyticsProviding, @unchecked Sendable {
  let identifier: String
  let deviceIdentifier: String?

  private(set) var trackedNames: [String] = []
  private(set) var properties: [AnalyticsUserProperty] = []

  init(identifier: String, deviceIdentifier: String? = nil) {
    self.identifier = identifier
    self.deviceIdentifier = deviceIdentifier
  }

  func start() -> Bool { true }

  func track(_ event: AnalyticsEvent) {
    trackedNames.append(event.name)
  }

  func setUserProperty(_ property: AnalyticsUserProperty) {
    properties.append(property)
  }

  func setUserID(_ userID: String?) {}
  func setCollectionEnabled(_ isEnabled: Bool) {}
}
