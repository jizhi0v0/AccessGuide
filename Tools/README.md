# macOS 27.3 RC walkthrough regression checks

Run `swift test` on macOS. The fixtures in `Tests/AccessGuideTests/Walkthrough.swift` describe window observations separately from the production reducer. They use a virtual clock. When adding or removing a row, update the route, its parent after Cancel and any special cases. Exercise each prefix again from a fresh session. A new permission or a row count mismatch fails the suite. Check the wording manually if two rows change places.

| Route | Forward sequence | Expected return |
| --- | --- | --- |
| Device control | List → menu → choice → warnings → authentication | Cancelling authentication can reveal the warnings. Closing all sheets returns to the list. |
| Selected apps | List → picker → choice → targets → authentication | The inner picker returns to targets. Never offer the host as the target. |
| Full disk | List → picker → selection → choice → warnings → authentication | Cancel at authentication reveals warnings if still open. Cancel at selection, choice or warnings returns to the list. Choosing folders stays on row 4 until Done. |
| App management | List → picker → selection → authentication | After all sheets close, return to the list unless a restart notice was seen. |
| Screen recording | List → picker → selection → restart notice | Closing the notice finishes. Also check authentication before the picker and after selection. |

Back dismisses the guide at any row. It cannot close another app's sheet. An initial password prompt belongs to row 1. Cancelling it must leave the list usable. A restart notice has no Cancel button. Closing it must not flash row 1, and does not establish that permission was granted.

## Render the card

The following uses the SwiftPM debug products on the macOS 27.3 RC test setup. Run from the package root in a graphical login session.

```sh
swift test
bin=$(swift build --show-bin-path)
swiftc -parse-as-library -I "$bin" -L "$bin" -lAccessGuide \
  Tests/AccessGuideTests/Walkthrough.swift Tools/Replay.swift -o "$bin/Replay"
"$bin/Replay"
```

The replay renders the library's AppKit panel with synthetic input. It does not open Settings. Keep the resource bundle beside Replay if copying it to a VM. The traces are ordered by route and prefix. A held row can appear twice as dragging turns off. Simulated time and playback time differ. Test real window detection, credential dialogs and restart behavior separately in the VM.

For a local 2× capture, install NumPy and OpenCV in a separate Python environment. Supply the x coordinate in pixels of each badge column shown in the video. For example, for a column at pixel 512, run `python3 Tools/check_badges.py capture.mov 512`. Exit 1 flags candidate frames for inspection. Exit 2 indicates no samples or invalid input. The check measures the white digit against a detected circle. It can miss clipped, dark or faded circles. Confirm every expected step appeared and inspect the transitions visually. Keep captures private.

Allow opacity changes, a single move to clear a picker and resizing below the top edge when text wraps. Flag a digit leaving its circle, transient earlier highlights, text overlap, a second corrective move or a covered system button. When no side of the occupied area can fit the panel, check the actual controls manually.
