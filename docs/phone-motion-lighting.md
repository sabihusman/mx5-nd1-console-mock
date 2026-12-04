# Phone-motion-only reflections — final revision 22

## Input ownership

Phone orientation is the only dynamic reflection input. Remove all lens pointermove, hover/drag and idle/automatic lighting drivers. Do not reserve a mouse or finger drag for lighting. All horizontal primary touch, pen and mouse swipes can begin on a gauge or bare console and navigate exactly one page under DASHBOARD-NAVIGATION rules. The mode knob owns its own horizontal gestures. Buttons, controls, open drawer and enlarged view remain excluded from page swipes. Small taps retain Balloon lift; a completed swipe never triggers enlargement.

When motion is off, unavailable or denied, retain a stationary glass pose. Stopping motion freezes the last target after the existing smoothing settles. Never silently fall back to finger tracking or automatic drifting. The mock drawer retains explicit Static preview angle, intensity and daylight presets solely as design-review fixtures; these are not production gestures or autonomous motion inputs.

## Sensor behavior retained

Use the existing permission-gated Use phone motion action. Request iOS motion permission only from that deliberate user action. Do not claim availability before valid samples arrive. Enabling establishes neutral from the mounted phone pose; Recenter deliberately replaces it. Project gravity into current screen coordinates, support both landscape sides and reset the baseline on screen rotation. Ignore nonfinite/missing sensor data.

Preserve the bounded, shortest-angle controller: slow turns approximately 220 ms exponential smoothing, tiny jitter deadband approximately 0.18 degrees, rapid changes approaching 45 ms with approximately 180 ms fast-recovery hold, monotonic recovery, no overshoot or multi-turn spin. Rest -34 degrees, angle limited +/-70 about rest, normalized x +/-0.9 and y +/-0.75. Reflection opacity fades over travel 0.82 to 1.25. Use one requestAnimationFrame painter; event handlers only set targets. Night fades decorative reflection while instrument markings remain readable.

Keep the broad curved diffused highlight, extended silhouette beyond the lens, environmental wash and subdued rim catch. No missing rectangle or finite band end may appear within the circular glass at any permitted angle. Circular/WebKit masking applies to all blurred layers. SVG source and reflection tests define the current appearance and exact math.

## Verification and production boundary

Final source has no pointermove lighting listener, autoLight state, automatic drift or Auto light button. Browser drags across the gauges traversed all five windows while light angle stayed -34.000deg, x 58.750%, y 20.750% and opacity 0.4500. Dots followed the page; tap-to-enlarge and the five-second return were retained. All 52 source regression tests pass. Real iPhone/Safari sensor permissions, mounted-phone motion, clipping and touch behavior still require physical-device verification. This is a synthetic browser prototype, not a validated vehicle data system.
