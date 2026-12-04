# Driving auxiliaries and distributed backpanel — revision 13

Driving adds two small circular instruments in the upper gaps marked by the user. Trip Summary occupies the upper-left gap between speed and RPM. The compass is shelved; its visual design and future mounting-offset requirements are retained in DEFERRED-COMPASS.md. A full-yellow rev-match score occupies the upper-right gap between RPM and G-force. The lower bezel edges of speed, RPM and G-force share one baseline. Each mini dial is nested symmetrically between the large RPM dial and its adjacent medium dial, with equal clearance to those two neighbors; no bezel touches or overlaps another. RPM remains the dominant central gauge; its existing font hierarchy and clutch/unknown-gear rules are retained. Five windows remain, with Dynamics fourth and Drive School fifth.

## Deferred compass — not active

The compass reproduces the supplied Luce screenshot's composition in editable SVG: an ivory degree ring with one-degree graduations, 30-degree numerals and tangential N/E/S/W; black circular center; fixed vertical silver reference bar with red end marks; red north needle and shaded red hub; translucent angular sector. The degree card and red north needle rotate together beneath the fixed silver reference. The reference's central degree text and triangular north index from the earlier mockup are superseded. Accessible text still exposes the synthetic heading. Rotation remains frame-rate independent and follows the shortest route across north. Unknown heading hides the card, needle and sector and dims the fixed reference; it must never imply a false north. Exact proprietary typeface and optical hardware rendering are approximated using the available web font and SVG/CSS.

The archived mockup heading was synthetic. The actual build must choose and validate a phone heading source, heading reference, calibration, permission/availability handling, and accuracy threshold. Compass is phone-derived context, not new Mazda telemetry. This design does not authorize GPS/location collection, enable permissions, implement a magnetometer integration, or change the original location opt-in rules.

## Rev-match dial

