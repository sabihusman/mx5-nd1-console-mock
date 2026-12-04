# Dynamics window — approved revision 19

The dashboard has five windows in this order: Driving, Engine, Session, Dynamics, Drive School. Dynamics is fourth and Drive School remains last. Persistent navigation tabs stay hidden; arrows, horizontal dashboard swipes and keyboard navigation cover all five. Review drawer tabs are demo controls.

Three matching 248 px circular lens housings sit on one continuous dark satin aluminium console. Their internal visualizations differ. Brake pressure is a coral segmented horseshoe and large bar reading. Steering and yaw share one dial with independent yellow and ice-blue center-zero arcs and distinct units. Wheel speed is one four-channel telemetry family in a green FL/FR/RL/RR layout. The four channels must not be mislabeled as tire pressures.

Estimated oil temperature, intake pressure and mixture/O2 are directly on the satin backpanel, outside all lens/glass clipping. They have no separate glass housings, card backgrounds, moving reflections or bevels. The small amber outlined EST OIL badge is in the top-right corner, above the wheel-speed dial and left of the settings/fullscreen controls, like Luce's out-of-gauge mode indicators. Supporting readings are distributed around the main lenses instead of a continuous bottom band: MAP/BARO in the upper-left gap, lambda in the upper-right, EST OIL at top-right, and downstream O2 at bottom-center below steering/yaw. Cyan MAP and white BARO share a compact 0–110 kPa absolute-pressure scale. Lavender lambda and orange downstream oxygen now have separate small backpanel marks and independent scales; neither is an air-quality score.

Maximum two telemetry types share one visualization: steering/yaw and MAP/BARO. Lambda and downstream O2 are separated around the backpanel. Brake and oil stand alone. Four wheel speed channels count as one signal family. No fifth signal is silently nested in a dial. Temperature remains explicitly estimated. No generic health/traction/slip classification is fabricated from the wheel speed differences.

Approved composition and precise phone coordinates: see dynamics-layout-v19.md. The three lenses grow about 5.7% from revision 18, remain circular and separated; the side bottoms align. Page dots remain below the O2 trace.

## Display response

* Brake: numeric pressure in bar and segmented arc 0–100 bar. Arc marker is bounded to the displayed range; never silently clamp the numeral or reinterpret an uncalibrated percent as physical pressure. Current simulation supplies synthetic bar values. Production pressure scaling is a Phase 0 dependency.
* Steering: signed angle in degrees, zero-centered arc ±180°. Full numeric angle is retained; visual marker is bounded to the displayed scale. Normalize vehicle sign conventions consistently in the build; the mock uses positive-right steering and yaw. Readings beyond the arc scale require an explicit range treatment during production validation, not an invented steering limit.
* Yaw: signed degrees per second, separate ±30°/s center-zero arc. It is not G-force, steering angle or a handling score. Its marker is independently bounded.
* Wheels: four contemporaneous values labeled FL/FR/RL/RR. All convert between mph and km/h together. Do not apply warning colors to ordinary turning differences. Do not infer tire pressure from wheel speed.
* MAP/BARO: absolute kPa, same common range for both tracks. No boost label or third derived vacuum reading. Units remain kPa when speed units change.
* Lambda: use a validated ECU feedback/equivalence-ratio channel and verify its definition, normalization and supported range. Mock visual scale is 0.8–1.2, neutral at 1.00; no target channel is added. Do not calculate it from downstream oxygen voltage. If the required lambda channel is unavailable, display a dash.
* Downstream O2: use the correct downstream sensor voltage channel, not the upstream A/F sensor current. Show volts and a rolling trace. A steady/oscillating trace alone must not imply a diagnostic verdict.
* Oil: EST OIL is visible outside the gauges. Use a validated ECU-provided temperature estimate when available. No measured oil temperature is claimed, no new sensor is implied, and a generic app warm-up estimator is not included. Unknown, stale, invalid or unsupported estimates show — in muted gray; retain EST OIL wording.

All unsupported/stale signals show dashes, clear their active fills/markers/traces, and do not retain a stale last value. A genuine numeric zero remains zero. Per-signal availability is independent; an unavailable oil estimate must not clear pressure or mixture data. Keep the supporting scales as engraved-style marks on the backpanel and keep circular reflections diffuse, bounded and smoothed using the existing controller.

## Mockup versus build

The prototype is dependency-free HTML/SVG with synthetic data only. Existing demo brake input is a synthetic control used to generate illustrative pressure; its conversion is not a vehicle calibration. Synthetic steering, yaw, wheel differences, lambda, oxygen and oil values do not implement real signal decoding, inference, diagnostics, scoring or logging. The new drawer provides all-readings, oil-unavailable and all-new-signals-unavailable review states, plus a paused braking/turn scenario. None of these review controls belong in the production driving UI.

The original recorder, privacy, reports, scoring and Phase 0 requirements remain. Add recording support and source/confidence/availability metadata for these new channels in the actual build. Preserve units and per-channel timestamps. Do not assume advertised CAN IDs, rates, OEM diagnostics access, or CX library capabilities are already verified on this exact 2016 ND1.

## Signal verification sources

These document vehicle-module data, not successful acquisition by this mockup:

* 2016 Mazda PCM data monitor table: https://www.hexorcism.com/16ND/sh12982/ — MAP, BARO, air/fuel feedback, A/F sensor current, downstream HO2S voltage and explicitly estimated OIL_TEMP.
* 2016 Mazda DSC data monitor table: https://www.hexorcism.com/16ND/sm352967/ — brake pressure, steering angle, wheel speeds and yaw.
* ND CAN product mapping: https://www.petreldata.com/support/vehicle-can-library/ — documents ND steering, brake and wheel channels; not proof of this app/adapter's current implementation.

## Validation

Five new regression tests cover valid zero versus unknown, nonfinite values, complete unavailable state, independent oil availability, four-wheel unit conversion, and synthetic stopped/loop consistency. Eight existing reflection regression tests and six Driving auxiliary/mode tests also pass. Browser review covers five-window navigation, 874×402 landscape with 59/59/21 simulated insets, separate backpanel indicators, clutch/neutral, unit conversion, availability and animation. Actual iPhone Safari, physical motion sensors and real on-car data remain to be validated.
