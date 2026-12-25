<!-- bmad:context -->
<!-- Verified 2026-12-05 against 7a0e01b. Managed by bmad-project-context; edits inside this block are replaced on refresh. Keep anything you want preserved outside the markers. -->

## Miata Telemetry App

UI mock of an instrument console for a 2016 MX-5 ND1 six-speed manual, with synthetic telemetry. Plain HTML, CSS, SVG and JavaScript in one file, no npm dependencies; Python build script, Node test runner. The iPhone app in `ios/` shows a simulated drive or, through an OBDLink CX, the car; the car side is untried on the real car. Required function is in `archive/ORIGINAL-FUNCTIONAL-SCOPE.html`; current design (revision 34) is `dist/dashboard.html` plus `docs/readable-revision-31.md`, which covers revisions 31 to 34; planning output goes to `_bmad-output/`.

## Policy

- This repo is public and every push to `main` deploys `dist/` to GitHub Pages. Never commit personal data, credentials or private documents.
- Never edit `dist/dashboard-rev*.html` or `archive/ORIGINAL-FUNCTIONAL-SCOPE.html`; they are frozen references. Record requirement changes in new planning documents.
- When a design change is accepted, copy the outgoing `dist/dashboard.html` to `dist/dashboard-revNN.html`, add it to `dist/compare.html`, and record the change as a new section in `docs/readable-revision-31.md`.
- Never present mock values as vehicle facts. Telemetry, warning thresholds, shift windows, the sun model's constants and CAN IDs are unverified until checked on the car.
- Where other files in `docs/` or `verification/` disagree with `docs/readable-revision-31.md`, that note governs; the others describe revision 30.

## Where things are

- All dashboard UI and logic: `dist/dashboard.html`. Search it, never read it whole; it carries a 2 MB inline image.
- Light theme, theme switcher and car artwork: edit `assets/themes/light.css`, `scripts/theme-controller.js` and `assets/vehicles/`; the build inlines them into `dist/dashboard.html`.
- Never hand-edit `dist/index.html` or `dist/transitions.html`; `scripts/build-preview.py` generates them. `dist/compare.html` is maintained by hand.
- The claude.ai artifact copy uses `artifact/index.html` and is published separately; a push does not update it.

## Running and verifying

- After any change to `dist/dashboard.html` or the inlined sources, run `python scripts/build-preview.py`, then `node --test tests/*.test.cjs`.
- Preview with `node scripts/serve.cjs`, not `python -m http.server`, which drops the 2 MB file mid-transfer here.
- Keep `.python-version`; BMAD's `uv run` scripts crash on this machine with uv's default interpreter.

## Conventions that differ from defaults

- Tests extract code between `/* name:start */` and `/* name:end */` comments in `dist/dashboard.html`. Keep those markers and keep the code between them free of DOM access.
- Update gauge elements with `setText` and `setAttr`, never `getElementById`; the same dial can appear in several slots with namespaced ids.
- Each dial is drawn by one shared function. A change to a dial shows on its own window and in every Driving slot it can be placed in.
- The Light theme recolours by matching exact Dark hex values in attribute selectors. When changing a Dark colour, update the matching rule in `assets/themes/light.css`.
- The layout is a fixed 874 x 402 canvas scaled to fit. Never make it reflow.
- Python that writes files must pass `encoding='utf-8'` and `newline`; Windows defaults corrupt the HTML.

## Known pitfalls

- Commit with the GitHub no-reply email; GitHub rejects pushes that expose the private address.
- A dial's enlarged view is a clone synced by element id. State kept only in a CSS class on the source dial does not reach the clone.

<!-- /bmad:context -->

## iPhone app

- `ios/` is the iPhone app. It is a native SwiftUI app, built in the order set out in `DECISIONS.md`, and contains no web page; `dist/dashboard.html` is bundled with its tests only (`ios/Tests/WebPage.swift`).
- Record every app decision in `DECISIONS.md`, newest last.
- `ios/App/Core/` is the web app's logic ported to Swift, with no UI code. The web app stays the reference. After changing that logic in `dist/dashboard.html`, run `node ios/Tools/make-fixtures.cjs`, then make `ios/App/Core/` pass the app's tests against the new fixture. `--check` reports whether the fixture is out of date.
- `ios/App/Dashboard/` is the native SwiftUI drawing. `ios/Tests/LookTests.swift` (with `LookComparison.swift`) compares it with the web page picture for picture; set `TEST_RUNNER_MX5_LOOKS` to a folder to keep the pictures, and look at them, since a small average difference can hide a visible flaw. Debug builds take the launch argument `-MX5Window <drive|engine|session|dynamics|school>` to pick the window.
- `ios/App/Dashboard/DialStage.swift` handles every touch on the dials and the dash, and `ios/App/Core/DialMap.swift` says where each window's dials sit. Test a gesture by calling `DialStage` as `ios/Tests/TouchTests.swift` does.
- Dials read their own `DialFeed`, never `DashboardModel` directly: the model's needle angles and readings do not tell SwiftUI that they changed. Draw static parts once and move or turn them; anything that redraws with the light or a reading must be small, because at 120 frames a second a frame has 8 ms. Draw readings in a `ReadingCanvas` and list everything in the drawing that can change; anything left off the list goes stale, which `ios/Tests/KeptDialTests.swift` checks. Never enlarge a finished drawing; draw it at its largest size, as `ios/Tests/SharpnessTests.swift` checks.
- `ios/App/Dashboard/Backdrop.swift` holds the choice of backgrounds. Their pictures in `ios/App/Backgrounds/` are drawn by `ios/Tools/MakeBackgrounds.swift`; change that and run it again, never edit a picture. Launch with `-mx5-study-background suede` (or `matte`, `soulRed`) to see one. Soul Red carries its own light and stays red in both themes, so whatever is printed straight onto the faceplate takes its color scheme from `Backdrop.lettering(_:)`.
- Colours that change with the theme are written `Color(dark:light:)` in `ios/App/Dashboard/`. When a rule in `assets/themes/light.css` changes, change the matching pair; `LightLookTests` compares the two. Launch with `-MX5Theme light` to see it.
- Never read `DashboardModel.shown` in `ios/App/Dashboard/SettingsPanel.swift`: it changes 20 times a second, and the redrawing makes open menus ignore taps.
- `ios/App/PhoneSky.swift` feeds the real time, place and phone direction to `ios/App/Core/SunLight.swift`. The simulator has no compass, so check any change to directions on a phone; launch with `-MX5Date <ISO time>` to see another time of day.
- `ios/App/Car/` is the car connection: `CXBluetooth` carries text to and from an OBDLink CX, and `ios/App/Core/AdapterSession.swift` holds the conversation. It must only ever listen; never add a command that sends to the car without the owner's say-so. `ios/Tests/CarTests.swift` uses `PretendAdapter`; launch with `-MX5Car pretend -mx5-study-source car` to see it drive the gauges in the simulator.
- Every dial draws from `DriveSnapshot`, which the simulated drive and `ios/App/Core/CarDrive.swift` both fill in. Nil means not known and must show as a dash; never fill a gap with a mock value.
- `ios/project.yml` is the source of the Xcode project; run `xcodegen` in `ios/` after adding, removing or renaming a file.
- Pushes that touch only `ios/` do not redeploy the website. Changes elsewhere on `main` still do.
