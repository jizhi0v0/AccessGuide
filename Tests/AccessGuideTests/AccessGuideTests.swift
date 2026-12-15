import Foundation
import Testing

@testable import AccessGuide

@Test func translations() {
  let base = GuideStrings.table("en")
  #expect(!base.isEmpty)
  for language in GuideStrings.languages {
    let table = GuideStrings.table(language)
    #expect(table.keys == base.keys)
    let strings = GuideStrings(language: language, appName: "A%{x} **")
    #expect(strings.language == language)
    for (key, value) in base {
      #expect(table[key]?.isEmpty == false)
      for token in ["{target}", "{app}"] {
        #expect(table[key]?.contains(token) == value.contains(token))
      }
    }
    #expect(strings["deviceControl.2"].contains("A%{x} **"))
  }
  #expect(GuideStrings(language: "zh-TW").language == "zh-Hant")
  #expect(GuideStrings(language: "xx").language == "en")
  #expect(
    GuideStrings(language: "ja", appName: "Demo", overrides: ["picker": "file {app}"])["picker"]
      == "file Demo")
}

@MainActor @Test func controlTransitions() {
  var flow = BuiltInFlow(kind: .deviceControl, strings: .init())
  let choice = CGSize(width: 540, height: 338)
  let warning = CGSize(width: 540, height: 600)
  let auth = CGSize(width: 260, height: 424)
  #expect(flow.advance(.init(sheets: [warning])) == .highlight(0))
  #expect(flow.advance(.init(hasPrivacyMenu: true)) == .highlight(1))
  #expect(flow.advance(.init(sheets: [choice], elapsed: 1)) == .highlight(2))
  #expect(flow.advance(.init(elapsed: 1.2)) == .highlight(0))
  #expect(flow.advance(.init(sheets: [warning], elapsed: 1.4)) == .highlight(3))
  #expect(flow.advance(.init(sheets: [auth, warning], elapsed: 2)) == .highlight(4))
  #expect(flow.advance(.init(sheets: [warning], elapsed: 2.5)) == .highlight(3))
  #expect(flow.advance(.init(elapsed: 3)) == .highlight(0))
  #expect(flow.advance(.init(sheets: [auth], elapsed: 7)) == .highlight(0))
  var scoped = BuiltInFlow(
    kind: .deviceControl, strings: .init(language: "en"), selectedApp: "Editor")
  #expect(scoped.steps[3].contains("Editor"))
  #expect(!scoped.steps.joined().contains("Override System Protections"))
  #expect(scoped.advance(.init(sheets: [choice])) == .highlight(2))
  let list = CGSize(width: 460, height: 352)
  #expect(scoped.advance(.init(sheets: [list])) == .highlight(3))
  #expect(scoped.advance(.init(hasPicker: true, elapsed: 0.3)) == .highlight(3))
  _ = scoped.advance(.init(elapsed: 0.6))
  #expect(
    scoped.advance(.init(hasPicker: true, elapsed: 2))
      == .highlight(1, text: scoped.strings["picker"], dragApp: true))
  #expect(
    scoped.advance(.init(sheets: [auth, warning], elapsed: 26))
      == .highlight(2, text: scoped.strings["scoped.cancel"]))
  #expect(
    scoped.advance(.init(sheets: [auth, list])) == .highlight(4, text: scoped.strings["scoped.5"]))
  #expect(
    flow.advance(.init(sheets: [list], hasPicker: true))
      == .highlight(3, text: flow.strings["scoped.generic"]))
}

@MainActor @Test func recordingAndDisk() {
  let auth = CGSize(width: 260, height: 348)
  let later = CGSize(width: 260, height: 220)
  for kind in [PermissionGuide.screenRecording, .fullDiskAccess, .appManagement] {
    var flow = BuiltInFlow(kind: kind, strings: .init())
    #expect(
      flow.advance(.init(sheets: [auth])) == .highlight(0, text: flow.strings["authenticate"]))
    #expect(flow.advance(.init(hasPicker: true)) == .highlight(1, dragApp: true))
    #expect(flow.advance(.init(hasPicker: true, droppedInPicker: true)) == .highlight(2))
    _ = flow.advance(.init(sheets: [auth]))
    _ = flow.advance(.init(sheets: [auth], elapsed: 35))
    _ = flow.advance(.init(elapsed: 35.5))
    let result = flow.advance(.init(sheets: [later], elapsed: 36))
    if kind == .screenRecording {
      #expect(result == .highlight(3))
      #expect(flow.advance(.init(elapsed: 38)) == .finish)
    } else {
      #expect(result != .highlight(3))
      #expect(flow.advance(.init(elapsed: 38)) != .finish)
    }
  }
}

@MainActor @Test func diskChoicesAndCancellation() {
  var disk = BuiltInFlow(kind: .fullDiskAccess, strings: .init())
  let choice = CGSize(width: 540, height: 320)
  let warning = CGSize(width: 540, height: 600)
  let auth = CGSize(width: 260, height: 404)
  #expect(disk.advance(.init(sheets: [choice])) == .highlight(3))
  #expect(disk.advance(.init(sheets: [warning])) == .highlight(4))
  #expect(disk.advance(.init(sheets: [auth, warning])) == .highlight(5))
  #expect(disk.advance(.init(sheets: [warning], elapsed: 50)) == .highlight(4))
  #expect(
    disk.advance(.init(sheets: [.init(width: 460, height: 332)], hasPicker: true))
      == .highlight(3, text: disk.strings["fullDiskAccess.folders"]))
  #expect(disk.advance(.init()) == .finish)
}

@MainActor @Test func diskPickerHandoff() {
  var disk = BuiltInFlow(kind: .fullDiskAccess, strings: .init())
  let choice = CGSize(width: 540, height: 320)
  #expect(disk.advance(.init(hasPicker: true, droppedInPicker: true, elapsed: 10)) == .highlight(2))
  #expect(disk.advance(.init(elapsed: 10.14)) == .highlight(2))
  #expect(disk.advance(.init(elapsed: 10.42)) == .highlight(2))
  var cancelled = disk
  var other = disk
  #expect(disk.advance(.init(sheets: [choice], elapsed: 10.5)) == .highlight(3))
  let retry = GuideAction.highlight(0, text: disk.strings["check"])
  #expect(disk.advance(.init(elapsed: 10.55)) == retry)
  #expect(other.advance(.init(sheets: [.init(width: 500, height: 320)], elapsed: 10.5)) == retry)
  #expect(cancelled.advance(.init(elapsed: 11)) == retry)
  #expect(cancelled.advance(.init(hasPicker: true, elapsed: 12)) == .highlight(1, dragApp: true))
  #expect(cancelled.advance(.init(elapsed: 12.14)) == retry)
}

@MainActor @Test func diskRetryHeight() {
  for language in GuideStrings.languages {
    let strings = GuideStrings(language: language, appName: "Example Editor")
    let flow = BuiltInFlow(kind: .fullDiskAccess, strings: strings)
    let state = PanelState()
    let view = GuideHost(rootView: Card(
      title: flow.title, steps: flow.steps, backTitle: strings["back"], style: GuideStyle(),
      dragStepIndices: flow.dragStepIndices, retryText: flow.retryText, progress: state, back: {}))
    let initial = view.fittingSize
    for action in [GuideAction.highlight(5), .highlight(4), .highlight(0, text: strings["check"])] {
      state.action = action
      view.layoutSubtreeIfNeeded()
      #expect(view.fittingSize == initial, "Unexpected resize in \(language)")
    }
  }
}
