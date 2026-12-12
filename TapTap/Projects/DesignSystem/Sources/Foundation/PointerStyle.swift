public enum PointerStyle {
  public static var needsVisibleControls: Bool {
    #if os(iOS)
    true
    #else
    false
    #endif
  }
}
