//
//  bootstrap.js
//  TapTap
//
//  Created by Hong on 1/20/26.
//

window.TapTap = window.TapTap || {};
const TapTap = window.TapTap;

TapTap.practicePage = {
  host: 'dbsghdz1.github.io',
  path: '/taptap-docs/practice',

  matches: function() {
    if (location.hostname !== this.host) return false;
    const pathname = location.pathname;
    return pathname === this.path || pathname.indexOf(this.path + '/') === 0;
  },

  markExtensionOn: function() {
    if (!this.matches()) return;
    document.documentElement.setAttribute('data-taptap-extension', 'on');
  }
};

TapTap.activation = {
  storageKey: 'extensionActivatedSentAt',
  resendInterval: 24 * 60 * 60 * 1000,
  retryDelays: [500, 1500, 4000],

  report: function(attempt = 0) {
    try {
      const key = this.storageKey;
      browser.storage.local.get(key)
        .then((stored) => {
          const sentAt = stored && stored[key];
          const isRecent = sentAt && Date.now() - sentAt < this.resendInterval;
          if (isRecent && !TapTap.practicePage.matches()) return;
          if (!TapTap.analytics || !TapTap.analytics.trackExtensionActivated) return;
          return TapTap.analytics.trackExtensionActivated().then((delivered) => {
            if (delivered) return browser.storage.local.set({ [key]: Date.now() });
            const delay = this.retryDelays[attempt];
            if (delay) setTimeout(() => this.report(attempt + 1), delay);
          });
        })
        .catch(() => {});
    } catch (error) {
      return;
    }
  }
};

function initializeWhenReady(tryCount = 0) {
  if (!TapTap.gesture || !TapTap.highlight || !TapTap.tooltip) {
    if (tryCount > 50) {
      return;
    }
    setTimeout(() => initializeWhenReady(tryCount + 1), 20);
    return;
  }
 
  TapTap.practicePage.markExtensionOn();
  TapTap.activation.report();
  TapTap.gesture.init();
  TapTap.highlight.init();
  TapTap.tooltip.init();
  TapTap.memo?.init?.();
  TapTap.customAlert?.init?.();
  TapTap.highlight.restoreHighlights();
}

if (document.readyState === 'loading') {
  document.addEventListener('DOMContentLoaded', () => initializeWhenReady());
} else {
  initializeWhenReady();
}