Use exactly the Drive School face yellow (#FEE678), with black REV MATCH text and a prominent black score. The face is a continuous solid color beneath subdued glass reflection. No Ferrari logo is added. The dial displays the same pure rev-match average as the existing Drive School rev-match subdial; it must not show the weighted Eco/City/Performance mode score. The mockup averages its retained confirmed event grades. A completed shift updates the grade; clutch-in or a pending gear estimate does not create an early score. Empty/invalid grades show a dash; a genuine zero remains zero. Production scoring still follows the original scope's event validity, confidence and sample requirements.

## Distributed Dynamics backpanel

The previous continuous lower band is superseded. Three circular chassis dials remain, with steering/yaw raised and brake/wheel-speed dials slightly lower. Supporting marks are distributed around the cluster like Luce out-of-gauge indications:

* Upper-left gap: compact MAP and BARO pair, with cyan/white tracks and explicit kPa units.
* Upper-right gap: lavender air/fuel lambda label, reading and small neutral-centered indicator.
* Upper-right corner: thin amber outlined EST OIL badge, independent of the lenses.
* Bottom-center: orange downstream-O2 label, voltage and trace.

These are marks on one continuous satin aluminium surface. No card backgrounds or glass housings are added. MAP/BARO remain paired; lambda and downstream O2 are now separate small backpanel instruments, each with its own units and availability. Maximum two telemetry types per visualization remains in force. No telemetry is removed or moved into a sixth window. The trip-summary and grade mini dials only appear in Driving; the distributed engine context remains in Dynamics.

## Text sizes

The previous revision's smallest visible text was the Drive School subdial captions REV MATCH and SHIFTS, declared at 5 SVG units and measured at approximately 4.93 CSS px in the 874×402 review fixture. This is small secondary text, not a production legibility target. The user asked for this measurement but has not yet requested a global typography change. The new Driving mini-dial numerals are larger; source font units must always be multiplied by rendered SVG scale when assessing actual size. Validate all critical readings and labels on the mounted physical iPhone before production approval.

## Review controls and validation

The drawer adds independent availability scenarios for compass and rev-match score, including both unavailable. No extra production controls are implied. Six new regression tests cover heading normalization, unavailable versus zero, shortest-route north crossing, 30/60/120 Hz settling, pure confirmed-event grade aggregation, mode stepping and swipe discrimination. The eight reflection and five Dynamics tests remain applicable. Browser review verifies placement, landscape safe area, per-signal missing states, score consistency and unit conversion. Original recorder, privacy and scoring requirements remain unchanged.

## Drive School rotary selector

Replace the three rectangular mode buttons with a compact three-position red rotary-style knob. ECO is green (#60B788), CITY warm yellow (#FEE678), PERF coral (#E78A7E) when selected; other labels remain muted. The pointer aligns with the selected label. Keep the yellow score face consistent across modes. Direct label taps still select the labeled mode. Tapping the knob cycles ECO → CITY → PERF → ECO. A deliberate left swipe moves one position toward ECO; a right swipe moves toward PERF; swipes stop at the two endpoints. A horizontal movement of at least 20 CSS px, exceeding vertical movement by a 1.2 factor, counts as a swipe. Small tremor and vertical drags do not change mode. Suppress the post-swipe click so one gesture cannot step twice. A new tap remains available immediately after that gesture.

Reserve knob gestures from dashboard page swiping. Pointer capture preserves a gesture that travels beyond the knob edge; touch cancellation clears it. Keyboard activation and direct labeled buttons remain available. Current mode persistence, event calibration, coaching and pure rev-match score separation remain unchanged. Browser review tested knob taps, left/right pointer drags, endpoint behavior and the page remaining Drive School. Actual iPhone touch/haptics and physical-device readability are still to be validated.

## Locked landscape review format

The mockup now always renders within a fixed 874 × 402 CSS-pixel landscape viewport. The outer viewer scales that complete viewport uniformly to fit the available window, up to 1:1; desktop resizing cannot reflow or stretch the composition. In portrait it shows the same landscape composition at reduced size with a rotation hint. This is the agreed review canvas, not a claim of verified iPhone 18 Pro hardware specifications. Production must validate the actual device viewport and safe areas.

Reserve 59 px at each horizontal edge and 21 px along the bottom in the review canvas. All five pages use the same frame. Phone landscape shows the dashboard without persistent navigation tabs. Normal and focused Driving views retain the same dial geometry.

Revision 17 supersedes the earlier small-dial dimensions. Driving now matches the Engine window: RPM 282.546875 px, speed/G-force 210.71875 px, auxiliaries 86.068125 px. The 748 × 282.546875 composition retains aligned main bottoms and symmetric 24 px geometric / approximately 20 px visible outlined-rim gaps. Mini tops sit 11.78874 px above the RPM top. Normal and focused Driving match. Five passive dots sit on their own footer line in Driving only, first yellow and four grey. Other windows retain their dimensions and appearance. See driving-layout-v16.md for exact coordinates and review evidence.

Source: dashboard.html is the editable inner UI; scripts/build-preview.py embeds it in the standalone index.html phone viewer. Run the builder after editing the inner UI.

## Curved glass reflection — revision 13

The new compass reference supersedes the earlier blurred diagonal stripe rendering. All circular lenses receive one broad curved softbox reflection, a low-contrast diffuse environmental wash, and a fine perimeter glint. Circular clipping applies to all layers; no rectangular texture boundary can appear. The broad reflection uses a 1.6 CSS px feather, while the ambient wash remains blurred by 8 px. Reflection remains a translucent layer; dial colors and reading sizes are unchanged. The yellow score face receives a lower reflection strength.

The shared reflection motion controller is unchanged: low sensor jitter is damped; gradual turns glide continuously; rapid orientation changes catch up promptly; the travel limit and fade envelope remain active; recenter and night fading still work. The new highlight shape follows the same smoothed angle with an offset that places the reference curve diagonally at rest. The flat backpanel marks do not receive glass reflections. This is a live browser rendering approximation of the reference, not a claim of identical physical optics.

## Reflection coverage fix — revision 13

The earlier curved reflection was accidentally a finite band with a second edge inside the lens. This left a dark missing section near the perimeter when rotated. Extend the reflection silhouette well beyond the full lens in every direction. Retain only the intended curved lower boundary within the glass; clip the oversized silhouette exactly once at the circular lens. The broad reflected area must meet the inner rim continuously at every supported light angle. Preserve the existing soft edge, opacity, adaptive smoothing, bounded travel and fade. Test all lens sizes, colored faces and both ends of the lighting angle range.

## Revision 13 active detail behavior

The compass renderer is archived in deferred-compass.md and removed from active windows. Trip Summary replaces it without altering auxiliary dimensions or clearance. All circular gauges now accept tap/click or Enter/Space for a single enlarged live view that automatically returns after five real seconds. The view can close sooner by tapping the face, backdrop or Escape. Pointer drags over 10 px do not open it. See trip-summary-and-detail.md for exact fields, conversions, unavailable data, timer and focus behavior. Six new tests cover trip formatting/conversion/missing data, gesture rejection and safe SVG reference namespacing; the previous 19 tests still pass, including deferred heading utilities.

## Revision 18 navigation supersedes first-window-only pagination

Five position dots now remain visible on all windows and highlight the active window. Horizontal touch swipes can begin on a gauge or the readout strip; the rotary selector and controls keep their own gestures. Gauge geometry remains revision 17. See dashboard-navigation.md for thresholds, cancellation and gesture arbitration.

Revision 19 supersedes Dynamics geometry: oil is upper-right and O2 bottom-center; all three Dynamics lenses grow to 248 px. See dynamics-layout-v19.md for the approved layout and exact coordinates. Driving geometry and navigation stay unchanged.

## Revision 21 segmented tachometer ring

The exterior 18-bar ring now fills continuously across the entire 0–8,000 RPM scale, with fractional growth within each segment. Ordinary bars are yellow, lit bars pulse green only within an exact 500 RPM mode window, and become red more than 250 RPM above that window. This supersedes revision 20’s early full-ring saturation, blue leaders and variable windows. Clutch/unknown-gear/context suppression remains. See rpm-shift-ring.md for current profiles, animated review sweep, reduced-motion treatment and live clone behavior.
