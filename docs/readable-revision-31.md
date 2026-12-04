# Revision 31 · Readable console with sun-driven reflections

Accepted 4 December 2026. This revision supersedes the revision 30 appearance in
`dist/dashboard.html`. Revision 30 is kept unchanged as `dist/dashboard-rev30.html`.
Everything not listed here keeps its revision 30 behavior. All values remain synthetic.

The handoff documents in this folder still describe revision 30. Where they disagree
with this note on the points below, this note governs. `verification/theme-preservation.json`
and the colour inventory describe revision 30 and have not been regenerated.

## 1. Text size

- Trip mini dial shows one large number (distance) when small. The four-statistic face
  appears when the dial is enlarged or placed in a medium or large slot.
- Speed dial: larger number, unit and fuel label. The odometer is no longer drawn on it.
- Larger captions on the tachometer, G-force dial, Drive School dial and Session dials.
- Footer readouts: 11 px labels, 17 px values on every window.

## 2. Glass

Reflection opacity is 0.53 of the lighting strength (revision 30 used 0.72), easing to
0.42 while speed is above 3 mph.

## 3. Shift ring

- Only the last three bars (index 15 to 17, about 6,700 RPM and above) are red, with a
  faint red track marking them.
- More than 250 RPM past the selected shift window shows dim amber `#c08a3e`, not red.
- The green 500 RPM window and its suppression rules are unchanged.
- While the ring is in the green window, the tachometer's yellow scale, RPM caption and RPM
  number and needle blade also turn green. The gear number and red zone keep their colours.
  This supersedes the revision 30 rules that only the ring shows the shift cue and that a
  green needle means clutch pressed only. The two never overlap: the cue is suppressed
  while the clutch is pressed.

## 4. Warnings

- Coolant above 108 °C or system voltage below 12.2 V raises a warning. Both thresholds
  are placeholders and need calibration.
- A red banner replaces the footer readouts, the console edge tints red, the Trip mini
  dial turns red and shows the reading, and the source dial gets a red ring.
- Review control: Settings drawer, "Warning sample". Also `?warn=coolant` or `?warn=voltage`.

## 5. Sun-driven reflections

Intended production behavior: the highlight on the glass follows the real sun. Its
direction comes from the sun's azimuth relative to the car's heading, and its strength
from how directly the sun faces the screen. It updates as the car turns.

- Sun azimuth and elevation are computed on the device from date, time and location.
- Mock only: heading comes from a scripted loop (one lap per 78-second demo drive).
  Production uses GPS course while moving and compass heading when stopped, holding the
  last good heading at low speed.
- Strongest with the sun behind the car, dimmer with the sun ahead. Warm tint below 12°
  elevation; reflections fade out as the sun sets.
- Phone tilt still adds a small offset. Each dial's highlight leans a few degrees by its
  position across the console.
- Assumed values needing on-device tuning: 20° screen lean, the strength curve.
- Location defaults to 40°N 95°W in the mock. "Use my location" asks the browser and keeps
  the result in the page only. Production needs at least coarse location permission; the
  original scope's GPS decision (C) still has to be made.
- Time defaults to 14:00 in the mock; "Live time" uses the real clock.

## 6. Sun compass

A 64.4 px dial in the top-left corner of the Driving window, 8 px from the edges, matching
the navigation buttons. The car points up; the ring rotates to show north (red N and tick);
the sun dot sits at its bearing relative to the car, nearer the centre when higher. It is
shown only on Driving. This is not the deferred Luce-style compass gauge.

## 7. Peak G on the G-force dial

- A hollow orange tell-tale ring stays on the grid where the dot reached its highest
  combined G this trip, showing direction as well as size.
- "PEAK" over the value sits in the upper-right quadrant, mirroring the "G FORCE" label.
- The peak resets with the trip. The mock starts from a seeded 0.52 G peak.
- Not yet built: per-direction peaks in the enlarged view, and a missing-data state.

The patch script that first produced this revision from revision 30 is archived at
`scripts/archive/build-variant-rev31.py` for reference. It no longer runs against the
current source.
