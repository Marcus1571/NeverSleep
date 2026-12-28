# Changelog

All notable changes. Format: Keep a Changelog-ish, versioned per the release sequence in `USER.md`.

## [0.15.4] — 2026-12-28: tooltip re-installs only on a real size change

Version bump: patch (bug fix). Bundle version (`Scripts/make-app.sh`) 0.15.3 → 0.15.4 (build 1503 → 1504).

**Fixed**
- `Sources/NeverSleep/StatusItemTooltip.swift` — the frame-change observer re-installed the tooltip rect on *every* `frameDidChange` notification. DiskLED-plus swaps its icon image on every LED change (up to 33 Hz), which posts frame notifications with unchanged bounds, and each re-install took the hovered tooltip down: measured live on 0.12.3, the tooltip showed at 2.5 s and was gone at 4 s while the pointer rested on the icon. It now re-installs only when the bounds really change (`installedRect`). Self-test extended to 9 checks (unchanged bounds keep a shown tooltip; a real size change re-installs), all pass. Live (local build): the tooltip stays up 3/3 rests on the icon, and a brief pass over the icon leaves nothing on screen. A pointer at y = 0/1 shows no tooltip, the same as the previous plain-`toolTip` build (the icon starts at y = 3). NeverSleep changes its icon only on state changes, so it was barely affected; the file stays identical to diskled-plus's copy.

## [0.15.3] — 2026-12-28: owner-drawn status tooltip (syrtis port)

Version bump: patch (bug fix). Bundle version (`Scripts/make-app.sh`) 0.15.2 → 0.15.3 (build 1502 → 1503).

**Fixed (follow-up to 0.15.2: the measured fix replaces the watchdog)**
- `Sources/NeverSleep/StatusItemTooltip.swift` (new) — port of syrtis's `StatusItemTooltip` (github.com/Nanako0129/syrtis PR #641, MIT, credit in the file header). The stuck tooltip is a known **macOS 27 AppKit regression** across many apps (Apple Developer Forums threads 856187 / 836113): AppKit shows a pending tooltip wherever the pointer went, without checking it is still over the view, and never removes it when the exit event is missing. The tooltip is now an owner-drawn tooltip rect (`addToolTip(_:owner:userData:)`): its text is asked for at display time and is `""` (nothing shown) once the pointer has left; while it is up, a 0.25 s timer removes it as soon as the pointer leaves the status item's window. syrtis measured 10/10 stranded with plain `toolTip`, 0/10 with this. Syrtis's own self-test (7 checks) passes against the adapted file.
- `Sources/NeverSleep/StatusBarController.swift` — uses `StatusItemTooltip` instead of `button.toolTip`; the 0.15.2 watchdog (`startTooltipWatchdog`) is removed. It had a flaw: `NSRect.contains` treats a pointer pressed against the top screen edge as outside the icon, so it could hide a legitimate tooltip there (`NSMouseInRect` in the port handles it).

## [0.15.2] — 2026-12-28: stuck tooltips go away by themselves

Version bump: patch (bug fix). Bundle version (`Scripts/make-app.sh`) 0.15.1 → 0.15.2 (build 1501 → 1502).

**Fixed (operator report: the Zz icon's tooltip stays on screen and never goes away)**
- `Sources/NeverSleep/StatusBarController.swift` — **stuck-tooltip watchdog** (`startTooltipWatchdog`, 1 s timer, started in `init`): when the status icon moves away under a still cursor (dotbar pushing or seating icons, a neighbour such as UsageBar changing width), macOS 27 never tells the app the mouse left, and AppKit's tooltip window (`NSToolTipPanel`) stays up indefinitely. Measured live before the fix: a 245×35 tooltip window at tooltip level, owned by NeverSleep, far from its icon. The watchdog hides our visible tooltip panels whenever the cursor is over none of our windows (the status item's own `NSStatusBarWindow` is one of `NSApp.windows`, verified; the About/Preferences windows count too, so their tooltips are untouched while hovered). The private class is matched by name; if Apple renames it the watchdog goes quiet.

## [0.15.1] — 2026-11-27: no more admin prompt at boot (slow helper ≠ missing helper)

Version bump: patch (bug fix). Bundle version (`Scripts/make-app.sh`) 0.15.0 → 0.15.1 (build 1500 → 1501).

**Fixed (operator report: "every now and then at boot I keep having to authorize this")**
- `Sources/NeverSleepCore/PrivilegedHelper.swift` — before: `transact` used one 3 s timeout for every socket op and returned nil on any failure, and nil was mapped to `.notInstalled`. Right after boot the daemon's first `pmset` takes 9–11 s (helper log: `took=10889ms` 2026-11-27, `11697ms` 11-16, `8967ms` 11-23), so the app decided the helper was gone. Now `transact` returns `Result<String, CommandError>`: connect or send failure → `.notInstalled`; connected but no reply in time → new `.timedOut`. `PING` keeps a 3 s reply timeout, `SET` waits 30 s (send timeout stays 3 s).
- `Sources/NeverSleepCore/SleepController.swift` — `pmset` handles `.timedOut` without reinstalling (logs it and returns `.refused("helper timed out")`; the 1 s poll reflects the live state, and the write usually lands anyway). The mid-session reinstall now runs only when nothing is listening on the socket. Before: every post-boot slow write ran the reinstall, which is the "Allow administrator access for a script started by NeverSleep" dialog, even though the write had already succeeded (`verified=true`).
- Side effect: the menu-bar icon can stay unresponsive for those ~10 s right after boot (the call is synchronous on the main thread).

## [0.15.0] — 2026-11-17: About page redesigned to the card style (heat-warning design language)

Version bump: minor (UI redesign). Bundle version (`Scripts/make-app.sh`) 0.14.0 → 0.15.0 (build 1400 → 1500).

