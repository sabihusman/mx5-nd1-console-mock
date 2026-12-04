# Trip summary and five-second gauge detail — revision 13

## Active Driving auxiliary

Replace the compass with an 86.068125 px Trip Summary dial in the revised upper-left gap. Retain revision 16’s explicit circular dimensions, 24 px geometric neighbor clearance and approximately 20 px after outer outlines, shared main bottom baseline, satin background and bounded curved reflections. RPM stays dominant; speed remains left, G-force far right, pure rev-match yellow dial upper-right. Five windows remain.

Follow the new Luce trip reference: black face, prominent distance at top, thin horizontal rules, green MAX SPEED and AVG SPEED captions and paired white values, yellow AVG MPG caption with a white economy value below. Display distance covered, maximum speed, average speed and fuel economy (US MPG). No electric-energy fields are added. MPH mode uses mi/mph; KM/H changes distance/speed to km/km/h while economy remains explicitly US MPG. The mockup uses existing synthetic trip distance, average speed and MPG plus a seeded synthetic session maximum that updates monotonically as simulated speed rises. Reset resets the synthetic session maximum. This is a visualization, not a new telemetry/scoring implementation.

Unknown/invalid values show dashes independently and never fabricate zero. The review drawer can mark Trip Summary, rev-match or both unavailable. Genuine zero remains zero. Compact labels are secondary; the enlarged view provides legible detail without changing normal layout.

## Tap-to-enlarge

Every circular gauge in all five windows supports tap/click or Enter/Space to show one enlarged live dial in a temporary overlay. The overlay preserves its colors, needles, values and reflections; the dashboard layout underneath does not reflow. Only one dial can be enlarged. Values continue updating; opening detail does not pause the simulation or change telemetry.

Return automatically after five real seconds measured from opening, independent of simulation playback. An on-screen countdown shows remaining time. Tap the enlarged face, the backdrop, or press Escape to close sooner. Closing restores focus to the source dial. Page/unit/mode rerenders close the detail view. Respect reduced-motion preference for the brief opening animation.

A pointer displacement over 10 CSS px or pointer cancellation suppresses detail activation, preserving page swiping without accidental enlargement. Background page swipes and the ECO/CITY/PERF rotary selector keep their existing behavior. Tapping/enlarging a dial never changes dashboard page or selected coaching mode. Clone SVG identifiers are namespaced so live updates, gradients and source needles cannot target the wrong dial.

## Deferred compass

The compass is shelved and absent from current windows and availability controls. Its renderer, appearance and future mounting-offset/heading calibration requirements are preserved in DEFERRED-COMPASS.md. The enlarged compass screenshot is a deferred reference, not a current mockup screen. No active compass or heading calibration is implied.

## Selected enlargement motion — revision 15

A · Balloon lift is the default for all circular gauges. Grow from the tapped dial’s exact slot over 560 ms, with a gentle 3.5% settle. Keep other instruments visible through an unblurred overlay with only 8% black tint. After five seconds from opening, shrink smoothly back over 320 ms. Early close returns from the current pose. Reduced motion skips transform animation. See `detail-motion-options.md` for full behavior.

Revision 17: remove the visible X/close button from enlarged views. Tap the dial/backdrop, Enter/Space on the enlarged dial, Escape or five-second timeout to close. Pointer/touch focus restoration has no outline. Keyboard Tab navigation retains a subtle neutral-white focus indicator.

Revision 18: horizontal touch swipes across a gauge navigate instead of opening detail. Taps retain enlargement. Mouse drags on gauges navigate just like horizontal touch swipes; they never steer reflections. A swipe suppresses only its resulting synthetic click; the next deliberate pointer-down accepts taps immediately.

## Revision 24 — symmetric economy row

Center AVG MPG and its value on x150, vertically stacked. Move the upper distance and paired-speed content higher without resizing the miniature or enlarged gauge. Retain symmetric speed columns at x89/x211 and centered rules. See engine-readability-and-trip-symmetry.md for exact current face coordinates; this supersedes the earlier side-by-side MPG caption/value layout.
