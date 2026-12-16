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

A 51.5 px dial in the top-left corner of the Driving window, 8 px from the edges, matching
the navigation buttons. The car points up; the ring rotates to show north (red N and tick);
the sun dot sits at its bearing relative to the car, nearer the centre when higher. It is
shown only on Driving. This is not the deferred Luce-style compass gauge.

### Settings button

A 51.5 px settings button sits in the top-right corner, 8 px from the edges, built like
the bottom navigation buttons (graphite rim, recessed face, ice-blue lower accent). The
four corners now hold four equal circles. It replaces the two small top-right buttons;
the focus-view button is hidden and that view stays available with the F key.

### Corner dial size

All four corner circles (sun compass, settings and the two window buttons) are 51.5 px,
20% smaller than the earlier 64.4 px. Rims, accents and the direction chevrons shrink in
proportion, and each circle stays 8 px from the screen edges. 10% and 20% reductions were
compared on the compare page before 20% was chosen.

## 7. Peak G on the G-force dial

- A hollow orange tell-tale ring stays on the grid where the dot reached its highest
  combined G this trip, showing direction as well as size.
- "PEAK" over the value sits in the upper-right quadrant, mirroring the "G FORCE" label.
- The peak resets with the trip. The mock starts from a seeded 0.52 G peak.
- Not yet built: per-direction peaks in the enlarged view, and a missing-data state.

## 8. Shift windows based on the ND1's gearing

Mazda does not publish "optimal shift windows" by driving style. These windows are
derived, and still need on-car calibration.

| Mode | Window | Basis |
|---|---|---|
| ECO | 2,000-2,500 RPM (unchanged) | Mazda's "cruising" upshift speeds |
| CITY | 2,450-2,950 RPM (was 2,750-3,250) | Mazda's "normal acceleration" upshift speeds |
| PERF | 6,300-6,800 RPM (was 5,800-6,300) | Power peak, redline and gear spacing |

Inputs:

- Gear ratios 5.087 / 2.991 / 2.035 / 1.594 / 1.286 / 1.000, final drive 2.866.
- Club tyre 205/45R17, rolling circumference taken as 1.88-1.94 m.
- Mazda owner's manual, "Recommendations for Shifting" (manual transmission). Normal
  acceleration: 14, 24, 33, 38, 48 mph. Cruising: 7, 19, 26, 34, 41 mph. These figures
  were read from the 2018 MX-5 manual; the 2016 page could not be found online, so
  confirm them against the printed 2016 manual. The gearbox ratios are the same.
- Engine: 155 hp at 6,000 RPM, 148 lb-ft at 4,600 RPM, redline about 6,800 RPM.

Results:

- Normal acceleration speeds convert to about 2,400-2,940 RPM across the five upshifts.
- Cruising speeds convert to about 2,090-2,330 RPM for 2nd through 5th. The 1st-to-2nd
  cruising point (about 1,400-1,460 RPM) falls below the ECO window.
- An upshift at 6,800 RPM lands at about 4,000, 4,630, 5,330, 5,490 and 5,290 RPM. In
  1st and 2nd that is well below the power peak, so the best acceleration comes from
  shifting at the redline. In 3rd to 5th the landing RPM is nearer the peak, so the
  optimum is probably a little below redline. No measured ND1 dyno curve was used, so
  the PERF window is an estimate.
- The PERF window ends at the redline, so the amber "past window" state cannot occur in
  PERF. The red redline bars cover that case.

## 9. Revision 32 · Materials

Accepted 5 December 2026. `dist/dashboard.html` now carries these changes on top of
everything above; revision 31 is frozen as `dist/dashboard-rev31.html` and must not be
edited.

- Faceplate: visible horizontal brushed grain, a satin sheen across the top and a vignette
  toward the edges. Light theme has the same treatment in lighter values.
- Every dial has a contact shadow, so it sits in the faceplate. Warning and drag-target
  rings replace the shadow while they show.