**Behavior change (UI redesign — applies the 0.14.0 heat-warning panel's approved design language to the About page)**
- `Sources/NeverSleep/AboutView.swift` — fully rewritten: the flat centered stack is now the **icon header** (Zz at 52 pt + name + "Version x (build y)") over **three cards** in the heat-panel pattern (soft `Color.primary.opacity(0.03)` rounded background, badge + bold title header per card):
  - **Support NeverSleep** (♥ blue): the PayPal QR, the three tier buttons (☕ €1 / 🍔 €5 / 🍣 €10), the generic link and the caption;
  - **Report a Bug** (🐞 orange): the tappable Issues link;
  - **License & code** (📄 gray): © line, the MIT / GPL-2.0 split, the repo link.
  The tagline ("Successor to NoSleep…") stays as the footer under a divider. All content unchanged; only the presentation moved to the card style. The About window keeps its content-size-following open path (`fittingSize` at open, like the heat panel).

## [0.14.0] — 2026-11-17: heat warning rebuilt as the card panel (operator-approved design)

Version bump: minor (redesigned feature surface). Bundle version (`Scripts/make-app.sh`) 0.13.0 → 0.14.0 (build 1300 → 1400).

**Behavior change (UI redesign — replaces 0.13.0's plain NSAlert; same one-time logic)**
- `Sources/NeverSleep/HeatWarningPanel.swift` (new) — the first-activation heat warning is now a **custom modal panel** with the operator-approved design: Zz icon header ("Keeping the Mac awake with the lid closed" + "placement and heat matter" intro) and **three illustrated cards** — **No enclosed spaces** (bag symbol, ⚠ badge), **Airflow matters** (laptop + wind), **Heat & performance** (laptop + fan + battery) — SF Symbol approximations of the mockup line art (exact art would need image assets), a **"Don't show again"** checkbox and **Cancel / Keep awake** buttons (button names changed from 0.13.0's "Not now / Keep the Mac awake" per the operator). Behavior unchanged: shown modally before the first activation, "Don't show again" sets `heatWarningShown`, "Cancel" aborts. `AppDelegate.handleToggle` calls `HeatWarningPanel.run()` instead of building the NSAlert; wording stays research-backed (findings.md §16).
- Implementation: AppKit window (`NSApp.runModal(for:)` modal session, traffic lights hidden, frameless card look) + SwiftUI content; `NSApp.stopModal()` from the button closures.

## [0.13.0] — 2026-11-17: one-time heat warning on first activation + research-backed wording

Version bump: minor (new feature). Bundle version (`Scripts/make-app.sh`) 0.12.3 → 0.13.0 (build 1203 → 1300).

**Behavior change (new feature — friend's suggestion; research first, then phrasing + design, mockup-approved flow)**
- **One-time heat warning before the first activation** (`AppDelegate.handleToggle`): the first ON — from any gesture (double-click, keyboard shortcut, menu) — shows a warning-style `NSAlert` ("Keeping the Mac awake with the lid closed") with the research-backed risk phrasing (findings.md §16: the Mac protects itself by slowing down; the one real hazard is bags/enclosed spaces; hard surfaces; battery wear from sustained heat — never the false "this could break your Mac" claim), a native **"Don't show again"** suppression button (`showsSuppressionButton`, defaults key `heatWarningShown` via `SettingsStore`), and buttons **"Keep the Mac awake" / "Not now"** — "Not now" cancels the activation. The warning fires only on explicit user ON paths; preference enforcement at launch is untouched.
- `PreferencesView.swift` — the cooling footnote upgraded to the same research-backed wording with a **⚠️ icon** ("Closed lid = less cooling. The Mac protects itself by slowing down — nothing breaks. But: never carry or store it awake in a bag or enclosed space…").
- Research trail: `findings.md` §16 (Apple temperature/safety/battery pages + clamshell guides; verdict: never frame it as "could break your Mac").

## [0.12.3] — 2026-11-17: Preferences window sizes to its content (no more truncation)

Version bump: patch. Bundle version (`Scripts/make-app.sh`) 0.12.2 → 0.12.3 (build 1202 → 1203).

**Fixed (operator report: the cooling warning truncated)**
- `AppDelegate.swift` (openPreferences) — the window had a **fixed content size (480×340)** set before the keyboard-shortcut section existed; the taller content was clipped at the tail (the cooling warning truncated mid-sentence) and the long headline truncated horizontally. Now: the window follows its content — `NSHostingController.sizingOptions = [.preferredContentSize]` (macOS 13+, window resize-mask added) with a `fittingSize` fallback for macOS 11–12.
- `PreferencesView.swift` — the headline and the cooling caption get `fixedSize(horizontal: false, vertical: true)` (the 0.7.1 lesson: NSHostingController's size pass proposes widths that make long texts truncate instead of wrap).
- E2E live: verified in both states — no conflict warning (window fits) and a conflicting combo set (orange warning visible, nothing truncated). Recorded in `docs/img/preferences-recorder.png`.

## [0.12.2] — 2026-11-16: Clear button next to the shortcut recorder

Version bump: patch. Bundle version (`Scripts/make-app.sh`) 0.12.1 → 0.12.2 (build 1201 → 1202).

**Fixed (operator report: the recorder's ✕ did nothing)**
- `Sources/NeverSleep/PreferencesView.swift` — a **⌫ Clear button** next to the recorder, calling the package's public removal API (`KeyboardShortcuts.setShortcut(nil, for:)` — unregister + storage removal + the change notification the recorder observes). Why: the recorder's embedded ✕ (the search-field cancel cell) is unreliable on macOS 27 — verified via AX that the removal path itself works (`setShortcut(nil)` through the package's ✕ removed the stored shortcut and unregistered the hotkey), while clicks on the glyph did not land (its hit area sits offset from the drawn glyph; clicks at the visual center did nothing). The Clear button always works.

## [0.12.1] — 2026-11-16: hotfix — SPM resource bundle missing from the packaged app (Preferences crash)

Version bump: patch. Bundle version (`Scripts/make-app.sh`) 0.12.0 → 0.12.1 (build 1200 → 1201).

**Fixed (0.12.0's DMG crashed on first Preferences open)**
- `Scripts/make-app.sh` now copies the **SPM resource bundles** from `.build/release/` into `Contents/Resources/`. 0.12.0 shipped the bare binary only: KeyboardShortcuts' Recorder loads localized strings via `Bundle.module`, whose accessor static-asserts (EXC_BREAKPOINT, `_assertionFailure`) when the bundle is absent — reported by the operator live: clicking **⚙️ Preferences…** crashed the app (`NeverSleep-2026-11-16-211801.ips`, stack `RecorderCocoa.init → String.localized → NSBundle.module`). The bundle is `KeyboardShortcuts_KeyboardShortcuts.bundle` (named after the package); a loop copies any `*.bundle`, so future resource-carrying dependencies are covered too. **E2E verified live:** Preferences opened without crashing, the recorder reads the persisted ⌃⌥D (clear button present), app alive after open.

## [0.12.0] — 2026-11-16: keyboard shortcut recorder in Preferences (global toggle combo)

Version bump: minor (new feature). Bundle version (`Scripts/make-app.sh`) 0.11.1 → 0.12.0 (build 1101 → 1200).

**Behavior change (new feature — feasibility answer discussed with the operator first)**
- **Global keyboard toggle**: Preferences gains a **shortcut recorder field** (the standard "black field": click, press the combo) — press the recorded combo anywhere and NeverSleep toggles lid-closed suppression, exactly like the double-click (both gestures coexist; the combo works even when another app is frontmost).
- Implementation: the **KeyboardShortcuts** SPM package (sindresorhus, v2.4.0 — the professional recorder used by many shipped Mac apps): `Package.swift` (+dependency/product), `Sources/NeverSleep/ShortcutConflicts.swift` (new), `AppDelegate.swift` (+`shortcutChangeObserver`, hotkey wiring, warning recompute), `PreferencesView.swift` (recorder + hint/warning), `SettingsStore.swift` (+`shortcutWarning` published).
- **Conflict warning (curated, honest scope)**: macOS has no API to enumerate other apps' registered global hotkeys and registration does not fail when two apps share one — a guaranteed "not free" warning is impossible. The field shows an orange warning for the dangerous picks: ⌘/⌃Space (Spotlight / input source), ⌘⌥Esc (Force Quit), ⌘⇧3/4/5 (screenshots), and plain **⌘-letter** combos (a global hotkey consumes the keypress, shadowing the frontmost app's own ⌘-shortcut everywhere — the caption recommends adding ⌥ or ⌃). Hint text states the honest residual: if pressing the combo also triggers something else, pick another.
- Compile notes: KeyboardShortcuts 2.4.0's API is `getShortcut(for:)` / `onKeyUp(for:)` / `onKeyDown(for:)`; its change notification `.shortcutByNameDidChange` is **internal** — observed via the literal `Notification.Name("KeyboardShortcuts_shortcutByNameDidChange")` (pinned to the dependency version); `Shortcut.carbonKeyCode`/`carbonModifiers` are `Int`, `Key` has `.rawValue`, and the shortcut persists in defaults as a JSON string under `KeyboardShortcuts_toggleSuppression` (used for the E2E test).

## [0.11.1] — 2026-11-16: hourly heartbeat in the log (diagnostic for silent deaths)

Version bump: patch. Bundle version (`Scripts/make-app.sh`) 0.11.0 → 0.11.1 (build 1100 → 1101).

**Added (no behavior change)**
- `Sources/NeverSleep/AppDelegate.swift` — an hourly **heartbeat log line** ("heartbeat: alive (pid …, system uptime …)"). Motivation: the operator reported NeverSleep "gone" on 2026-11-16 — the 0.11.0 instance launched 15:13 died somewhere before ~20:02 **without any trace** (no crash report in DiagnosticReports, no jetsam event, no launchd exit record, and a clean quit always logs "terminated, baseline restored" — this death logged nothing), i.e. a force-quit/SIGKILL-class death. The heartbeat bounds the next such death to ±1 h instead of a multi-hour blind spot. The current instance is healthy (relaunched by the operator, adopted its own leftover, suppression ON).

## [0.11.0] — 2026-11-16: tiered donation buttons on the About page (☕ €1 / 🍔 €5 / 🍣 €10)

Version bump: minor (new feature). Bundle version (`Scripts/make-app.sh`) 0.10.0 → 0.11.0 (build 1000 → 1100).

**Behavior change (new feature — design approved via light/dark mockup; icons picked by the operator)**
- `Sources/NeverSleep/AboutView.swift` — the donation block gains **three tier buttons** between the `paypal.me` link and the caption: ☕ **€1** (coffee) · 🍔 **€5** (burger) · 🍣 **€10** (sushi night). Each is a `Link` opening PayPal.me **with the amount prefilled**: `https://paypal.me/marcodalmoro/1eur`, `/5eur`, `/10eur` — the documented PayPal.Me format is `paypal.me/<user>/<amount><currency>` (the lowercase `eur` suffix pins the currency; verified against PayPal's FAQ before implementing). Pill styling: white emoji + amount on a PayPal-blue rounded rectangle (`RoundedRectangle` 9pt), full-width thirds in an `HStack`, accessibility labels "Donate €N via PayPal". QR and the generic link stay (camera-first remains the primary path). Caption reworded: "Scan the code, tap the link, or pick a coffee — a coffee (€1), a burger (€5), a sushi night (€10). Thank you!"

## [0.10.0] — 2026-11-15: double-click is the primary gesture — always on, setting removed

Version bump: minor (primary interaction change). Bundle version (`Scripts/make-app.sh`) 0.9.1 → 0.10.0 (build 901 → 1000).

**Behavior change (operator decision, same day as 0.9.1):** "why do we even activate that in the settings — it is just a double click on the top bar icon". The double-click gesture is now **always on** and the Preferences toggle is gone:
- `Sources/NeverSleep/StatusBarController.swift` — the menu is **always detached**; gestures: **double-click = toggle** (timing-based pair detection, unchanged from 0.9.1), **right-click/⌃-click = open menu**, left single click = no-op. The icon tooltip now teaches the gestures ("double-click to toggle · right-click for menu").
- `Sources/NeverSleepCore/SettingsStore.swift` — `doubleClickActivate` removed (property, key, init read); `Sources/NeverSleep/PreferencesView.swift` — toggle + caption removed.
- Users upgrading from ≤ 0.9.x with the mode off: their double-click starts working without any action; users who had it on lose nothing. The stray `doubleClickActivate` default key in old plists stays as unread cruft (same pattern as `ownsActiveSuppression`, 0.4.2).
- The menu (status header + action-titled toggle) is unchanged and remains the way to reach About/Preferences/Quit — via right-click/⌃-click now.

## [0.9.1] — 2026-11-15: double-click detection is timing-based (hotfix, same day)

Version bump: patch. Bundle version (`Scripts/make-app.sh`) 0.9.0 → 0.9.1 (build 800 → 901).

**Bug fix (0.9.0's double-click could never fire)**
- `Sources/NeverSleep/StatusBarController.swift` — double-click activation now detects a pair **timing-based**: two actions within `NSEvent.doubleClickInterval` = a double (`lastIconClick` timestamp in the controller; a right-click/⌃-click menu open resets the pair). Why: `NSEvent.clickCount` is unreliable for status-item button actions — verified live with a CGEvent harness, **both mouseUps of a pair reported `cc=1`**, so 0.9.0's `clickCount >= 2` check could never pass. **E2E verified live on the operator's Mac (double-click mode on):** double-click toggled suppression 1 → 0 (log `user toggle: on=false`, `SleepDisabled 0`), single click = no-op (no toggle logged), right-click opened the menu reading the new OFF state (`○ Normal macOS sleep` / `Keep awake when lid closes — click to turn ON`). Defaults restored after the test (`doubleClickActivate` off, `suppressOnAC` on → relaunch re-armed suppression).
- Test-lesson for the log: a first verification round silently tested a **ghost instance** — a previous app process survived an `osascript quit` (AppleEvent timeout) alongside the fresh one, each holding its own status item; `pgrep -x NeverSleep` showed 2. Always `pkill -x` and confirm a single instance before click-verifying anything menu-bar related.

## [0.9.0] — 2026-11-15: menu redesign + double-click activation (NoSleep parity #5)

Version bump: minor (real new feature + UI redesign). Bundle version (`Scripts/make-app.sh`) 0.8.0 → 0.9.0 (build 800 → 900). Numbered 0.9.0 because 0.8.0 (Report a Bug) shipped earlier the same day from a concurrent session.

**Behavior change (new feature, UI redesign — approved via light/dark mockup of both states)**
- `Sources/NeverSleep/StatusBarController.swift` — the menu is redesigned around the one function this app has: a color-coded **status header** at the top (`● Keeping the Mac awake` green, `○ Normal macOS sleep` gray, `● Sleep suppressed outside NeverSleep` orange in external mode) with a small subtitle line, then **the toggle as the loudest item** — bold title titled as the action with a hint suffix (`Restore normal sleep — click to turn OFF` / `Keep awake when lid closes — click to turn ON`), so a non-technical user reads one line and knows exactly what to click (the operator's cousin could not, in the old menu). About is demoted from the macOS-conventional first slot into the lower cluster — deliberate: the top belongs to the state + the toggle. All attributed `NSMenuItem` titles (bold/colored — native AppKit, no hacks).
- **Double click (NoSleep parity #5, the NoSleep way — as a mode):** Preferences gains **"Use double click to activate"** (`SettingsStore.doubleClickActivate`, persisted). When ON, the menu **detaches** from the status item (a double-click's first press must not open the menu — that is why NoSleep shipped this as a mode too), a left double-click toggles directly via the button action's `clickCount`, and right-click/⌃-click opens the menu through `NSStatusItem.popUpMenu(_ menu: NSMenu)` (Preferences/Quit stay reachable). When OFF (default), nothing changes: AppKit auto-opens the menu on click as before. The toggle is live — flipping it in Preferences re-renders the menu (rebuild runs on the published change).
- `Sources/NeverSleepCore/SettingsStore.swift` (+`doubleClickActivate`) and `Sources/NeverSleep/PreferencesView.swift` (toggle + conditional caption).
- Compile lessons: `NSStatusItem.popUpMenu(_:)` takes an **`NSMenu`**, not a rect; AppKit's `NSFont` has no UIKit-style `.withWeight` (plain `boldSystemFont(ofSize:)` chosen); there is **no `+` operator for `NSAttributedString`** in this toolchain (small `joined(_:)` variadic builder added).

## [0.8.0] — 2026-11-14: Report a Bug (menu + About) and PayPal URL lowercased

Version bump: minor (new menu item + About section). Bundle version 0.7.1 → 0.8.0 (build 701 → 800). Ported from diskled-plus 0.10.x, which introduced the same design the same day.

### Added
- **"Report a Bug…" menu item** — SF Symbol `ladybug.fill` (template image, 13 pt), placed between "Launch at login" and Quit (the same last-before-Quit placement as diskled-plus); opens
  `https://github.com/Marcus1571/NeverSleep/issues` in the default browser.
  - `Sources/NeverSleep/StatusBarController.swift` — new item + `reportBug(_:)` action (`NSWorkspace.shared.open`), no closure plumbing needed.
- **"Report a Bug" section on the About page** — under the repo link, before
  the tagline: ladybug + "Report a Bug" (semibold subheadline) and a tappable
  SwiftUI `Link` to the Issues page. Same visual language as the Support
  block above it.
  - `Sources/NeverSleep/AboutView.swift`.

### Changed
- **PayPal URL lowercased**: `https://paypal.me/MarcoDalmoro` →
  `https://paypal.me/marcodalmoro`, per the operator.
  - `Sources/NeverSleep/AboutView.swift` — link text + destination.
  - `assets/paypal-qr.png` — regenerated by `Scripts/make-qr.swift`;
    self-verified payload is now the lowercase URL.
  - `Scripts/make-qr.swift` — default payload updated to match.

**E2E verified live (2026-11-14):** graceful quit of the running 0.7.1
restored `SleepDisabled 0` and removed the ownership marker; the 0.8.0 build
installed to /Applications and relaunched re-armed suppression from the saved
preference (`SleepDisabled 1`, marker recreated). AX menu dump shows
"Report a Bug…" before Quit; About window captured with the new section and
lowercase link (`screenshots/about-bug-report-0.8.0-verify.png`).

## [0.7.1] — 2026-11-14: About-page caption wraps instead of truncating

Version bump: patch (visual fix on 0.7.0's new About block). Bundle version (`Scripts/make-app.sh`) 0.7.0 → 0.7.1 (build 700 → 701).

**Bug fix (no functional change)**
- `Sources/NeverSleep/AboutView.swift` — the donation caption ("Point your phone's camera at the code — or tap the link.") rendered on one truncated line ("…or tap t…") in the live capture of the 0.7.0 About window, while every other text in the window wrapped normally. Fix: `fixedSize(horizontal: false, vertical: true)` on the caption — SwiftUI keeps it at its ideal single-line width when the proposal comes through the NSHostingController fitting-size pass; this forces wrapping at the window's content width. Verified in the re-captured live window (v0.7.1): caption wraps to two lines, centered.

**Also this session:** a 0.7.0 notarization retry lesson — `Scripts/make-dmg.sh` invoked **without the identity argument** produced an ad-hoc-signed app and Apple's notary rejected it (status Invalid — Sparkle's Updater.app and the main binary "not signed with a valid Developer ID certificate"), while `notarytool submit --wait` still **exited 0 on the Invalid status**, letting the script sail into `stapler`, which failed with "Record not found" (Error 65). Root cause was the caller, not the script: rerun with `make-dmg.sh 0.7.0 "Developer ID"` and notarization + stapling succeeded first try. Worth remembering: on a `stapler "Record not found"`, check the notary log (`xcrun notarytool log <id>`) before touching anything — and always pass the identity explicitly.

## [0.7.0] — 2026-11-14: PayPal donation on the About page + preference re-enforcement (the "was not active this morning" fix)

Version bump: minor (real new feature + real bug fix). Bundle version (`Scripts/make-app.sh`) 0.6.0 → 0.7.0 (build 600 → 700).

**Behavior change (new feature)**
- `Sources/NeverSleep/AboutView.swift` + `assets/paypal-qr.png` (new) + `Scripts/make-app.sh` + `Scripts/make-qr.swift` (new) — the About page gains a donation block between the version line and the copyright: an 88×88 PayPal QR, "Support NeverSleep", a `paypal.me/MarcoDalmoro` link (phones can't scan their own screen), and a caption. Degrades to text-only when the PNG is absent (bare `swift run`). Licensing verdict in `findings.md` §14: GPL-2.0 art inheritance does not block a donation button (NoSleep itself shipped a `PayPalButton/`). The QR is deliberately a neutral locally-generated code, not PayPal's branded artwork: `Scripts/make-qr.swift` generates `assets/paypal-qr.png` with CoreImage and **self-verifies** by decoding its own output back (payload must round-trip exactly; regenerate only if the handle changes); `make-app.sh` copies it into `Contents/Resources`. Layout approved by the operator via a light/dark HTML mockup before implementation.

**Bug fix (behavior change: the saved preference now governs continuously)**
- `Sources/NeverSleep/AppDelegate.swift` + `Sources/NeverSleepCore/SettingsStore.swift` — operator report 2026-11-14: "this morning NeverSleep was not active". Log-verified from `~/Library/Logs/NeverSleep.log`: suppression was ON at the 18:27 clean shutdown; the app's quit-restore restored `SleepDisabled=0` by design; the 19:26 relaunch started **inactive** because the "re-arms at launch" half of KB feature 10 was designed but never implemented — `applicationDidFinishLaunching` only reconciled unclean-death leftovers. (Also: the relaunch was on battery, where the AC-only preference legitimately would not apply — so the re-arm must follow power-source changes, not just launch.) Fix: new `AppDelegate.enforcePreference()` drives the live pmset state toward the saved per-source preference for the current power source **at launch and on every power-source change** (inside the 1 s poll); skipped on an externally suppressed machine (read-only gate — not ours to touch); failures log without alerting (automatic actions never block on a dialog). The menu toggle now **syncs the saved per-source preference** (`SettingsStore.setTarget`) so the Preferences checkbox and the menu are one state (NoSleep semantics) — previously the menu toggle wrote pmset without touching the preference, so a manual ON was invisible to any re-arm. Documented edges in `KB.md`: a manual `neversleepctl` set survives only until the next power-source change or relaunch; Preferences-checkbox changes apply at the next launch or source change, not instantly.
- `KB.md` — feature 10 marked implemented (0.7.0); "Semantics that matter" documents the enforcement rules.

**Docs-only, same release window** — `findings.md` §14 licensing verdict (committed `e7c0917`).

## [0.6.0] — 2026-11-11: About NeverSleep mini page

Version bump: minor (real new feature). Bundle version (`Scripts/make-app.sh`) 0.5.0 → 0.6.0 (build 500 → 600).

**Behavior change (new feature)**
- `Sources/NeverSleep/AboutView.swift` (new) + `Sources/NeverSleep/AppDelegate.swift` + `Sources/NeverSleep/StatusBarController.swift` — "About NeverSleep" as the first menu item (macOS convention), opening a small About window (single reused instance, titlebar-hidden "mini page"): app icon, name, "Version X (build Y)", "© 2026 Marcus1571" (the operator's public identity), the license line — **MIT (code) · GPL-2.0 (derived menu-bar art)**, kept separate per the art provenance rules — and a clickable link to `github.com/Marcus1571/NeverSleep`. Initial keyboard focus cleared on open so the link is not focus-ringed on first show. Verified live: AX-clicked the menu item and captured the rendered window.
- `KB.md` housekeeping in the same change: poll interval wording 5 s → 1 s (stale since 0.5.0); "SwiftUI only for the Preferences window" → Preferences **and** About windows.

## [0.5.0] — 2026-11-11: lid-close display blanking (the "minus the screen" half of the contract)

Version bump: minor (real new feature). Bundle version (`Scripts/make-app.sh`) 0.4.2 → 0.5.0 (build 402 → 500).

**Behavior change (new feature)**
- `Sources/NeverSleepCore/DisplayControl.swift` (new) + `Sources/NeverSleepCore/PowerSourceMonitor.swift` + `Sources/NeverSleep/AppDelegate.swift` — with suppression active and **no external display attached**, a closed lid now blanks the panel (`pmset displaysleepnow`, unprivileged — verified exit 0 as console user) and an opened lid wakes it (`caffeinate -u -t 2`). Rationale (operator report, 2026-11-11): with `disablesleep` on, macOS 27 does NOT turn the display off on lid close — the "exactly like an open lid, minus the screen" half of the contract silently didn't hold. Display sleep is the display-idle path: apps, audio (BT headphones unaffected), network keep running untouched; no sleep, no logout, no session lock. Detection is IOKit registry reads in the 1 s poll (tightened from 5 s so lid-open wake feels instant): lid = IOPMrootDomain `AppleClamshellState` (verified live; AppleSmartBattery has no clamshell keys on macOS 27 — findings §13), external = AppleDisplayConnectionManager `ConnectionMapping` `role = DCPEXT` (verified live with a DELL P3424WEB attached; `CGDisplayIsBuiltin` distrusted after inconsistent reporting). Hard rule: external attached → displays never touched (clamshell working mode). Unknown lid (desktops) → never blank.
- `Sources/neversleepctl/main.swift` — `status` now also prints lid state and external-display presence (operator debugging).
- Poll interval 5 s → 1 s (`AppDelegate.schedulePowerSourcePolling`).

## [0.4.2] — 2026-11-11: ownership marker on a fixed file (v0.4.1's marker never crossed processes)

Version bump: patch (fix of 0.4.1's marker storage). Bundle version (`Scripts/make-app.sh`) 0.4.1 → 0.4.2 (build 401 → 402).

**Bug fix (behavior change: the leftover-adopted path actually triggers now)**
- `Sources/NeverSleepCore/SleepController.swift` — the ownership marker moved from a UserDefaults suite to a fixed file (`~/Library/Application Support/NeverSleep/owns-suppression`). v0.4.1 shipped the marker as a shared defaults suite (`app.legba.neversleep`), which is **not actually shared**: the bare `neversleepctl`'s suite write lands in `~/Library/Preferences/app.legba.neversleep.plist` and is invisible to the bundled app's suite read of the same name (verified live: in the bundled process, suite read = false while standard read and a raw plist read of the same file = true — a suite named like the app's own bundle id resolves differently between bundled and bare processes). Net effect: the 0.4.1 adopt-own-leftover feature never fired for leftovers created via the ctl, and adoption for app-created leftovers was luck. Both processes resolve `$HOME` identically, so one fixed file is the shared channel. The abandoned `ownsActiveSuppression` defaults key stays as unread cruft in the plist. Verified E2E live after the change: ctl suppress → relaunch adopts (baseline forced 0) → graceful quit restores 0 and removes the marker; suppression without a marker still gates read-only.

## [0.4.1] — 2026-11-11: recover from NeverSleep's own leftover suppression after an unclean death

Version bump: patch (five bug fixes, no new capability). Bundle version (`Scripts/make-app.sh`) 0.4.0 → 0.4.1 (build 400 → 401).

**Post-release correction:** the ownership marker in this release used a UserDefaults suite, which turned out not to be shared between the bundled app and the bare ctl (adoption never triggered from a ctl-created leftover) — fixed in 0.4.2. Everything else below is unaffected.

**Incident (2026-11-11):** the Mac rebooted at ~09:00 while suppression was active; the app died without its quit-restore and `SleepDisabled 1` survived the reboot. On relaunch the startup gate captured the leftover as a baseline and locked the app read-only ("machine already permanently suppressed"), which — through the bugs below — left the menu stuck: "Restore normal sleep" did nothing, the icon stayed on the filled state, "Power source: Unknown". The machine stayed suppressed with no working way back from the app (cleared manually via `neversleepctl restore`).

**Bug fix (behavior change: own leftovers are adopted, not captured)**
- `Sources/NeverSleepCore/SleepController.swift` — new ownership marker (shared UserDefaults suite `app.legba.neversleep`, key `ownsActiveSuppression` — see the 0.4.2 correction above): set whenever a verified suppression write goes out (app or `neversleepctl`), cleared on verified restore. `SleepDisabled 1` outlives the process, so at startup it is ambiguous — with the marker it is OUR leftover → new `adoptLeftoverSuppression()` adopts it (baseline forced to 0, toggle stays live, quit still restores); without the marker it is a deliberate external config → read-only gate as before. Before: an unclean death permanently wedged the app into read-only mode on its own leftover, and quit-restore no-oped (`already at baseline SleepDisabled=1`) so the state could never clear itself.
- `Sources/neversleepctl/main.swift` unchanged — `suppress`/`restore` route through `SleepController`, so the marker is kept correct from the CLI too.

**Bug fix (menu items' disabled state is honored now)**
- `Sources/NeverSleep/StatusBarController.swift` — `menu.autoenablesItems = false`. With AppKit's default `true`, items that have a target but no `validateMenuItem` implementation are re-enabled regardless of `isEnabled = false` — the read-only mode's "disabled" toggle was clickable, and in that mode the click sent the wrong direction (title showed effective state, action sent `!active` → toggle **on** → "Already suppressed"). Items now enable/disable exactly as set; in external mode the item reads "Sleep suppressed outside NeverSleep" and is genuinely inert.

**Bug fix (restore is never blocked)**
- `Sources/NeverSleep/AppDelegate.swift` `handleToggle` — the guard now only requires a per-source preference for enabling (`on || targetFor != nil`); turning suppression off proceeds regardless. Before: with the power source reading Unknown (no preference possible), the off-toggle was ignored ("toggle ignored: no suppression configured for Unknown").

**Bug fix (icon + power read live in every mode)**
- `Sources/NeverSleep/AppDelegate.swift` — the 5 s poll runs in all modes (the read-only path previously returned before polling, freezing "Power source: Unknown" forever), and its `active` now reflects the **live pmset state** (`SleepController.isSleepSuppressed()`, a quiet read — no per-call logging) instead of the preference value, which could contradict the machine after a manual toggle. `handleToggle` likewise refreshes from the verified state. The read-only path also creates the status bar with polling and Sparkle intact.
- `Sources/NeverSleepCore/SleepController.swift` — new `isSleepSuppressed()` (logging-free state read for the polling loop; `readState()` still logs, for diagnostic paths).

## [0.4.0] — 2026-11-10: Developer ID distribution + Sparkle self-updating (parity feature 8)

Version bump: minor (major new capability: real distribution + self-updates; pre-1.0, same scale per `USER.md`). Bundle version now follows the latest CHANGELOG heading automatically (`scripts/make-app.sh`), CFBundleVersion is the numeric stamp (0.4.0 → 40000) that Sparkle compares.

**Decision reversal (operator's new fact: full Apple Developer status):** 2026-11-09 dropped auto-updates and settled on ad-hoc signing because no Developer ID existed. 2026-11-10 the operator acquired it and asked for diskled-plus's distribution pipeline. Feature 8 (automatically check for updates) is back in the contract — now implemented.

**Behavior change (new feature)**
- `Sources/NeverSleep/AppDelegate.swift` + `StatusBarController.swift` — Sparkle 2.8 embedded (SwiftPM product, copied as a framework into `Contents/Frameworks`): scheduled checks at startup + weekly, automatic installs, and a **Check for Updates…** menu item (⌘U) targeting `SPUStandardUpdaterController` directly, present only when running from a bundle (bare `swift run` has nothing to update). A Sparkle update swaps the app bundle; the root helper keeps running from `/Library/PrivilegedHelperTools` until its next reinstall — protocol handshake handles the drift (see `KB.md` "Privileged helper").
- `Scripts/make-app.sh` (replaces the retired `make-bundle.sh`) — full bundle assembly: Sparkle framework + rpath, menubar state PDFs, app icon icns, privileged helper binary, and signing deepest-first (helper → Sparkle framework → app) with Developer ID + hardened runtime + timestamp when `"Developer ID"` is passed, ad-hoc otherwise. Info.plist gains `SUFeedURL` (appcast on `main` of this repo), `SUPublicEDKey`, automatic checks + weekly interval + auto-install.
- `Scripts/make-dmg.sh` — distribution DMG (`NeverSleep-<version>.dmg`), Developer ID–signed container, notarized via `notarytool` (shared keychain profile `diskledplus-notary`, same Apple ID as diskled-plus) and stapled; falls back to a warning when no profile exists (local-use-only DMG).
- `Scripts/make-appcast.sh` — regenerates `appcast.xml` (EdDSA `sparkle:edSignature` via Sparkle's `sign_update`, enclosure URL pointing at the GitHub Release asset; release notes link to the release page). Same Sparkle EdDSA key pair as diskled-plus (operator's login keychain).
- Release-order note for this project: tag + GitHub Release **with the DMG asset** must exist before the appcast commit is pushed, since the feed references the asset URL.

## [0.3.3] — 2026-11-10: fix the inactive icon clipping (outline glyph fit to canvas)

Version bump: patch (visual fix). Bundle version (`Scripts/make-bundle.sh` Info.plist) 0.3.2 → 0.3.3.

**Bug fix (visual)**
- `art/menubar-z-inactive.svg` — the outline glyph (inherited verbatim from the original's `ZzOutline.svg`) is drawn on a wider canvas there (22.5×20): its small z reaches x=17.5 in the 16-unit space, so pasting it into the 20×20 canvas clipped the top-right of the z in the menu bar. The glyph is now scaled uniformly (×0.8889) to fit the same 20×20 box as the filled active state — no clipping, and both states keep identical icon width (no horizontal jiggle on toggle). Before: small z cut off at the top right in the inactive state.

## [0.3.2] — 2026-11-10: fix the daemon's read-back verification (tab vs space)

Version bump: patch (fix of 0.3.0–0.3.1 daemon behavior). Bundle version (`Scripts/make-bundle.sh` Info.plist) 0.3.1 → 0.3.2.

**Bug fix (behavior change: writes of `1` verify correctly now)**
- `Sources/neversleep-helper/main.swift` — the daemon verified writes by looking for the literal `"SleepDisabled 1"` in `pmset -g` output, but real output separates label and value with **tabs** (`SleepDisabled\t\t1`, confirmed macOS 27). Every write of `1` therefore exited 0, actually took effect, yet was answered `ERR verify` — the app showed "pmset rejected disablesleep=1 in all scopes" while the machine *was* suppressed (a lie in the dangerous direction). Writes of `0` passed for the inverse wrong reason. The daemon now parses the value tolerantly (case-insensitive label, whitespace/`=` skipped, absent = 0) and logs the parsed value with every request. Before: user-visible failure on every activation, with real state diverging from what the app believed.
- `Sources/NeverSleepCore/PrivilegedHelper.swift` — protocol version 1 → 2: a running v1 daemon (every 0.3.0/0.3.1 install) now fails the handshake, so the next toggle offers the reinstall instead of silently talking to the broken verifier.

## [0.3.1] — 2026-11-10: fix helper install losing the launchd bootstrap

Version bump: patch (fix of 0.3.0's install path, no behavior beyond that). Bundle version (`Scripts/make-bundle.sh` Info.plist) 0.3.0 → 0.3.1.

**Bug fix (behavior change: the helper actually installs now)**
- `Sources/NeverSleepCore/PrivilegedHelper.swift` — the install root script chained `launchctl bootout … && launchctl bootstrap …`. On a first install the service is not loaded, so `bootout` exits non-zero and `&&` silently skipped the `bootstrap`: files landed, daemon never started, install() reported failure and every toggle kept using the v0.1 per-write osascript password (the exact opposite of the feature). Now the two launchctl steps run unconditionally after the file steps (`;`-joined, only the file steps chain with `&&`). Before: one password spent, zero prompts saved.

## [0.3.0] — 2026-11-10: privileged helper — one password ever (parity with NoSleep's KextHelper)

Version bump: minor (real new capability; pre-1.0, same scale per `USER.md`). Bundle version (`Scripts/make-bundle.sh` Info.plist) 0.2.1 → 0.3.0.

**Behavior change (new feature)**
- `Sources/neversleep-helper/main.swift` (new SPM target) — root LaunchDaemon performing the one privileged job: `pmset [-b|-a] disablesleep 0|1` on request over a local unix socket. Fixed argv (no shell), read-back verification before answering `OK`, `getpeereid` peer-UID check against the installing user, every request logged to `/Library/Logs/NeverSleepHelper.log`.
- `Sources/NeverSleepCore/PrivilegedHelper.swift` (new) — socket client (3 s timeouts on every op) + one-time install: copies the bundled helper to `/Library/PrivilegedHelperTools/app.legba.neversleep.helper` (root-owned, deliberately outside the user-writable app bundle), writes `/Library/LaunchDaemons/app.legba.neversleep.helper.plist`, bootstraps it, waits for handshake.
- `Sources/NeverSleepCore/SleepController.swift` — `AdminPrivileges` is now helper-first: first privileged write without a helper triggers the install offer once per session; declining (or a failed install) falls back to the v1 osascript-per-write path. `writeDisablesleep` routes both scopes through the new `pmset(scope:value:)` result. Before: one admin password per write — toggle on, toggle off, and every quit-restore each prompted.
- `Sources/NeverSleep/AppDelegate.swift` — the install offer alert ("last password you will ever type for NeverSleep"), plus a launch-time log line of helper presence.
- `Scripts/make-bundle.sh` — ships the helper binary in the bundle's Resources.
- Consequence for `neversleepctl`: script toggles are now password-free too once the helper is installed (parity feature 9's intent).

## [0.2.1] — 2026-11-10: NoSleep-style status icon states (parity feature 3)

Version bump: patch (visual refinement of the existing icon-swap behavior, per `USER.md`). Bundle version (`Scripts/make-bundle.sh` Info.plist) 0.2.0 → 0.2.1.

**Behavior change (visual)**
- `art/menubar-z-inactive.svg` — replaced: the inactive menu-bar glyph is now the **outline** Zz (geometry verbatim from the original repo's `Icons/ZzOutline.svg`, recolored to the NeverSleep cyan per the established art provenance rules; GPL-2.0 inherited). Before: the inactive state re-used the filled glyph at 35% opacity — barely visible in B/W template mode, and not the NoSleep look.
- `Sources/NeverSleep/StatusBarController.swift` — the status icon now swaps between the two **derived glyph PDFs** bundled by `make-bundle.sh`, imitating the original app's state swap (`ZzActive.pdf`/`ZzInactive.pdf`, both `template`): filled Zz while suppression is active, outline Zz while normal sleep. B/W mode renders both as template images (adaptive light/dark); colored mode keeps the existing tints (cyan = active, lightGray = inactive). Falls back to the SF-Symbol "zzz" when running without a bundle (bare `swift run`). Before: a single SF Symbol whose tint mocked the distinction — no filled/outline difference at all.
- `Scripts/make-bundle.sh` — now converts both `art/menubar-z-{active,inactive}.svg` to vector PDFs into the bundle's Resources (the pipeline KB already prescribed, previously never actually wired).

## [0.2.0] — 2026-11-10: launch at login (parity feature 7)

Version bump: minor (real new feature; pre-1.0, same scale per `USER.md`). Bundle version (`Scripts/make-bundle.sh` Info.plist) 0.1.1 → 0.2.0.

**Behavior change (new feature)**
- `Sources/NeverSleepCore/SettingsStore.swift` — `LoginItem` migrated from a bare `~/Library/LaunchAgents/` plist to `SMAppService.mainApp` (macOS 13+), dotbar's mechanism: the registered bundle shows up under System Settings › General › Login Items and is reversible there; this service status — not the stored default — is the live source of truth. The LaunchAgent plist path stays only as the fallback for macOS 11–12, where ServiceManagement's modern API does not exist. Errors from register/unregister are logged and an alert is shown from the menu path. Before: off-parity stopgap, invisible in System Settings.
- `SettingsStore.launchAtLogin` now also writes itself back to UserDefaults (before: the toggle was transient — it vanished on restart) and adopts the live service status at launch when the two have drifted (e.g. the login item was disabled in System Settings). No auto-registration at launch: changing off→on requires an explicit user action.
- `Sources/NeverSleep/StatusBarController.swift` — menu gains a "Launch at login" checkmark item (NoSleep-parity #7, done dotbar-style: state is read fresh from the service on every rebuild). Before: the only way to set it was nothing — the setting existed in code but had no UI.
- `Sources/NeverSleep/PreferencesView.swift` — Preferences gains a matching "Launch NeverSleep at login" toggle, wired through the same `SettingsStore.launchAtLogin` didSet.

## [0.1.1] — 2026-11-09: first real compile + install on the Mac

Version bump: patch (pre-1.0, so important fixes go one level down per `USER.md`). 0.1.0 was never tagged; it never compiled. Bundle version (`Scripts/make-bundle.sh` Info.plist) 0.1.0 → 0.1.1.

Code was written on LT without a toolchain; this is everything changed to make it compile and behave correctly against real macOS 27 output. Evidence in `findings.md` §8.

**Compile fixes (no behavior change)**
- `Sources/NeverSleepCore/*.swift`: types and members used by the app and CLI (`Log`, `SleepController` + `Outcome`/`Baseline`, `AdminPrivileges.shared`, `PowerState.sleepDisabled`, `PowerSource`, `PowerSourceReader.current()`, `SettingsStore`, `Outcome.isFailure`) marked `public` — they live in a separate SwiftPM module, so `internal` was invisible to `NeverSleep` and `neversleepctl`.
- `Sources/NeverSleep/NeverSleepApp.swift` → renamed `main.swift`: Swift only allows top-level code in `main.swift`. Entry now ends in `app.run()` instead of `NSApplicationMain(...)` (delegate is set by hand, no nib).
- `Log.swift`: `FileHandle.write(data:)` does not exist → `write(contentsOf:)`.
- `AppDelegate.swift`: `NSAlert(messageText:informativeText:)` does not exist → `NSAlert()` + set properties.

**Bug fixes (behavior change)**
- `PowerSourceMonitor.swift` — `PowerSourceReader.current()` looked for `AC Power:`; real `pmset -g batt` prints `Now drawing from 'AC Power'`. Now matches the quoted name. Before: source was always Unknown, so the menu toggle could enable suppression but never disable it.
- `PowerState.swift` — `sleepDisabled` returns 0 when `pmset -g` omits the `SleepDisabled` key (it does when the value is 0). Before: every disable failed post-write verification and the baseline was recorded as unknown.
- `SleepController.swift` — `restoreBaseline()` reads state first and does nothing if already at baseline. Before: every quit wrote pmset and showed the admin password dialog twice (quit item + `applicationWillTerminate`).
- `StatusBarController.swift` — menu is built in `init`. Before: on a machine already in `SleepDisabled 1` (read-only path) `update()` never ran and the menu was empty, with no Quit item.

## [0.1.0] — 2026-11-09

- Project founded; public repo created (`Marcus1571/NeverSleep`).
- Research complete: original NoSleep located (repo + MacUpdate page), full feature map extracted from its source, mechanisms for modern macOS identified; findings in `findings.md`, adopted design in `KB.md`.
- Recolored "Zz" icon derivative shipped under `art/` (app icon + two menu-bar states, recolored per the operator's request; GPL-2.0 inherited, `art/ART-LICENSE.md`).
- Governance layer installed (`README`, `AGENTS`, `STATUS`, `findings`, `KB`, this file) per the operator's two-backup git flow.
- No app code yet — see `STATUS.md` for the ordered plan.

- **v0.1.0 code baseline written** (uncommitted state → now committed): SPM Package.swift, `NeverSleep`/`NeverSleepCore`/`neversleepctl` sources, `Scripts/make-bundle.sh` + `Scripts/make-iconset.sh`.
- Design rule: one code path, macOS 11.0 floor, `NSStatusItem` UI (not `MenuBarExtra`), runtime probing of `pmset` capabilities with `-b`/`-a` fallback and post-write verification; never touches an already-`SleepDisabled 1` machine.
- Operator decisions 2026-11-09: auto-lock and auto-updates dropped entirely; no signed distribution (source-built, ad-hoc only); README gains precise compiling-agent instructions (SPM one-shot universal or arch-split + `lipo`, smoke test checklist, explicit "do not" list).
- Removed `Sources/NeverSleepCore/LockScreen.swift` and the lock-screen option everywhere (settings, UI, app logic).
