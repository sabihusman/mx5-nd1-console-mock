<!-- bmad:context -->
<!-- Verified 2026-12-05 against 7a0e01b. Managed by bmad-project-context; edits inside this block are replaced on refresh. Keep anything you want preserved outside the markers. -->

## Miata Telemetry App

UI mock of an instrument console for a 2016 MX-5 ND1 six-speed manual, with synthetic telemetry. Plain HTML, CSS, SVG and JavaScript in one file, no npm dependencies; Python build script, Node test runner. The iOS vehicle app is not started. Required function is in `archive/ORIGINAL-FUNCTIONAL-SCOPE.html`; current design (revision 34) is `dist/dashboard.html` plus `docs/readable-revision-31.md`, which covers revisions 31 to 34; planning output goes to `_bmad-output/`.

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

## iOS demo app

- `ios/` holds a demo iPhone app that bundles `dist/dashboard.html` unchanged. It has no vehicle connection; the vehicle app described above is still not started. See `ios/README.md`.
- `ios/App/ConsolePage.swift` replaces the page's viewport tag and stands in for its orientation and geolocation APIs. If `dist/dashboard.html` changes any of those, run the app's tests.