- The footer divider is an engraved groove: a dark line with a faint highlight under it.
- Sun compass: built like the corner buttons (graphite rim, recessed face, orange lower
  accent). Its separate outline ring is gone, and the ticks, N and sun dot sit slightly
  further in.
- The compass shows on all five windows (section 6 said Driving only). On Dynamics the
  "04 · DYNAMICS" heading text is hidden to make room.

## 10. Revision 33 · Window redesigns

Accepted 5 December 2026. `dist/dashboard.html` carries these changes on top of everything
above; revision 32 is frozen as `dist/dashboard-rev32.html` and must not be edited.

- Engine: coolant is the large centre dial. Engine load is a dark-faced side dial with
  orange markings; the solid orange face is retired. The load dial looks the same wherever
  it is placed, including Driving slots.
- Session, fuel: larger percentage and range.
- Session, electrical: the stacked-cell battery icon is kept and enlarged to fill the left
  of the dial, with the voltage, status and system labels in a column on the right. A
  segmented-arc version was mocked up and rejected.
- Session, trip: the boxed odometer digits are one plain large number with no leading zero.
- Dynamics: O2 downstream, MAP, BARO, lambda and EST OIL are in the standard footer strip.
  The scattered backpanel readouts (pressure bars, lambda marker, O2 trace, amber EST OIL
  box), the heading and the "DEMO DATA" tag are gone. This supersedes the revision 30
  "distributed backpanel" layout. Missing values still show a dash. The warning banner
  sits centred over the strip, as on the other windows.
- Drive School: the shift list is three recessed plates with larger type and a single
  yellow grade number; the headline sentence is gone.
- Speed dial: the ring around the number is gone.

### Small dials show one figure

In the two small Driving slots a dial shows a label, one large figure and its unit, like
the Trip dial. The full dial appears when it is tapped to enlarge, or when it is placed in
a medium or large slot.

| Dial | Small-slot figure |
|---|---|
| Fuel | percent |
| Electrical | volts |
| Coolant | degrees C |
| Intake air | degrees C |
| Engine load | percent |

- HP and torque: the "EST" label is removed in every slot and in the enlarged view, and the
  space is used for larger HP and torque text. One face is drawn everywhere. The figures
  are still estimates: the dial's accessible name is "Estimated power and torque", and the
  real app must not present them as measured values.
- Not converted: RPM, speed, G-force, brake, steering and yaw, and wheel speeds still draw
  their full face when placed in a small slot.

## 11. Drive School mode dial

The mode selector is a larger knob (62 px, was 49 px) in a recessed well with the same metal
rim as the corner buttons. It has a knurled skirt, a raised two-sided pointer that casts a
shadow, lighting that stays fixed while the knob turns, and three detent marks on the well.
The active mark lights in its mode colour. ECO, CITY and PERF sit in an arc on the pointer's
line.

Turning is detented, not gradual. The knob creeps 9 degrees as if loading a spring, snaps to
the next stop in 70 ms, overshoots by 7 degrees and settles; about 0.4 s for one stop. A move
of two stops (ECO to PERF, or the wrap from PERF to ECO) clicks through CITY, about 0.6 s.
No label is lit while the knob moves; the label and its mark light when it lands. Phones
that support web vibration tick at each stop. With the reduced-motion setting on, the knob
jumps to the new position.

- The well stays dark in the Light theme.
- The variant script is archived at `scripts/archive/build-variant-mode-dial.py`.

## 12. A demo run for each mode

The simulated drive used one speed profile whose shifts fell between 4,600 and 5,900 RPM,
outside every mode's shift window, so the shift cue was rarely seen. There is now one
78-second run per mode, and choosing a mode restarts the demo on that mode's run.

| Mode | Run | Top speed | Highest gear | Upshift at |
|---|---|---|---|---|
| ECO | One gentle pull through all six gears, a steady cruise, then a long coast down | 51 mph | 6th | 2,375 RPM |
| CITY | Two stop-start legs with a full stop between them | 51 mph | 5th | 2,825 RPM |
| PERF | Hard launch, then three braking zones with pulls back up through the gears | 105 mph | 4th | 6,675 RPM |

