# Engine readability and symmetric Trip Summary — revision 24

This addendum updates the accepted final design in response to the small-text/low-contrast Engine screenshot and the off-center economy row in the enlarged Trip Summary. Keep all five windows, outer gauge sizes, neighbor clearances, fixed 874 x 402 review canvas, swipe repair, phone-motion-only glass and Balloon lift unchanged.

## Engine typography

On the fixed review canvas, every Engine SVG label/value is at least approximately 12.71 CSS px (before any outer preview downscaling). The old smallest coolant caption was approximately 4.68 CSS px. The side-gauge SVGs render 200.71875 px wide from a 300-unit viewBox; their minimum type is now 19 SVG units. Center-gauge minimum type is 14 SVG units at a 272.546875 px lens width, approximately 12.72 CSS px. These are review measurements, not a guarantee of readability on every physical device or smaller scaled viewport.

- Coolant: 20-unit title; remove redundant ENGINE TEMPERATURE subtitle. Scale numbers, Celsius unit, NORMAL status and ignition reading use 19 units. Unit and ignition use light foreground #CACACA; NORMAL uses brighter Luce green #60B788. Keep the numeric temperature and arc intact.
- Engine load: ENGINE / LOAD headings use 16 units, PERCENT and MAF use 14, scale numerals 21 and main value 42. MAF moves down to y280 to leave clear space below the new bar track.
- Intake air: title 20 units; scale, Celsius and AIR / FUEL footer 19 units; main temperature 36 units. Maintain the distinctive green thermometer and right-side value.
- Engine footer labels are 12 CSS px, primary values 18, secondary OBD VALUES 12. This override is scoped to Engine only.

## Yellow bar contrast

Use the existing Luce yellow #FEE678 at full opacity for active load segments. Keep ten segments, now 9 x 14 SVG units, on a shared near-black #161B1C inset track (x82/y235/136x26, radius5). Inactive yellow segments use opacity0.14. Active yellow versus the dark track has approximately 14:1 flat-color contrast before glass/reflection compositing; the dark backing separates the bars from the orange face. The phone-motion glass still overlays the face. No neon bloom or palette-wide saturation change is added.

The ten cells retain their existing engine-load-driven progression, ceil(load/10) active cells. The MAF number below is still the synthetic calculated g/s fixture. This is a visual correction, not a new MAF sensor or a change in what the bar encodes.

## Trip Summary symmetry

Keep the same 86.068125 px normal miniature and existing enlarged diameter; only the face composition changes. Use a single center axis x150 for THIS TRIP, distance, distance unit, shared speed unit, AVG MPG and its numeric value. Max/average speed remain paired at x89 and x211, equal 61-unit offsets from center. Both rules are centered x44..256.

| Element | SVG baseline or position |
| --- | --- |
| THIS TRIP | x150 / y41 |
| Distance | x150 / y88 |
| mi or km | x150 / y109 |
| First rule | y121 |
| MAX SPEED / AVG SPEED captions | x89 / x211, y143 |
| Paired speed numbers | x89 / x211, y180 |
| mph or km/h | x150 / y199 |
| Second rule | y209 |
| AVG MPG caption | x150 / y230, size15 |
| MPG value | x150 / y270, size38 |

Move upper content 4–21 units higher than the old face to make space for the centered, vertically stacked economy caption and value. Preserve all four telemetry fields, US MPG convention, metric conversions, missing-data dashes, live clone updates and five-second return. The compact dial remains intentionally dense and supports the existing tap-to-enlarge detail view.

## Verification

All 52 existing regression checks pass. Browser review confirms Engine label rectangles fit inside the SVG bounds, the measured minimum font sizes above, bright active cells versus inactive track, and centered AVG MPG/value in the enlarged live clone. Review the supplied fresh Engine and trip screenshots for final appearance. Physical mounted-iPhone glance readability, Safari rendering and sensor behavior remain device validation work.
