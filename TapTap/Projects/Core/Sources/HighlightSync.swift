import Foundation
import SwiftData

public struct HighlightDraft {
  public let id: String
  public let sentence: String
  public let type: String
  public let comments: [Comment]
  public let isSynced: Bool

  public init(id: String, sentence: String, type: String, comments: [Comment], isSynced: Bool) {
    self.id = id
    self.sentence = sentence
    self.type = type
    self.comments = comments
    self.isSynced = isSynced
  }
}

public enum HighlightChange: Equatable {
  case save(id: String)
  case color(id: String)
  case memo(id: String, memoID: Double)
  case memoRemoved(id: String, memoID: Double)
  case remove(id: String)
}

public struct HighlightSync {
  public let url: String
  public let title: String
  public let imageURL: String?
  public let drafts: [HighlightDraft]
  public let changes: [HighlightChange]

  public init(url: String, title: String, imageURL: String?, drafts: [HighlightDraft], changes: [HighlightChange]) {
    self.url = url
    self.title = title
    self.imageURL = imageURL
    self.drafts = drafts
    self.changes = changes
  }

  public func saveIfMissing(in context: ModelContext) throws {
    guard try article(in: context) == nil else { return }
    try insertArticle(in: context)
  }

  public func apply(in context: ModelContext) throws {
    guard let article = try article(in: context) else {
      try insertArticle(in: context)
      return
    }

    if article.imageURL?.isEmpty != false, let imageURL {
      article.imageURL = imageURL
    }

    for change in changes {
      apply(change, to: article, in: context)
    }

    let savedIDs = Set((article.highlights ?? []).map(\.id))
    for draft in drafts where !draft.isSynced && !savedIDs.contains(draft.id) {
      insert(draft, to: article, in: context)
    }

    article.lastViewedDate = Date()
    try context.save()
  }

  private func article(in context: ModelContext) throws -> ArticleItem? {
    let url = url
    return try context.fetch(FetchDescriptor<ArticleItem>(predicate: #Predicate { $0.urlString == url })).first
  }

  private func insertArticle(in context: ModelContext) throws {
    guard !drafts.isEmpty else { return }
    let article = ArticleItem(urlString: url, title: title, imageURL: imageURL)
    context.insert(article)
    for draft in drafts {
      insert(draft, to: article, in: context)
    }
    try context.save()
  }

  private func apply(_ change: HighlightChange, to article: ArticleItem, in context: ModelContext) {
    let id = change.id
    let saved = article.highlights?.first { $0.id == id }

    if case .remove = change {
      guard let saved else { return }
      article.highlights?.removeAll { $0.id == id }
      context.delete(saved)
      return
    }

    guard let draft = drafts.first(where: { $0.id == id }) else { return }
    guard let saved else {
      insert(draft, to: article, in: context)
      return
    }

    switch change {
    case .save:
      saved.sentence = draft.sentence
      saved.type = draft.type
    case .color:
      saved.type = draft.type
    case .memo(_, let memoID):
      guard let comment = draft.comments.first(where: { $0.id == memoID }) else { return }
      if let index = saved.comments.firstIndex(where: { $0.id == memoID }) {
        saved.comments[index] = comment
      } else {
        saved.comments.append(comment)
      }
    case .memoRemoved(_, let memoID):
      saved.comments.removeAll { $0.id == memoID }
    case .remove:
      return
    }
  }

  private func insert(_ draft: HighlightDraft, to article: ArticleItem, in context: ModelContext) {
    let highlight = HighlightItem(
      id: draft.id,
      sentence: draft.sentence,
      type: draft.type,
      createdAt: Date(),
      comments: draft.comments
    )
    context.insert(highlight)
    highlight.link = article
  }
}

extension HighlightChange {
  public var id: String {
    switch self {
    case .save(let id), .color(let id), .remove(let id): return id
    case .memo(let id, _), .memoRemoved(let id, _): return id
    }
  }

  public init?(message: [String: Any]) {
    guard let kind = message["kind"] as? String, let id = message["id"] as? String else { return nil }
    let memoID = (message["memoId"] as? NSNumber)?.doubleValue

    switch (kind, memoID) {
    case ("save", _): self = .save(id: id)
    case ("color", _): self = .color(id: id)
    case ("remove", _): self = .remove(id: id)
    case ("memo", let memoID?): self = .memo(id: id, memoID: memoID)
    case ("memoRemoved", let memoID?): self = .memoRemoved(id: id, memoID: memoID)
    default: return nil
    }
  }
}