- Upshifts happen three quarters of the way through the mode's window, so the ring, number
  and needle are green for about 0.7 to 6 seconds before each one.
- Downshifts happen when revs fall to 65% of the upshift point, and only once the lower gear
  would land below the window, so a downshift never lights the cue.
- The speed profiles, the per-gear speeds and the shift points are mock values chosen to show
  the cue. They are not measurements of the car and must not be carried into the vehicle app
  as facts.

## 13. Sprung needles

The road speed, engine speed and engine load needles were set straight to their readings
about 22 times a second, so they moved in small steps and jumped when a reading jumped.
Each is now modelled as a sprung, damped mass that chases its reading on every screen frame:
it sweeps quickly to a new value, runs slightly past it and settles.

| Needle | Reaches 90% of a jump in | Runs past by | Settled after |
|---|---|---|---|
| Engine speed | 0.10 s | 3.6% | 0.22 s |
| Engine load | 0.15 s | 2.0% | 0.32 s |
| Road speed | 0.25 s | 0.2% | 0.37 s |

- Needles rise from rest when the page loads.
- The digital readings are unchanged; a needle trails its number by a few hundredths of a second.
- The same motion applies in every slot a dial is placed in and in the enlarged view.
- With the reduced-motion setting on, needles are set straight to their readings as before.
- Other needles (Drive School score, brake marker, blip target) are unchanged.
- The variant script is archived at `scripts/archive/build-variant-needles.py`.

## 14. Revision 34 · Central numbers

The outgoing design, with every change in sections 10 to 13, is frozen as
`dist/dashboard-rev33.html`.

On the road speed and engine speed dials the reading is now a large number centred on the
dial and drawn behind the needle.

| Dial | Number height, revision 33 | Revision 34 |
|---|---|---|
| Road speed | 64 | 83.2 |
| Engine speed | 39 | 64 |

- Sizes are the "20% smaller" option from the mock-up; full size (104 and 80) was judged too
  big.
- The needle's solid hub is an open ring with a small pin, so digits under the pivot stay
  readable.
- Digits are fixed-width, so the number does not shift sideways as it changes.
- On the tachometer the gear box moved down 4 units and the gear digit went from 39 to 36.
- Everything on these two dials uses the "Rounded" font stack: SF Rounded where the device
  has it, otherwise the system font (Segoe UI on Windows). Nothing is downloaded or embedded,
  so the look differs between devices. The rest of the dashboard keeps Helvetica Neue / Arial.
- DIN and a thin weight were also mocked up and not chosen.
- The patch script is archived at `scripts/archive/build-variant-rev34.py`.

## 15. Shift lights replace the ring (revision 34)

The ring of 18 bars around the tachometer filled with revs, which repeated what the needle
already shows. It is removed. In its place a straight row of nine round holes sits above the
dial, drawn as cut-outs in the dash that are lit from behind.

- Row: nine holes, the "Large" size (about 17 px across) with "Wide" spacing, chosen from
  the mock-up's options of 5, 7, 9 or 11 lights, three sizes and three spacings.
- A hole has a thin bevelled edge. Unlit, it is dark with a shadow under its upper lip, which
  is what makes it read as cut into the dash. Lit, it is one flat colour filling the hole edge
  to edge: no shadow across the light, no brighter centre and no glow on the dash.
- Amber (`#ffe77c`): lamps fill from both ends towards the middle over the last fifth of the
  revs below the mode's shift window.
- Green (`#74e3a2`): all nine, inside the window.
- Red (`#ff6f60`): all nine, more than 250 RPM past the window. Between the window and that
  point all nine are amber.
- Dark: whenever the existing cue rules say a shift cue does not apply (clutch in, gear
  unknown, neutral, sixth gear, stopped, braking or coasting).
