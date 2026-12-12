//
//  gesture.js
//  TapTap
//
//  Created by Hong on 1/20/26.
//

window.TapTap = window.TapTap || {};
TapTap.gesture = {
  lastTapTime: 0,
  lastTapPoint: null,
  lastPointerType: '',
  touchStartPoint: null,
  isMultiTouch: false,
  
  init: function() {
    document.addEventListener('touchstart', this.handleTouchStart.bind(this), { capture: true, passive: true });
    document.addEventListener('touchend', this.handleTouchEnd.bind(this), false);
    document.addEventListener('pointerdown', (event) => { this.lastPointerType = event.pointerType; }, true);
    document.addEventListener('dblclick', this.handleDoubleClick.bind(this), false);
    document.addEventListener('mouseup', this.handleMouseUpSelection.bind(this), false);
  },

  usesMouse: function() {
    return !('ontouchend' in window) || this.lastPointerType === 'mouse';
  },

  handleDoubleClick: function(event) {
    if (!this.usesMouse()) return;
    this.handleDoubleTap(event);
  },

  handleMouseUpSelection: function(event) {
    if (!this.usesMouse() || event.button !== 0) return;

    const tooltip = TapTap.tooltip;
    const memoUI = TapTap.memo && TapTap.memo.memoUIElement;
    if (!tooltip || !tooltip.element) return;
    if (tooltip.element.contains(event.target)) return;
    if (memoUI && memoUI.contains(event.target)) return;
    if (event.target.closest && event.target.closest('#taptap-custom-alert-overlay')) return;

    setTimeout(() => {
      if (tooltip.element.style.display === 'block') return;
      if (memoUI && memoUI.style.display === 'flex') return;

      const selection = window.getSelection();
      if (!selection || selection.rangeCount === 0 || selection.isCollapsed) return;

      const range = selection.getRangeAt(0);
      if (!range.toString().trim()) return;

      let ancestor = range.commonAncestorContainer;
      if (ancestor.nodeType !== Node.ELEMENT_NODE) ancestor = ancestor.parentElement;
      const wrapper = ancestor ? ancestor.closest('.taptap-wrapper') : null;

      tooltip.show(range, wrapper ? wrapper.dataset.highlightId : null);
    }, 0);
  },

  handleTouchStart: function(event) {
    this.isMultiTouch = event.touches.length > 1;
    const touch = event.changedTouches[0];
    this.touchStartPoint = { x: touch.clientX, y: touch.clientY };
  },

  handleTouchEnd: function(event) {
    const touch = event.changedTouches[0];
    const point = { x: touch.clientX, y: touch.clientY };
    const isTap = !this.isMultiTouch && event.touches.length === 0 && this.isNear(point, this.touchStartPoint, 10);

    if (!isTap) {
      this.lastTapTime = 0;
      this.lastTapPoint = null;
      return;
    }

    const currentTime = new Date().getTime();
    const timeSinceLastTap = currentTime - this.lastTapTime;

    if (timeSinceLastTap < 300 && timeSinceLastTap > 0 && this.isNear(point, this.lastTapPoint, 40)) {
      this.handleDoubleTap(event);
    }

    this.lastTapTime = currentTime;
    this.lastTapPoint = point;
  },

  isNear: function(a, b, distance) {
    return Boolean(b) && Math.hypot(a.x - b.x, a.y - b.y) <= distance;
  },

  handleDoubleTap: function(event) {
      console.log("더블탭 감지됨");

      const wrapper = event.target.closest('.taptap-wrapper');
      
      if (wrapper) {
        // 1. 더블탭 동작이므로 열려있을 수 있는 툴팁을 즉시 닫아 겹침 현상 방지
        if (TapTap.tooltip && TapTap.tooltip.hide) {
            TapTap.tooltip.hide();
        }

        const highlightId = wrapper.dataset.highlightId;
        const containerId = 'capsules-for-' + highlightId;
        const capsuleContainer = document.getElementById(containerId);
        
        // 메모가 실제로 존재하는지 확인
        const hasMemos = capsuleContainer && capsuleContainer.childElementCount > 0;

        const deleteHighlightAndMemos = () => {
          if (capsuleContainer) {
            capsuleContainer.remove();
          }
          // 안정적인 Element 직접 전달 방식으로 삭제
          if (TapTap.highlight && TapTap.highlight.removeHighlightElement) {
            TapTap.highlight.removeHighlightElement(wrapper);
          } else {
            TapTap.highlight.removeHighlight(highlightId);
          }
        };

        if (hasMemos) {
          TapTap.customAlert.show(
            "삭제한 메모는 복구할 수 없어요",
            () => {
              deleteHighlightAndMemos();
            }
          );
        } else {
          deleteHighlightAndMemos();
        }
        
        // 이벤트 중복 처리 방지
        event.preventDefault();
        event.stopPropagation();
        
      } else {
        TapTap.sentence.selectSentenceAt(event);
        event.preventDefault();
      }
  }
};

