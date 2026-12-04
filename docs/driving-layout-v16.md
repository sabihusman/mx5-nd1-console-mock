# Main Driving window: gauge sizes and page dots — revision 16

Only the first (Driving) window changes. Other windows retain their geometry, footer and appearance. Preserve all telemetry, Luce palette, reflections, five-second Balloon lift and gestures.

Match the second (Engine) window at the fixed 874 × 402 canvas: main tachometer diameter 282.546875 CSS px, medium speed/G-force diameter 210.71875 CSS px. Main gauge bottoms remain aligned. The row is 748 × 282.546875 px. The small Trip Summary and rev-match dials grow by the tachometer ratio (282.546875 / 260 = 1.08672), from 72 to 78.24375 px. Do not enlarge text separately or alter inner dial proportions.

Recompute symmetric auxiliary positions by intersecting circles around the neighboring main gauges. Keep each mini-to-main geometric gap at 24 px (approximately 20 px between the outer 2 px outlines). Trip left/top relative to the row: 159.253700004 / −2.411839877 px; rev-match: 510.502549996 / −2.411839877 px. RPM left: 232.7265625 px. Mediums anchor to either row edge and share the bottom baseline. Focused Driving uses identical geometry.

Add a centered row of five small round page indicators below the Driving readouts. First dot yellow; four other dots muted grey. Dots are passive position indicators, not small touch targets. They appear only in the first window as requested. Arrow, drawer and background swipe navigation remain available. Accessible label: Window 1 of 5: Driving. Allocate a separate 14 px footer line so dots do not overlap readings; maintain 21 px bottom review safe area.

The device canvas remains fixed, uniformly scaled in smaller viewers. Verify actual iPhone/Safari fit separately before production.

## Revision 17 supersedes small-dial dimensions

Increase both Driving mini diameters by exactly 10% from 78.24375 to 86.068125 CSS px. Keep main/medium sizes, baseline and footer unchanged. Recompute symmetric positions to retain all four 24 px geometric gaps: Trip left 154.087932406 px; rev-match left 507.843942594 px; both top −11.788738999 px relative to the row. Explicit width/height preserve circles. The two outer outlines still leave approximately 20 px visible material. Remove the visible enlarged-view X and the yellow focus ring after pointer/touch return; retain keyboard focus visibility in neutral white and all alternate close methods.

## Revision 18 navigation supersedes first-window-only pagination

Five position dots now remain visible on all windows and highlight the active window. Horizontal touch swipes can begin on a gauge or the readout strip; the rotary selector and controls keep their own gestures. Gauge geometry remains revision 17. See dashboard-navigation.md for thresholds, cancellation and gesture arbitration.
