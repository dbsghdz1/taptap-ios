//
//  SafariWebExtensionHandler.swift
//  C6_Safari Extension
//
//  Created by 여성일 on 10/7/25.
//

import SafariServices
import SwiftData

#if os(iOS)
import Core
#endif

final class SafariWebExtensionHandler: NSObject, NSExtensionRequestHandling {
  private let appGroupID = "group.com.nbs.dev.ADA.shared"
  
  private var sharedUserDefaults: UserDefaults? {
    return UserDefaults(suiteName: appGroupID)
  }
  func beginRequest(with context: NSExtensionContext) {
    guard let item = context.inputItems.first as? NSExtensionItem else {
      context.completeRequest(returningItems: nil, completionHandler: nil)
      return
    }
    
    guard let userInfo = item.userInfo else {
      context.completeRequest(returningItems: nil, completionHandler: nil)
      return
    }
    
    guard let message = userInfo[SFExtensionMessageKey] as? [String: Any] else {
      context.completeRequest(returningItems: nil, completionHandler: nil)
      return
    }
    
    guard let action = message["action"] as? String else {
      self.sendResponse(to: context, with: ["error": "No action specified"])
      return
    }
    
    switch action {
    case "getLatestDataForURL":
      guard let url = message["url"] as? String else {
        self.sendResponse(to: context, with: ["error": "URL not provided"])
        return
      }
      
      let highlights = self.fetchHighlights(for: url) ?? []
      self.sendResponse(to: context, with: ["highlights": highlights])
      
    case "getHasShownHighlightToast":
      let hasShown = sharedUserDefaults?.bool(forKey: "hasShownHighlightToast") ?? false
      self.sendResponse(to: context, with: ["hasShownHighlightToast": hasShown])
      
    case "setHasShownHighlightToast":
      guard let value = message["value"] as? Bool else {
        self.sendResponse(to: context, with: ["error": "Value for hasShownHighlightToast not provided"])
        return
      }
      sharedUserDefaults?.set(value, forKey: "hasShownHighlightToast")
      let success = sharedUserDefaults?.synchronize() ?? false

      self.sendResponse(to: context, with: ["success": success])

    case "syncHighlights":
      guard let url = message["url"] as? String else {
        self.sendResponse(to: context, with: ["error": "URL not provided"])
        return
      }
      let title = message["title"] as? String ?? url
      let imageURL = message["imageURL"] as? String
      let drafts = message["highlights"] as? [[String: Any]] ?? []
      let onlyIfMissing = message["onlyIfMissing"] as? Bool ?? false
      if onlyIfMissing, ExtensionAnalyticsQueue.hasDeliveredOncePerInstall(name: "extension_activated") {
        self.sendResponse(to: context, with: ["success": true])
        return
      }
      let sync = HighlightSync(
        url: url,
        title: title,
        imageURL: imageURL?.isEmpty == false ? imageURL : nil,
        drafts: drafts.compactMap(highlightDraft(from:)),
        changes: (message["changes"] as? [[String: Any]] ?? []).compactMap(HighlightChange.init(message:))
      )
      let modelContext = ModelContext(AppGroupContainer.shared)
      let isSaved = (try? onlyIfMissing ? sync.saveIfMissing(in: modelContext) : sync.apply(in: modelContext)) != nil
      self.sendResponse(to: context, with: ["success": isSaved])
      
    case "trackAnalytics":
      guard let event = message["event"] as? String else {
        self.sendResponse(to: context, with: ["error": "Event not provided"])
        return
      }
      let properties = (message["properties"] as? [String: Any] ?? [:])
        .compactMapValues { value -> String? in
          if let text = value as? String { return text }
          if let number = value as? NSNumber { return number.stringValue }
          return nil
        }
      if event == "extension_activated" {
        ExtensionAnalyticsQueue.appendOncePerInstall(name: event, properties: properties)
      } else {
        ExtensionAnalyticsQueue.append(name: event, properties: properties)
      }
      #if os(iOS)
      nonisolated(unsafe) let request = context
      ExtensionEventUploader.shared.flush {
        self.sendResponse(to: request, with: ["success": true])
      }
      #else
      self.sendResponse(to: context, with: ["success": true])
      #endif

    default:
      self.sendResponse(to: context, with: ["error": "Unknown action"])
    }
  }
}

// MARK: - Communication Method
private extension SafariWebExtensionHandler {
  func highlightDraft(from message: [String: Any]) -> HighlightDraft? {
    guard let id = message["id"] as? String,
          let sentence = message["text"] as? String,
          let color = message["color"] as? String else { return nil }

    let memos = message["memos"] as? [[String: Any]] ?? []
    return HighlightDraft(
      id: id,
      sentence: sentence,
      type: highlightType(from: color),
      comments: memos.compactMap { memo in
        guard let id = memo["id"] as? Double,
              let text = memo["text"] as? String,
              let type = memo["type"] as? String else { return nil }
        return Comment(id: id, type: type, text: text)
      },
      isSynced: message["synced"] as? Bool ?? false
    )
  }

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

  func fetchHighlights(for urlString: String) -> Any? {
    let container = AppGroupContainer.shared
    
    let context = ModelContext(container)
    
    let fetchDescriptor = FetchDescriptor<ArticleItem>(predicate: #Predicate { $0.urlString == urlString })
    
    guard let linkItem = try? context.fetch(fetchDescriptor).first else {
      return nil
    }
    
    let highlights = linkItem.highlights ?? []
    
    do {
      let encoder = JSONEncoder()
      encoder.dateEncodingStrategy = .secondsSince1970
      let jsonData = try encoder.encode(highlights)
      let jsonObject = try JSONSerialization.jsonObject(with: jsonData, options: .allowFragments)
      return jsonObject
    } catch {
      print("하이라이트 인코딩 실패: \(error)")
      return nil
    }
  }
  
  func sendResponse(to context: NSExtensionContext, with message: [String: Any]) {
    let response = NSExtensionItem()
    response.userInfo = [SFExtensionMessageKey: message]
    context.completeRequest(returningItems: [response], completionHandler: nil)
  }
}
