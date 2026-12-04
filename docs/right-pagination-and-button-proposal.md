# Right-side pagination, console growth, power colors and navigation proposal — revision 26

## Implemented in the current dashboard

- Global five-window dots are a horizontal row at the lower right on every window. Right inset is max(18px, environment safe-area inset, review safe-right 59px); bottom remains review-safe-bottom 21px +4px. Exactly one active yellow dot follows the current window. Inside-dial carousel dots retain their own positions and purpose.
- The review frame stays 874×402 CSS px. At landscape heights ≤600px, gauge rows, the Dynamics composition and Drive School composition use uniform CSS scale 1.035 about their centers. This scales width, height, type, circles and clearances together; no oval gauges or rearranged slots. Main-page footer height is now35px, removing the old49px height /14px bottom padding. Other footers no longer translate7px upward for the old centered-dot row. The stage permits painted content to extend into the prior inner margin without viewport clipping.
- Main large/medium/small painted dial diameters are approximately292.44/218.09/89.08 CSS px. Their original slot-coordinate system remains the model; the uniform composition scale is applied at the parent. Dynamics dial diameter is256.68px. Outer874×402 preview still scales uniformly to the available viewer. This is a design review target, not verified iPhone18 Pro hardware specifications.
- HP caption, number and left inner12-segment bar arc are red#E7584F. Torque caption, number and right arc are Luce yellow#FEE678. EST remains neutral. Both quantities are synthetic estimates, with all prior missing/zero behavior preserved. This replaces the revision25 ice-blue/lavender pairing.
- Toasts are pointer-transparent so feedback such as Reset gauge layout cannot block a footer swipe. Dial swiping, hold-and-drag swaps, five-second detail return, Settings reset and phone-motion-only reflections remain.

## Separate visual proposal — NOT implemented in the actual dashboard

`dist/navigation-proposal.html` presents five destination medallions and a Driving-window placement example. It is explicitly labeled as a proposal. Its medallions are decorative spans without page-switch handlers. Existing dashboard arrows are unchanged in the actual demo. Do not consider the proposal accepted until the user reviews it.

| Destination | Face color | Pictogram |
|---|---|---|
| Driving | #60B788 green | Speedometer |
| Engine | #FC9F51 orange | Engine outline |
| Session | #95C9DD ice blue | Trip/session clipboard |
| Dynamics | #B4A5DF lavender | Cross-axis movement |
| Drive School | #FEE678 yellow | Graduation cap |

Proposed actual touch-target diameter48px, graphite rim, soft static convex highlight, dark icon and small directional chevron. Place at the upper outside shoulders: x65px / right65px, y43px in the locked frame. The top toolbar stays separate. The shown Driving example has Drive School on the left and Engine on the right; if accepted, the destination icon/color would update on every page according to the existing cyclic order Driving→Engine→Session→Dynamics→Drive School→Driving. Shape/icon/direction communicate meaning in addition to color. Enlarged84px specimens are for inspection only. Actual mounted-phone reach, target spacing and touch behavior still require device validation; this proposal is not a certified driving-use control.

Rebuild the self-contained visual proposal with `python3 scripts/build-navigation-proposal.py` after updating the current inner dashboard. It embeds current source but does not change its navigation controls.
