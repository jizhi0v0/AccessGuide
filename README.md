# AccessGuide

[简体中文](README.zh-Hans.md) · [MIT](LICENSE) · Swift 6 · macOS 14+

AccessGuide places a compact, nonactivating checklist beside System Settings. It follows the window, highlights the current step, and lets people drag the running app into a system file picker. Your app keeps its own onboarding UI and permission checks.

The built-in flows target **macOS 27.3**. The library builds for macOS 14 and later. On earlier systems the built-in flows return `.unavailable`. You can provide a custom flow or keep your existing guidance.

## Try it

In a local checkout, run `swift test`, then `./build.sh` and `open AccessGuide.app`. The example uses a local ad hoc signature. You can cancel at the system confirmation prompt. No grant is required to try the guidance.

## Add to your app

In Xcode, choose **File → Add Package Dependencies**, paste this repository’s URL, and link the **AccessGuide** library product. Select the version range starting at 0.1.0 and below 0.2.0. SwiftPM projects can also use `.package(path: "../AccessGuide")` and `.product(name: "AccessGuide", package: "AccessGuide")`.

Retain one presenter in your window controller or SwiftUI model. Call it from an explicit user action after explaining why your app needs access.

```swift
import AccessGuide

@MainActor
final class Setup {
    private let guide = GuidePresenter()

    func showDiskInstructions() {
        guide.present(.fullDiskAccess) { result in
            if result == .unavailable {
                // Show your own instructions.
            }
            // Recheck access with your app's normal permission probe.
        }
    }

    func stop() { guide.dismiss() }
}
```

| Call | Use |
| --- | --- |
| `guide.present(.fullDiskAccess)` | Guide through the list, picker, folder alternative and full-access warnings. |
| `guide.present(.appManagement)` | Help the user find and enable the app in App Management. |
| `guide.present(.screenRecording)` | Show how to add the app and respond to a restart prompt. |
| `guide.presentAppControl(for: "Example Editor")` | Guide toward choosing a specific app. The name is a label. macOS and the user determine the actual scope. |
| `guide.present(.deviceControl)` | Explain system-wide control. Use only when per-app control is insufficient. |

The two control entry points call the Accessibility trust prompt API on macOS 27.3+. Full Disk Access and App Management do not require this prompt. AccessGuide never enters credentials, clicks confirmation buttons, reads window titles or takes screenshots. The drag source is always the running app, even if you override its display name.

## Customize

```swift
import AccessGuide
import SwiftUI

@MainActor
func makeGuide() -> GuidePresenter {
    GuidePresenter(
        strings: GuideStrings(language: "en", overrides: [
            "screenRecording.2": "Drag {app} into the open file list."
        ]),
        style: GuideStyle(accent: .indigo, width: 310)
    )
}
```

The default language follows the user’s preferences. English, Simplified Chinese, Traditional Chinese, Japanese, Korean, French, German and Spanish are included. Pass a language tag for an in-app language choice. Overrides use plain text. Preserve `{app}` for the requesting app and `{target}` for the controlled app. To contribute another translation, copy [the English table](Sources/AccessGuide/Resources/en.lproj/Localizable.strings), register its language in `GuideStrings.languages` and the demo’s `build.sh`, then run the tests.

## Define another flow

For custom flows, declare the zero-based rows that can return `dragApp: true`. For example, `var dragStepIndices: Set<Int> { [1] }` reserves space on the second row so the icon fades in without moving the text. The default is an empty set. Undeclared rows can still show the icon, but the text may reflow.

```swift
import AccessGuide
import AppKit

@MainActor
struct PreferencesTour: GuideFlow {
    let title = "Preferences"
    let steps = ["Open your app’s preferences.", "Review the sheet and close it."]
    var targetBundleIdentifier: String? { Bundle.main.bundleIdentifier }
    let openPreferences: () -> Void
    var sawSheet = false

    func open() -> Bool {
        openPreferences()
        return true
    }

    mutating func update(_ snapshot: GuideSnapshot) -> GuideAction {
        if !snapshot.sheets.isEmpty {
            sawSheet = true
            return .highlight(1)
        }
        return sawSheet ? .finish : .highlight(0)
    }
}
```

Call `guide.present(flow: PreferencesTour(openPreferences: showPreferences))` with your window-opening function. Supply a fresh value for each run and keep its steps stable. Your flow may also read state from your own model. Updates run on the main actor, so keep them short. The default target is System Settings. Custom targets work best with a single visible main window. Row indices start at zero. Use `.highlight(index, text: message, dragApp: true)` only for pickers that accept the host app.

## Lifecycle and limits

- Starting another guide on the same presenter ends the previous one with `.replaced`. The back button and `dismiss()` report `.dismissed`. Other results are `.targetClosed`, `.unavailable`, and `.finished`. Dismiss when the owner closes. Avoid retaining the owner in the completion closure.
- **No result proves that access was granted.** Some flows remain visible until you dismiss them. Check your own status when the app becomes active or when your existing permission observer fires.
- Step detection uses public window metadata, including process, layer, frame and timing. It cannot identify the current pane, selected file or warning text. Switching panes, changing display settings, or a new OS layout can produce incorrect highlights. Return to the indicated pane or restart the guide. Always verify the app and scope in the system prompt.
- Tested on an English macOS 27.3 RC virtual machine through the authentication stage. Final grants and the recording restart prompt were not verified. Translations are guidance and may differ from Apple’s exact wording.
