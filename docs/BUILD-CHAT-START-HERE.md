# FINAL BUILD HANDOFF — MX-5 ND1 Satin Aluminium Console

## Appearance and colors · revision 30

Dark remains the default and retains the existing appearance. The optional first-proposal Light theme is selected through Settings → Appearance → Theme and remembered on the device. Read docs/light-theme.md for isolation and behavior. docs/color-inventory.json and dist/color-inventory.html document the actual dark/light colors, materials, navigation SVG colors and reflections. The Luce image-sampled reference palette is separate.

## Start here

This package is the accepted visual and interaction baseline for the 2016 Mazda MX-5 ND1 Club six-speed manual dashboard, intended for landscape iPhone use with OBDLink CX. Reproduce this build before proposing a redesign. The self-contained HTML includes the interactive final demo, screenshots, editable SVG/HTML source, builders, tests, all current behavior addenda, the original functional scope, reference imagery, sampled palette and the byte-for-byte original handoff archive.

Authority order:
1. Current final demo/source plus current design and behavior sections govern appearance and interactions. Revision 22 makes dynamic glass lighting phone-motion-only; revision 23 fixes touchscreen implicit-capture handoff so finger swipes are not cancelled. Revision 21 defines the animated RPM ring. Revision 24 improves Engine typography/bar contrast and centers the Trip Summary MPG row. Revision 25 adds configurable main-page dial carousels, internal dots, whole-stack drag swaps, simulated estimated HP/torque and Settings-only layout reset. Accepted later decisions supersede historical alternatives.
2. ORIGINAL-FUNCTIONAL-SCOPE.html and the original handoff archive retain the complete functional system: telemetry acquisition, inference, grading, scoring, recording, data quality, Logbook/reports, privacy and build phases. Old visual layouts, six/seven-screen counts, pill selectors and compass presentation in that archive do not override the current five-page design.
3. Current browser screenshots show the implemented appearance. Generated proposals and Luce references are supporting references. Approximate SVG optics and sampled screenshot colors are not original proprietary optical/material assets.

The source here is a working synthetic UI prototype, not production telemetry software. No separate native iOS production repository or verified ND1 CAN decoding database was supplied. Use a production repository supplied by the user as the destination; preserve its architecture where appropriate.

## Extract and review

