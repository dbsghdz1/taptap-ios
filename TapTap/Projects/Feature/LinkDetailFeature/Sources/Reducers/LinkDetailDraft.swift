import Foundation

import AnalyticsKit
import Core
import Shared

public struct LinkDetailDraft: Equatable {
  struct EditedComment: Equatable {
    let id: Double
    let highlightID: String
    let text: String
  }

  struct NewComment: Equatable {
    let highlightID: String
    let comment: Comment
  }

  let linkID: String
  var title: String?
  var memo: String?
  var hadMemo = false
  var editedComment: EditedComment?
  var newComment: NewComment?

  @MainActor
  public func save(using client: SwiftDataClient, analytics: AnalyticsClient) throws {
    if let title {
      try client.link.updateLinkTitle(linkID, title)
    }
    if let memo {
      try client.link.updateLinkMemo(linkID, memo)
      analytics.track(ConversionEvent.memoSaved(isEdit: hadMemo))
    }
    if let editedComment {
      try client.highlight.updateComment(
        commentId: editedComment.id,
        newText: editedComment.text,
        highlightId: editedComment.highlightID
      )
      analytics.track(ConversionEvent.memoSaved(isEdit: true))
    }
    if let newComment {
      try client.highlight.addComment(newComment.comment, to: newComment.highlightID)
      analytics.track(ConversionEvent.memoSaved(isEdit: false))
    }
  }
}

public extension LinkDetailFeature.State {
  var draft: LinkDetailDraft? {
    guard !isDeleted else { return nil }

    var draft = LinkDetailDraft(linkID: link.id)
    let highlights = summary.article.highlights ?? []

    let title = editedTitle.trimmingCharacters(in: .whitespacesAndNewlines)
    if isEditingTitle, !title.isEmpty, title != link.title {
      draft.title = title
    }

    let memo = editedMemo.trimmingCharacters(in: .whitespacesAndNewlines)
    if hasEditedMemo, memo != link.userMemo {
      draft.memo = memo
      draft.hadMemo = !link.userMemo.isEmpty
    }

    if let commentID = summary.editingCommentId,
       let highlight = highlights.first(where: { $0.comments.contains { $0.id == commentID } }),
       let comment = highlight.comments.first(where: { $0.id == commentID }),
       !summary.editedCommentText.isEmpty, comment.text != summary.editedCommentText {
      draft.editedComment = .init(id: commentID, highlightID: highlight.id, text: summary.editedCommentText)
    }

    if let highlightID = summary.addingCommentToHighlightId,
       let highlight = highlights.first(where: { $0.id == highlightID }),
       !summary.newCommentText.isEmpty {
      draft.newComment = .init(
        highlightID: highlightID,
        comment: Comment(id: Date().timeIntervalSince1970, type: highlight.type, text: summary.newCommentText)
      )
    }

    let isUnchanged = draft.title == nil && draft.memo == nil
      && draft.editedComment == nil && draft.newComment == nil
    return isUnchanged ? nil : draft
  }
}