- The needle, scale and number still turn green in the window.
- The row is part of the dash on the Driving window, not part of the tachometer. It sits
  above the centre slot whichever dial is placed there, it does not appear in the tachometer's
  enlarged view, and tapping it does nothing. (It was first drawn as part of the tachometer,
  which made it enlarge with the dial.)
- It is shown on the Driving window only.
- The shift windows themselves are unchanged and remain unverified placeholders.
- The variant script is archived at `scripts/archive/build-variant-shift-lights.py`.

## 16. Engine and Session dials aligned to Driving (revision 34)

The three dials on Engine and Session were the same size as Driving's three main dials but
sat in different places, so they jumped when switching windows. They now use Driving's
positions exactly.

| Dial | Before, on Engine and Session | Now, on all three windows |
|---|---|---|
| Centre dial, vertical centre | 170 px | 175 px |
| Side dials, vertical centre | 175 px | 212 px |
| Side dials, distance from screen centre | 268 px | 278 px |

- Direction: Engine and Session moved to Driving, not the reverse. Raising Driving's side
  dials would have overlapped the two small dials above them by about 12 px.
- The side dials' bottoms are level with the centre dial's bottom, 25 px above the readout
  strip, as on Driving.
- The top corners above the side dials are empty on Engine and Session, where Driving has its
  two small dials.
- Dynamics and Drive School have different layouts and are unchanged.
- In the CSS, `.main-three` repeats the `.driving-layout` geometry; a test fails if the two
  drift apart.

## 17. Number windows and glossy pivot (revision 34)

On the road speed and engine speed dials the centred number now sits in a window cut into
the dial face, and the needle has a physical pivot.

Window

- A rounded rectangle with a dark recess, a shadow under its upper edge and a light lower
  lip, the same treatment as the unlit shift-light holes.
- One fixed width per dial: just wide enough for the widest number it can show, three digits
  of speed or four of RPM, plus 9 units each side. On this computer that is 144 and 146
  units. The width is measured from the font in use, so it fits on any device, and it does
  not change as the number gains or loses a digit.
- Heights are 80 units on the speedometer and 64 on the tachometer.

Pivot

- The open ring hub from section 14 is replaced by a glossy black dome, 21 units across,
  over the needle's root. The needle has a shoulder at its root and a short tail, and
  passes under the dome.
- Gloss: one broad reflection of the sky across the side of the dome facing the light, with
  a small hard glint inside it. It swings round the dome as the sun moves relative to the
  car, driven by the same light as the glass reflections, and dims and changes colour with
  that light. Its strength is the "30% brighter" option from the mock-up.
- The dome, its shadow and its reflection are drawn outside the turning needle, so they
  stay still while the needle moves.
- Three other pivots were mocked up and not chosen: a machined metal hub, a counterweight
  needle with a spindle, and a needle collar with a small metal cap.

Things to know

- The dome is solid, so it hides the middle of the centre digit of a three-digit number,
  for example 850 RPM at idle. Two and four digit numbers split either side of it.
- The numbers keep their existing brightness; 10% and 20% brighter were mocked up and not
  chosen.
- In the Light theme the window is pale with dark digits.
- The sun model that drives the reflection is still the mock described in section 5.
- The variant script is archived at `scripts/archive/build-variant-number-window.py`.

## 18. Smoother dial enlargement (revision 34)

Tapping a dial still enlarges it to the same place at the same size. How it gets there
changed.

| | Before | Now |
|---|---|---|
| Opening curve | Two eased segments: 3.5% past full size, stop, reverse | One spring curve: about 1% past full size, then settled |
| Closing curve | Plain eased return, 0.32 s | Spring with no bounce, 0.34 s |
| Shadow | A filter on the moving dial, re-applied every frame | A separate layer that fades in as the dial lifts and out as it returns |
| Backdrop | Dimming appears and disappears instantly | Fades in and out |
| Work on the tap | 736 values rewritten to copy the tachometer | 7 |
| Work while enlarged | About 1,700 values rewritten per second | Only values that changed |

