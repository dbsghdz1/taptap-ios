//
//  analytics.js
//  TapTap
//

window.TapTap = window.TapTap || {};

window.TapTap.analytics = {
  track: function(event, properties) {
    try {
      return browser.runtime.sendMessage({
        action: 'trackAnalytics',
        event: event,
        properties: properties || {}
      })
        .then((response) => Boolean(response && response.success))
        .catch(() => false);
    } catch (error) {
      return Promise.resolve(false);
    }
  },

  trackHighlightCreated: function(highlight) {
    this.track('highlight_created', {
      color: highlight.color || 'unknown',
      text_length: String((highlight.text || '').length),
      is_practice: TapTap.practicePage && TapTap.practicePage.matches() ? 'true' : 'false',
      surface: 'safari_extension'
    });
  },

  trackExtensionActivated: function() {
    return this.track('extension_activated', { surface: 'safari_extension' });
  },

  trackHighlightDeleted: function() {
    this.track('highlight_deleted', { surface: 'safari_extension' });
  },

  trackMemoSaved: function(isEdit, memoText) {
    this.track('memo_saved', {
      is_edit: isEdit ? 'true' : 'false',
      text_length: String((memoText || '').length),
      surface: 'safari_extension'
    });
  },

  trackMemoDeleted: function() {
    this.track('memo_deleted', { surface: 'safari_extension' });
  },

  trackHighlightSynced: function(count) {
    this.track('highlight_synced', {
      count: String(count),
      surface: 'safari_extension'
    });
  }
};
