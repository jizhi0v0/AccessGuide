import AppKit

@MainActor extension GuidePresenter {
  func position(around bounds: CGRect) {
    guard let first = NSScreen.screens.first, let content = panel.contentView else { return }
    let base = CGRect(
      x: bounds.minX, y: first.frame.maxY - bounds.maxY, width: bounds.width, height: bounds.height)
    let screen =
      NSScreen.screens.first(where: { $0.frame.contains(CGPoint(x: base.midX, y: base.midY)) })
      ?? first
    let area = screen.visibleFrame.insetBy(dx: 4, dy: 4)
    let available = max(80, area.height - 56)
    if let host = content as? GuideHost, host.rootView.progress.maxHeight != available {
      host.rootView.progress.maxHeight = available
    }
    let size = content.fittingSize
    let right = base.maxX + 8
    let left = base.minX - size.width - 8
    let useRight = right + size.width <= area.maxX || (left < area.minX && base.midX < area.midX)
    let x = useRight ? min(right, area.maxX - size.width) : max(area.minX, left)
    let y = max(area.minY, min(base.midY - size.height / 2, area.maxY - size.height))
    let frame = CGRect(origin: CGPoint(x: x, y: y), size: size).integral
    if panel.frame != frame { panel.setFrame(frame, display: true) }
    if !panel.isVisible { panel.orderFrontRegardless() }
  }
}