- Opening takes 0.56 s, as before. The spring ends within 0.14% of its target.
- If a dial is closed while it is still opening, it returns along the earlier eased curve
  from wherever it is.
- A small dial still switches from its one-figure face to its full face as it starts to
  enlarge.
- With the reduced-motion setting on there is no motion, as before.
- The line "Tap dial to close · returns in 5s" under the enlarged dial is hidden. The dial
  still closes on a tap and still returns by itself after five seconds.
- `detailOpeningFrames` is no longer used by the dashboard; it and its tests are kept.
- The variant script is archived at `scripts/archive/build-variant-smoother-enlarge.py`.

## 19. Window dots as cut-out holes (revision 34)

The five dots on the right edge that show which window is in view are drawn as holes cut
into the dash, matching the shift lights.

- Size: 8 px across, up from 5 px, so the recess is visible. They sit 15 px from the right
  edge, clear of the right-hand dial.
- Unlit: a dark recess with a shadow under its upper lip and a light lower edge.
- Lit, for the window in view: one flat colour filling the hole (`#ffe77c`, the amber of the
  shift lights), with no shadow across it and no glow.
- Light theme: darker holes on the pale dash, and a deeper amber (`#d2901f`) for the lit one.
  These rules live in `assets/themes/light.css`.

## 20. Number windows on four more dials (revision 34)

Engine load, coolant temperature, fuel reserve and brake pressure now show their reading the
same way as road speed and engine speed: in a window cut into the dial, in the same number
face, with the unit after the digits.

| Dial | Before | Now |
|---|---|---|
| Engine load | 52 with PERCENT under it | 52% |
| Coolant temperature | 93 with °C under it | 93°C |
| Fuel reserve | 68 with PERCENT under it | 68% |
| Brake pressure | 34 with bar under it | 34 bar |

- The unit is smaller and slightly dimmer than the digits.
- Each window has one fixed width, sized for three digits plus the unit, measured from the
  font in use.
- These dials keep their own needles and markers; only the reading changed.
- The small-slot faces are unchanged: they still show one large figure with the unit below.

## 21. Dials turn like a drum when switched (revision 34)

Each Driving slot holds a short list of dials. Switching between them used to be a sideways
swipe that swapped the dial with no motion. Now the dial turns.

- The rim and glass stay fixed. Behind them the faces sit on the sides of a drum, so the old
  face turns away to one side while the next turns in from the other. Part-way through, both
  show, angled away from each other.
- Drag a dial left or right. One dial width is a full switch. On release it settles on the
  nearest face; past halfway, or on a quick flick, it carries on to the next dial.
- The drum has weight: it is a sprung, damped mass that trails the finger slightly, keeps its
  speed when released and comes to rest without a bounce. From halfway it settles in about
  0.86 s; a full turn takes about 0.96 s. It sinks about 12% deeper into the dial mid-turn.
- Fixed curved shading and a soft band of light cross the face while it turns.
- Needles and numbers on both faces keep updating during the turn.
- A tap still enlarges the dial; holding still moves it; dragging up or down does nothing.
- With the reduced-motion setting on, the dial switches instantly.

Not done, from the "Rolling dial spec" this came from: arrows, face-name buttons and arrow
keys; an Engine Start sweep and Idle, Cruise and Sport modes; reliable screen-reader
announcement of the new dial.

Known rough edges: while a face is on the drum, the shift-cue green and the Light theme
recolouring can drop out on it, because the face is briefly moved out of its usual place in
the page.

Four other transitions were mocked up and not chosen: a ball roll, a coin flip, an iris and a
needle sweep, and a drum turning over the top with a vertical drag. Their code is still in
the dashboard and can be seen with `?fx=sphere`, `flip`, `iris` or `sweep`, and `?roll=x`.
The variant script is archived at `scripts/archive/build-variant-rolling-dials.py`.

The patch script that first produced this revision from revision 30 is archived at
`scripts/archive/build-variant-rev31.py` for reference. It no longer runs against the
current source.
