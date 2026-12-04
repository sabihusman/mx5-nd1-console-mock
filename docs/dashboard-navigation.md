# Current revision27 — selected B navigation

Recessed graphite circular destination buttons at the lower outside corners are implemented. Global page dots now form a vertical middle-right column. Read selected-graphite-navigation.md for current placement,keyboard/click ownership and destination semantics. Earlier dot placements below are history.

# Current navigation — revision 25

Main-page dial swipes now cycle the addressed gauge stack. Bare-console/footer swipes change windows. Other windows retain full-surface page swipes. Hold and drag swaps whole stacks; dots inside each dial indicate its choices. Settings → Reset gauge layout restores all five default stacks. Read gauge-carousels-and-estimated-power.md for the current interaction contract. The earlier revisions below document history; their claim that a main-page gauge swipe changes the page is superseded.

# Dashboard navigation — revision 18

Five persistent dots appear on all five windows at the same bottom position. Exactly the current window is yellow; others are grey. The accessible label names the current window and its position. Dots remain passive indicators; arrows, keyboard, drawer and swipes navigate. Footer text in Engine, Session and Drive School moves up 7 px to give the dots clear space. Gauge sizes/coordinates are unchanged.

Replace the old touchstart/touchend background-only handler with one Pointer Events gesture across the main dashboard, including touch gestures beginning on a gauge or the readout strip. Swipe left advances one window, right goes back one; preserve existing cyclic order. A deliberate horizontal drag needs 40 CSS px; a quick flick may qualify from 24 px within 220 ms at at least 0.25 px/ms. Require horizontal travel greater than 1.25 × vertical travel. Lock direction after 12 px and capture the pointer so crossing lens boundaries remains reliable. Vertical intent, cancellation, lost capture and multi-touch never navigate.

A swipe cancels tap-to-enlarge and suppresses its synthetic follow-up click for 500 ms, so it never opens a gauge or skips an extra page. A fresh primary pointer-down clears click suppression so a deliberate tap immediately after a swipe is accepted. One completed gesture changes at most one window. Ordinary small taps still enlarge. Horizontal touch, pen and mouse swipes can start on a gauge or the bare console. Pointer movement never sets lighting targets; phone motion is the only dynamic lighting input. The enlarged dialog, open control drawer, buttons, links, inputs and the Drive School rotary selector are excluded. The rotary selector retains its own left/right mode gestures. Existing reflections, telemetry, five-second return, no X button and pointer focus behavior remain.

Automated checks cover directions, fast flicks, tremor, vertical/diagonal rejection, cancellation, invalid samples and gesture ownership. Browser review checks all five indicators and desktop console drags. Actual iPhone/Safari touch performance still needs physical-device validation.

## Revision 23 — touchscreen capture handoff fix

Touch browsers implicitly capture the pointer on the hit gauge/SVG. After horizontal intent locks, main explicitly captures it. The old lostpointercapture handler saw the child’s bubbled loss and cancelled the page gesture. Desktop mouse testing did not expose this implicit-capture sequence. Ignore child capture-loss events when the pointer transfers to main. Cancel only when main itself loses capture and no longer owns that pointer. Clear gesture state before normal release. Do not change thresholds, page order, gauge geometry, lighting, tap enlargement or knob ownership.

Six event-wiring regression tests run the actual production handlers through child-to-main capture transfer, left/right gestures, true surface capture loss, vertical/cancel paths, synthetic click suppression with the next tap accepted, control/dialog exclusions and multi-touch. Three failed against the old handler; all six pass after the fix. The full suite now has 52 passing tests. Browser mouse gestures still traverse all five pages with matching dots. Actual iPhone/Safari finger verification remains a physical-device check.

When reviewing inside the HTML handoff, first enable Use interactive demo. Its lock deliberately lets the long handoff document scroll; the standalone hosted demo has no activation lock.
