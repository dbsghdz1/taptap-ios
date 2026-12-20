//
//  ShareViewController.swift
//  ae
//
//  Created by 여성일 on 10/13/25.
//

import MobileCoreServices
import SwiftData
import SwiftUI
import UIKit
import UniformTypeIdentifiers

import DesignSystem
import Core

// MARK: - ShareViewController
final class ShareViewController: UIViewController {
  private var hostingController: UIViewController?
  
  private var pageTitle: String = ""
  private var pageURL: String = ""
  private var pageImageURL: String?
  private var pageMediaCompany: String?
  private var draftHighlights: [[String: Any]]? = []
  private var currentLinkItem: ArticleItem?
  private var categoryToSave: CategoryItem? = nil
  private var reminderToSchedule: ShareReminder?
  private var saveActionTriggered: Bool = false
  private var isURLExisting: Bool = false
  private var isSaveComplete: Bool = false
  
  override func viewDidLoad() {
    super.viewDidLoad()
    configureViewController()
    extractAllData()
    addObservers()
  }

  override func viewDidLayoutSubviews() {
    super.viewDidLayoutSubviews()
    fitSheetToContentOnPad()
  }
}

// MARK: - Configuration Method
private extension ShareViewController {
  func configureViewController() {
    view.backgroundColor = .clear
  }
  
  func configureHostingController() {
    let container = AppGroupContainer.shared
    
    let newRootView: AnyView
    
    if isSaveComplete {
      newRootView = AnyView(SaveLottieView())
    } else {
      let originalRootView = RootWrapperView(
        container: container,
        isURLExisting: isURLExisting,
        saveAction: { [weak self] selectedCategory in
          guard let self = self else { return }
          self.categoryToSave = selectedCategory
          self.saveActionTriggered = true
          self.saveAllData()
        },
        onReminderChange: { [weak self] reminder in
          self?.reminderToSchedule = reminder
        }
      )
      newRootView = AnyView(originalRootView)
    }
    
    present(newRootView)
  }

  func present(_ newRootView: AnyView) {
    DispatchQueue.main.async { [weak self] in
      guard let self = self else { return }
      
      if let existingHostingController = self.hostingController {
        existingHostingController.willMove(toParent: nil)
        existingHostingController.view.removeFromSuperview()
        existingHostingController.removeFromParent()
      }
      let hostingController = UIHostingController(rootView: newRootView)
      self.hostingController = hostingController
      
      guard let hostingController = self.hostingController else { return }
      hostingController.view.backgroundColor = .clear
      hostingController.view.isOpaque = false
      
      addChild(hostingController)
      view.addSubview(hostingController.view)
      
      hostingController.view.translatesAutoresizingMaskIntoConstraints = false
      
      if self.isSaveComplete {
        NSLayoutConstraint.activate([
          hostingController.view.topAnchor.constraint(equalTo: self.view.topAnchor),
          hostingController.view.bottomAnchor.constraint(equalTo: self.view.bottomAnchor),
          hostingController.view.leadingAnchor.constraint(equalTo: self.view.leadingAnchor),
          hostingController.view.trailingAnchor.constraint(equalTo: self.view.trailingAnchor)
        ])
      } else {
        NSLayoutConstraint.activate([
          hostingController.view.bottomAnchor.constraint(equalTo: view.bottomAnchor),
          hostingController.view.leadingAnchor.constraint(equalTo: view.leadingAnchor),
          hostingController.view.trailingAnchor.constraint(equalTo: view.trailingAnchor)
        ])
      }
      hostingController.didMove(toParent: self)
    }
  }
}

private extension ShareViewController {
  func fitSheetToContentOnPad() {
    guard traitCollection.userInterfaceIdiom == .pad, !isSaveComplete,
          let contentView = hostingController?.view else { return }
    let height = contentView.systemLayoutSizeFitting(
      CGSize(width: view.bounds.width, height: UIView.layoutFittingCompressedSize.height),
      withHorizontalFittingPriority: .required,
      verticalFittingPriority: .fittingSizeLevel
    ).height
    guard height > 0, abs(preferredContentSize.height - height) > 1 else { return }
    preferredContentSize = CGSize(width: 540, height: height)
  }
}

