# Main-page gauge stacks, estimated power and Settings reset — revision 25

This addendum supersedes earlier main-page gauge-lock and full-surface swipe behavior. Other pages retain their existing layouts. The five main-page positions retain the exact accepted sizes/coordinates and clear gaps; content changes within those slots.

| Position | Default | Swipe order |
|---|---|---|
| Large center | RPM | RPM → road speed → engine load |
| Medium left | Road speed | Road speed → coolant → intake air → fuel |
| Medium right | G-force | G-force → brake pressure → steering/yaw → wheel speeds |
| Small left | Trip | Trip → fuel → electrical |
| Small right | Rev match | Rev match → estimated HP/torque |

## Carousel and gesture contract

- On the main page, swipe a dial left for the next item and right for the previous; wrap at both ends. One completed gesture changes one dial only. A deliberate dial swipe needs 24 CSS px and horizontal distance >1.25×vertical. Horizontal intent locks after 12 px; vertical intent cancels. Small dials use the same practical short threshold. A 240 ms settle fades/scales the new face into its fixed position.
- Dots sit inside the bottom of each lens at SVG y290. The active dot is Luce yellow; inactive dots are gray. Each slot has 1–4 choices; Settings edits its list. The large-center dot size is 3.5 SVG units, miniature dots 6; spacing 18. These are independent of the five persistent page dots below the console.
- Swipe bare console or the readout strip to move between dashboard windows. Other pages retain full-surface window swipes. Page swipes retain 40 px deliberate/24 px fast-flick thresholds. The Drive School knob owns its own gestures. Open dialogs/Settings and interactive controls block page navigation.
- A short tap keeps the accepted Balloon A detail view: 560 ms opening, five-second auto-return, 320 ms closing, other gauges visible, no X or yellow pointer focus outline.
- Hold a main-page dial for at least 400 ms with ≤8 px drift to arm drag. Drop onto another dial to exchange both current telemetry AND its whole swipe list. All five slots, including center, participate. A 420 ms transform transition fits each face into the destination diameter. A pre-hold horizontal swipe cycles instead; a vertical move, second finger, cancellation, actual capture loss or Escape cancels. Ignore bubbled child implicit-capture loss on transfer to the main surface.
- Settings also provides Position/Instrument selectors plus Place gauge as a keyboard alternative, and Arrange by dragging for immediate drag without holding. Done exits arrange mode. Layout edit outlines exist only during arrangement.
- Independent slots may display the same telemetry. Namespace SVG IDs by slot and broadcast each live reading to every corresponding copy, including an enlarged live detail. Never let duplicate IDs freeze a second face.
- Layout and lists persist in localStorage key `mx5-study-layout-v2`, with one-time migration from v1. They are prototype browser preferences, not a production settings backend.
- **Settings → Reset gauge layout** restores all five default positions, current dial selections and default swipe lists in one action. It exits arranging. It does not reset units, driving mode, lighting, drive playback or data-availability review fixtures. There is no reset button on the dashboard. Reset demo remains the separate playback action.
- With a custom list, selecting choices follows Settings catalog order. Allow one to four unique choices; reject zero or five. Placing a dial ensures it is in that slot's list, trimming to four. The `?layout=power` development review preset adds power only if it is not already visible, preserving a saved swap.

## Estimated HP + torque visualization

A black small dial uses the same bezel, diffuse glass and phone-motion-only lighting as the accepted console. EST is persistent. HP number/caption and left segmented arc are red #E7584F. TQ · LB-FT number/caption and right arc are yellow #FEE678. Revision 26 updates these colors from the earlier blue/lavender pairing. Each arc has 12 segments inside the lens at radius125, 7.5° per segment in a10° pitch. Both fill continuously with fractional segments; the display scale is 0–200 HP and 0–200 lb-ft. Dial resizing preserves the two values and arcs; tap to inspect details.

**The mock's numbers are simulated estimates, not measured output or a validated vehicle estimator.** It interpolates an illustrative torque-vs-RPM fixture, scales by mock throttle and derives HP = torque(lb-ft) × RPM / 5252. This formula relates the two displayed quantities; the throttle scaling is only an animation fixture. Do not copy that fixture into production as a calibration or claim crank/wheel power accuracy. No external lookup is needed to render this prototype and none establishes actual ND1 sensor support.

Power data preview in Settings switches to Unavailable: both values become dashes and both arcs clear. Valid zero remains zero. Production must validate whichever estimator is selected against real data, track source/time/freshness/confidence, distinguish crank/wheel output and label estimated values. Gear/clutch/transient/coasting/disconnect validity requirements belong to that estimator; the prototype does not implement them. It never presents its output as measured horsepower.

## Verification

67 automated checks cover existing scope plus power math/invalid states, five-slot duplicates, deck validation/cycling, whole-stack swaps, Settings reset, hold/drag/swipe ownership, actual capture loss versus child capture transfer, cancellation/multitouch and page navigation separation. Browser review exercises center and mini swipes, duplicate speed copies, footer window swipes, swapped medium/small sizes, saved layout, Settings reset and power missing/detail states. Physical iPhone finger behavior and mounted readability remain device validation tasks.
