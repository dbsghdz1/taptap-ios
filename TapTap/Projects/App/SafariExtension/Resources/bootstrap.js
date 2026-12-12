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
  storageKey: 'extensionActivatedTracked',

  trackOnce: function() {
    try {
      const key = this.storageKey;
      browser.storage.local.get(key)
        .then((stored) => {
          if (stored && stored[key]) return;
          if (!TapTap.analytics || !TapTap.analytics.trackExtensionActivated) return;
          return TapTap.analytics.trackExtensionActivated().then((delivered) => {
            if (!delivered) return;
            return browser.storage.local.set({ [key]: true });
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
  TapTap.activation.trackOnce();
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
