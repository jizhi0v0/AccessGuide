// Build with the debug AccessGuide library and Tests/AccessGuideTests/Walkthrough.swift.
// Uses real panel layout and rendering but never opens Settings or grants access.
import AppKit
@testable import AccessGuide

@main @MainActor struct Replay {
  static func main() async {
    _ = NSApplication.shared
    NSApp.setActivationPolicy(.accessory)
    guard let screen = NSScreen.screens.first else { return }
    let anchor = CGRect(x: screen.frame.midX - 300, y: screen.frame.midY - 260, width: 600, height: 520)
    let presenter = GuidePresenter()
    for route in Walkthrough.routes {
      let initial = route.makeFlow()
      var cases = route.path.indices.map { route.excursion(to: $0) }
      if route.scoped || route.kind == .fullDiskAccess {
        cases.append([.list, .targets, .nested, .targets, .list])
      }
      for scenes in cases {
        let state = PanelState()
        presenter.panel.contentView = GuideHost(rootView: Card(
          title: initial.title, steps: initial.steps, backTitle: initial.strings["back"],
          style: .init(), dragStepIndices: initial.dragStepIndices, progress: state, back: {}))
        var tops: [Bool: CGFloat] = [:]
        var flow = initial
        var time = 0.0
        for scene in scenes {
          let nested = scene == .nested
          let sheets = [
            Surface(id: 1, layer: 0, frame: anchor.insetBy(dx: -80, dy: 40), pid: 0),
            Surface(id: 2, layer: 8, frame: anchor.insetBy(dx: -140, dy: 60), pid: 0),
          ]
          for offset in [0.0, 0.28, 0.56, 0.84] {
            let action = flow.advance(scene.sample(time + offset))
            if action == .finish { break }
            if offset > 0 && state.action == action { continue }
            state.action = action
            presenter.position(main: anchor, sheets: nested ? sheets : [])
            if nested, screen.visibleFrame.width >= anchor.width + 880 {
              for sheet in sheets {
                precondition(!presenter.panel.frame.intersects(sheet.frame))
              }
            }
            let frame = presenter.panel.frame
            if let top = tops[nested] { precondition(abs(top - frame.maxY) <= 1) }
            tops[nested] = frame.maxY
            print(route.kind, route.scoped, scene, state.index + 1, frame)
            try? await Task.sleep(for: .milliseconds(360))
          }
          time += 1.12
        }
        presenter.panel.orderOut(nil)
        presenter.panel.contentView = nil
        try? await Task.sleep(for: .milliseconds(180))
      }
    }
  }
}