// MARK: - Notification Method
private extension ShareViewController {
  func addObservers() {
    NotificationCenter.default.addObserver(self, selector: #selector(dismissKeyboard), name: .dismissKeyboard, object: nil)
    NotificationCenter.default.addObserver(self, selector: #selector(closeExtensionSelector), name: .closeShareExtension, object: nil)
    NotificationCenter.default.addObserver(self, selector: #selector(handleNewCategorySave), name: .newCategoryDidSave, object: nil)
    NotificationCenter.default.addObserver(self, selector: #selector(openAppAndCloseExtension), name: .openAppAndCloseExtension, object: nil)
  }
  
  @objc func dismissKeyboard() { view.endEditing(true) }
  @objc func closeExtensionSelector() { self.closeExtension(clearDrafts: true) }
  
  @objc func handleNewCategorySave(_ notification: Notification) {
    if let newCategory = notification.userInfo?["newCategory"] as? CategoryItem {
      self.categoryToSave = newCategory
      self.saveActionTriggered = true
      self.saveAllData()
    }
  }
  
  @objc func openAppAndCloseExtension(_ notification: Notification) {
    if let url = URL(string: "nbs://") {
      var responder: UIResponder? = self
      while responder != nil {
        if let app = responder as? UIApplication {
          app.open(url, options: [:], completionHandler: nil)
          break
        }
        responder = responder?.next
      }
    }
    self.closeExtension(clearDrafts: true)
  }
}

// MARK: - ShareExtension Method
private extension ShareViewController {
  func extractAllData() {
    let items = extensionContext?.inputItems.compactMap { $0 as? NSExtensionItem } ?? []
    let providers = items.flatMap { $0.attachments ?? [] }
    let contentTexts = items.compactMap { $0.attributedContentText?.string }

    Task { [weak self] in
      if let results = await Self.preprocessingResults(from: providers), self?.apply(results) == true {
        self?.checkIfURLExistsAndConfigure()
        return
      }
      var url = await Self.webURL(from: providers)
      if url == nil {
        url = await Self.textLink(from: providers)
      }
      if url == nil {
        url = contentTexts.lazy.compactMap { SharedLink.firstWebURL(in: $0) }.first
      }
      guard let url else {
        self?.showUnsupportedShare()
        return
      }
      self?.apply(url)
      self?.checkIfURLExistsAndConfigure()
    }

    DispatchQueue.main.asyncAfter(deadline: .now() + 10) { [weak self] in
      guard let self, self.hostingController == nil else { return }
      self.showUnsupportedShare()
    }
  }

  static func preprocessingResults(from providers: [NSItemProvider]) async -> PreprocessingResults? {
    let identifier = UTType.propertyList.identifier
    for provider in providers where provider.hasItemConformingToTypeIdentifier(identifier) {
      return await withCheckedContinuation { continuation in
        provider.loadItem(forTypeIdentifier: identifier, options: nil) { item, _ in
          let dictionary = item as? [String: Any]
          let results = dictionary?[NSExtensionJavaScriptPreprocessingResultsKey] as? [String: Any]
          continuation.resume(returning: results.map(PreprocessingResults.init))
        }
      }
    }
    return nil
  }

  static func webURL(from providers: [NSItemProvider]) async -> URL? {
    let identifier = UTType.url.identifier
    for provider in providers where provider.hasItemConformingToTypeIdentifier(identifier) {
      let url: URL? = await withCheckedContinuation { continuation in
        provider.loadItem(forTypeIdentifier: identifier, options: nil) { item, _ in
          continuation.resume(returning: item as? URL)
        }
      }
      if let url, SharedLink.isWeb(url) { return url }
    }
    return nil
  }

  static func textLink(from providers: [NSItemProvider]) async -> URL? {
    let identifier = UTType.plainText.identifier
    for provider in providers where provider.hasItemConformingToTypeIdentifier(identifier) {
      let text: String? = await withCheckedContinuation { continuation in
        provider.loadItem(forTypeIdentifier: identifier, options: nil) { item, _ in
          let text = item as? String
            ?? (item as? NSAttributedString)?.string
            ?? (item as? Data).flatMap { String(data: $0, encoding: .utf8) }
          continuation.resume(returning: text)
        }
      }
      if let text, let url = SharedLink.firstWebURL(in: text) { return url }
    }
    return nil
  }

  func apply(_ results: PreprocessingResults) -> Bool {
    guard let url = results.url.flatMap(URL.init(string:)), SharedLink.isWeb(url),
          let urlString = results.url else { return false }
    pageURL = urlString
    pageTitle = results.title ?? url.host ?? ""
    pageImageURL = results.imageURL
    pageMediaCompany = results.mediaCompany
    draftHighlights = results.highlights
    return true
  }

  func apply(_ url: URL) {
    pageURL = url.absoluteString
    pageTitle = url.host ?? ""
    draftHighlights = []
  }

  func showUnsupportedShare() {
    let view = UnsupportedShareView { [weak self] in
      self?.closeExtension(clearDrafts: false)
    }
    present(AnyView(view))
  }
  
  func checkIfURLExistsAndConfigure() {
    let container = AppGroupContainer.shared
    let context = container.mainContext
    let urlString = self.pageURL
    let fetchDescriptor = FetchDescriptor<ArticleItem>(predicate: #Predicate { $0.urlString == urlString })
    
    if let _ = try? context.fetch(fetchDescriptor).first {
      self.isURLExisting = true
    } else {
      self.isURLExisting = false
    }
    configureHostingController()
  }
  
  private func closeExtension(clearDrafts: Bool) {
    let extensionItem = NSExtensionItem()
    if clearDrafts {
      let arguments = ["clearDrafts": true]
      extensionItem.attachments = [NSItemProvider(item: arguments as NSSecureCoding, typeIdentifier: UTType.propertyList.identifier)]
    }
    self.extensionContext?.completeRequest(returningItems: [extensionItem], completionHandler: nil)
  }
}

// MARK: - PreprocessingResults
private struct PreprocessingResults: @unchecked Sendable {
  let title: String?
  let url: String?
  let imageURL: String?
  let mediaCompany: String?
  let highlights: [[String: Any]]?

  init(_ results: [String: Any]) {
    title = results["title"] as? String
    url = results["url"] as? String
    imageURL = results["imageURL"] as? String
    mediaCompany = results["mediaCompany"] as? String
    if let json = results["highlightsJSON"] as? String {
      let parsed = json.data(using: .utf8).flatMap { try? JSONSerialization.jsonObject(with: $0) }
      highlights = parsed as? [[String: Any]] ?? []
    } else {
      highlights = results["highlights"] as? [[String: Any]] ?? []
    }
  }
}

// MARK: - SwiftData
private extension ShareViewController {
  func highlightType(from rgba: String) -> String {
    switch rgba {
    case "rgba(255, 85, 249, 0.2)":
      return "What"
    case "rgba(255, 241, 39, 0.2)":
      return "Why"
    case "rgba(31, 180, 255, 0.2)":
      return "Detail"
    default:
      return "What"
    }
  }
  
  func saveAllData() {
    guard !self.pageURL.isEmpty else {
      return
    }
    
    let container = AppGroupContainer.shared
    
    let context = container.mainContext
    let urlString = self.pageURL
    let fetchDescriptor = FetchDescriptor<ArticleItem>(predicate: #Predicate { $0.urlString == urlString })
    
    let linkItem: ArticleItem
    if let existingLink = try? context.fetch(fetchDescriptor).first {
      linkItem = existingLink
      linkItem.imageURL = self.pageImageURL
      //      linkItem.newsCompany = self.pageMediaCompany
    } else {
      linkItem = ArticleItem(urlString: self.pageURL, title: self.pageTitle, imageURL: self.pageImageURL)
      context.insert(linkItem)
    }
    
    if self.saveActionTriggered {
      linkItem.category = self.categoryToSave
    }
    
    self.currentLinkItem = linkItem
    
    if let drafts = self.draftHighlights, !drafts.isEmpty {
      for draft in drafts {
        guard let id = draft["id"] as? String,
              let sentence = draft["text"] as? String,
              let type = draft["color"] as? String else { continue }
        
        let commentsArray = draft["memos"] as? [[String: Any]] ?? []
        
        let comments = commentsArray.compactMap { commentDict -> Comment? in
          guard let commentId = commentDict["id"] as? Double,
                let commentText = commentDict["text"] as? String,
                let commentType = commentDict["type"] as? String else { return nil }
          return Comment(id: commentId, type: commentType, text: commentText)
        }
        
        let highlightId = id
        let highlightFetch = FetchDescriptor<HighlightItem>(predicate: #Predicate { $0.id == highlightId })
        if let existingHighlight = try? context.fetch(highlightFetch).first {
          existingHighlight.sentence = sentence
          existingHighlight.type = highlightType(from: type)
          existingHighlight.comments = comments
        } else {
          let newHighlight = HighlightItem(
            id: id,
            sentence: sentence,
            type: highlightType(from: type),
            createdAt: Date(),
            comments: comments
          )
          newHighlight.link = linkItem
          context.insert(newHighlight)
        }
      }
    }
    
    do {
      try context.save()
      scheduleReminder(for: linkItem)
      ExtensionAnalyticsQueue.append(
        name: "link_save",
        properties: [
          "link_source": "share_extension",
          "has_category": self.categoryToSave != nil ? "true" : "false",
          "highlight_count": String(self.draftHighlights?.count ?? 0)
        ]
      )
      ExtensionEventUploader.shared.flush()
      DispatchQueue.main.async {
        self.isSaveComplete = true
        self.configureHostingController()
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
          self.closeExtension(clearDrafts: true)
        }
      }
    } catch {
      self.closeExtension(clearDrafts: false)
    }
  }
  
  func scheduleReminder(for linkItem: ArticleItem) {
    guard let reminder = reminderToSchedule else { return }
    let articleID = linkItem.id
    let title = ArticleReminder.title(for: linkItem.title, urlString: linkItem.urlString)

    Task {
      let isChange = await ArticleReminder.scheduledDate(articleID: articleID) != nil
      guard await ArticleReminder.schedule(articleID: articleID, title: title, date: reminder.date) else { return }
      ShareReminderEvent.set(
        option: reminder.option,
        leadHours: ArticleReminderTime.leadHours(from: Date(), to: reminder.date),
        isChange: isChange
      )
    }
  }

  func updateLinkItem(with category: CategoryItem) {
    guard let linkItem = self.currentLinkItem else {
      self.closeExtension(clearDrafts: false)
      return
    }
    
    let container = AppGroupContainer.shared
    
    let context = container.mainContext
    linkItem.category = category
    
    do {
      try context.save()
      ExtensionAnalyticsQueue.append(
        name: "share_category_picked",
        properties: ["link_source": "share_extension"]
      )
      ExtensionEventUploader.shared.flush()
      self.closeExtension(clearDrafts: true)
    } catch {
      self.closeExtension(clearDrafts: false)
    }
  }
}

enum ShareReminderEvent {
  static func pickerViewed() {
    send(name: "article_reminder_picker_view")
  }

  static func permissionAnswered(isGranted: Bool) {
    send(name: "article_reminder_permission", properties: ["is_granted": isGranted ? "true" : "false"])
  }

  static func set(option: ArticleReminderOption, leadHours: Int, isChange: Bool) {
    send(
      name: "article_reminder_set",
      properties: [
        "option": option.rawValue,
        "lead_hours": String(leadHours),
        "is_change": isChange ? "true" : "false"
      ]
    )
  }

  private static func send(name: String, properties: [String: String] = [:]) {
    var properties = properties
    properties["surface"] = "share_extension"
    ExtensionAnalyticsQueue.append(name: name, properties: properties)
    ExtensionEventUploader.shared.flush()
  }
}

extension Notification.Name {
  static let dismissKeyboard = Notification.Name("dismissKeyboardNotification")
  static let newCategoryDidSave = Notification.Name("newCategoryDidSave")
  static let closeShareExtension = Notification.Name("closeShareExtension")
  static let openAppAndCloseExtension = Notification.Name("openAppAndCloseExtension")
}