Download extract-handoff.py from the HTML. With Python 3:

    python3 extract-handoff.py MX5_ND1_Satin_Aluminium_Handoff.html ./mx5-dashboard-handoff
    cd mx5-dashboard-handoff
    python3 scripts/build-preview.py
    node --test tests/*.test.cjs

The extractor verifies every payload SHA-256, rejects unsafe paths and writes BUILD-MANIFEST.json plus the sources, screenshots, media, references and archives into clear folders. It requires only Python's standard library. The prototype tests require Node.js but no npm dependencies. There are 69 regression tests in this final source. dist/index.html is a standalone fixed-phone viewer; dist/dashboard.html is the editable inner dashboard; dist/transitions.html retains the historical A/B comparison. A / Balloon lift is selected in the final build. Open the final handoff or standalone demo directly; serving dist locally is useful for browser QA. Phone motion requires a secure browser context and an explicit permission action on platforms that require it.

Revision 26 moves global page dots to the lower right on all five pages and uniformly scales console content by 1.035 within the same 874×402 review frame. Main-page footer drops its former 14 px pagination reservation. Historical revision26 proposed colored window buttons; revision27 supersedes that proposal with the selected B treatment. Read docs/right-pagination-and-button-proposal.md.

Revision 27 selects and implements B / recessed graphite navigation. Circular destination controls now switch windows at the bottom outside corners, and five global page dots form a vertical column at the middle-right edge. Read selected-graphite-navigation.md first for the current navigation contract; earlier pending button proposals are superseded.

## Accepted interface contract

- Five pages in this order: Driving, Engine, Session, Dynamics, Drive School. Drive School remains last. No persistent text tabs. All five have the same middle-right vertical page dots, active yellow; swipe/arrow/keyboard navigation retains cyclic order. Settings drawer tabs are mock controls.
- Fixed review canvas 874 x 402 CSS px. Uniformly scale to the available viewer; never reflow into a desktop layout. It is an approved preview target, not a claim about final iPhone 18 Pro hardware dimensions. Confirm the real target device's viewport, safe areas and mounting position during implementation.
- Graphite satin aluminium shared backpanel, Luce-derived restrained bright yellow/green/orange/red, distinctive individual round instruments, no rectangular gauge islands. Preserve source palette values and contrast; avoid changing saturation or layout.
- Driving defaults: speed left, largest RPM center, G-force far right. All five slots now support configurable 1–4-item swipe lists; swipe a dial to cycle, bare console/footer to change windows, hold then drag to swap whole stacks. Settings → Reset gauge layout restores default positions and lists. See gauge-carousels-and-estimated-power.md. Trip mini upper-left and solid yellow/black rev-match mini upper-right. Their diameters are 86.068125 px; the main row retains the accepted symmetric clearances and common main-gauge baseline. Exact source geometry and DRIVING-LAYOUT-V16.md govern; no touching bezels. Compass is deferred and archived, not active.
- Trip mini: distance, maximum speed, average speed and average US MPG; convert consistently when metric is selected. Missing fields show a dash, never fake zero. Preserve green speed labels/yellow economy accent and divided Luce trip layout. AVG MPG and its value are centered vertically on the shared x150 axis; upper trip rows move higher within the unchanged gauge size.
- Tap circular dials to grow with A / Balloon lift over 560 ms and a restrained 3.5% settle. Background gauges remain visible under a light 8% tint without blur. Auto-return after five real seconds with 320 ms return. Tap face/backdrop or Escape closes early. No visible X or yellow pointer-return outline; neutral-white keyboard focus remains. Keep live readings and namespaced cloned SVG IDs.
- Clutch pressed: only RPM needle blade and gear dash turn clutch-green. Hide stale gear through the clutch/settling/inference window; unresolved gear remains a dash until confirmed. Confirmed neutral may show N. Manual forward gear is inferred, not directly sensed. Preserve the original settle/confidence requirements.
- RPM ring: 18 discrete bars outside the upper tach bezel. Yellow fill grows continuously across 0-8000 RPM, independent of mode. Green filled portion pulses only in an exactly 500 RPM band: ECO 2000-2500; CITY 2750-3250; PERF 5800-6300. Above the upper bound, return yellow for 250 RPM, then red. Preserve suppression during clutch/unknown gear/neutral/sixth/stopped/braking/coasting. A green shift cue does not turn the needle green. These are prototype target profiles requiring calibration, not proven optimal shift points.
- Phone motion alone drives dynamic glass reflections. No finger, hover, drag or automatic drift lighting. Off/denied/unavailable motion leaves reflections stationary. Retain permission action, Recenter, bounded diffusion, slow-turn smoothing and rapid-turn recovery. Dedicated static angle/intensity/daylight review controls are mock fixtures only.
- Engine: all dial text is at least approximately 12.71 CSS px at the 874 x 402 review size; footer type is 12 px or larger. Use bright Luce yellow load segments on a dark inset track. See engine-readability-and-trip-symmetry.md for exact type sizes and current Trip Summary coordinates.
- Dynamics: three expanded 248 px dials for brake, steering/yaw and individual wheel speeds. Oil estimate sits on backpanel top-right; O2 downstream sits bottom-center with trace above persistent dots. MAP/BARO and air/fuel lambda occupy upper backpanel positions. Preserve the current layout and missing-data states, not the earlier arrangement.
- Drive School: ECO / CITY / PERF rotary knob. Tap cycles; swipe left toward ECO and right toward PERF, bounded endpoints. Selected label changes color. Knob gestures never change page. Pure rev-match score remains separate from the mode-weighted drive score.

The optional HP/torque dial has red HP/left bars and yellow torque/right bars, two inner 12-segment arcs and a persistent EST label. Values are a synthetic fixture only, not a production power estimator; missing inputs clear values/bars. Production must validate the estimator, distinguish crank/wheel output and retain uncertainty.

## Production implementation sequence

Read the archived functional scope in full, especially Phase 0, signal catalogue, event detection, inference, low-sample scoring, recorder, trip lifecycle, Logbook, data-quality fallbacks and acceptance criteria. Do not reduce the product to the five visible demo pages.

1. Establish a reproducible build and compare against this exact preview. Retain SVG dial geometry, palette, glass, interactions and missing-data fixtures as visual acceptance references. Review controls and synthetic driving loops belong in development fixtures, never in production driving controls.
2. Perform the scoped on-car Phase 0 verification on this exact 2016 ND1 and adapter. Record which CAN/OBD signals exist, rates, decoding and uncertainty. Archived CAN IDs, ND2-derived clutch/brake assumptions, wheel speeds, steering, oil estimate and O2 availability are verification leads, not validated ND1 facts. Do not ship guessed values as measured signals.
3. Introduce typed data adapters and a domain state layer independent of rendering. Each value needs units, source, timestamp, freshness, availability and where relevant confidence/estimated status. Distinguish measured oil, ECU-estimated oil, an app estimate and unavailable; visibly label estimates. Downstream O2 voltage is diagnostic, not a substitute for wideband lambda/AFR. A dummy demo reading does not establish sensor support.
4. Implement the original clutch/gear state machine, settle time, rev-match event capture and calibration, then mode-weighted scoring and contextual shift targets. Keep pure rev-match separate. No fake successful grade when inputs are missing. Preserve raw events for mode re-scoring and mode-change trip segmentation.
5. Implement mode-independent trip recording on every screen, local persistence, reconnect/gap behavior, parked Logbook/reports/trends, retention/export/delete and original privacy controls. Retain the on-device/no-account/no-cloud baseline; optional GPS stays opt-in. Logbook is outside the five driving pages, not a sixth cluster page.
6. Run automated domain tests with recorded/verified fixtures and UI acceptance checks against embedded screenshots. Validate mounted iPhone landscape safe areas, smallest labels and glance readability, actual sensor permission/denial/recenter, screen rotation, touch swipe ownership, reduced motion, real BLE disconnects and stale data. Browser prototype tests alone do not verify hardware or on-car inference.

## Known limits and unresolved original decisions

The HTML does not implement the BLE/CAN acquisition system, production gear inference, recorder, real scoring analytics or native permissions. Any pending decisions explicitly listed in the original scope remain pending unless a later accepted decision in this package resolves them. Do not silently invent hardware capability or mark a phase complete from a demo screenshot. The compass stays shelved until heading source and mounting-offset calibration are deliberately designed. There is no visible compass dependency in the current UI.

## Copy-ready prompt for the build chat

I am providing the final MX-5 ND1 Satin Aluminium Console handoff HTML. Read its Build chat start here section and extract its embedded files with the supplied extractor. Treat the final interactive demo, SVG source and current behavior addenda as the accepted design; reproduce them without redesigning. Preserve the entire archived functional scope for the actual vehicle app, including Phase 0 verification, gear/clutch inference, mode scoring, trip recorder, parked Logbook/reports and privacy. Use the source manifest to find current code, tests and screenshots. Dynamic reflections must use phone motion only, never touch/mouse tracking or automatic drift. The RPM bars must grow yellow with actual RPM, pulse green within the mode's 500 RPM shift band and turn red after the 250 RPM grace. Keep estimates and unknown/stale signals explicit. Inspect my supplied production repo and implement in reviewable phases, validating on the real ND1 and mounted iPhone before claiming hardware support.

## Navigation sizing · revision 28

Both selected B window-control circles are 15% larger: 64.4 px diameter, with a 92 × 64.4 px button including the direction chevron. Lower-corner 8 px safe-area-aware anchors, destination styling, gauge layout and middle-right pagination remain unchanged.

## Red ND1 artwork · revision 29

The wheel-speed center car now uses the approved red, open-cabin ND1 illustration. See docs/red-nd1-wheel-speed.md and assets/vehicles/nd1-red-overhead.png. Rebuild with scripts/build-preview.py to refresh the inline PNG in every standalone demo before building the selected navigation reference.
