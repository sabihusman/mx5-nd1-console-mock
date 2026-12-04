# Tap-to-enlarge transition — revision 15

Status: user selected A · Balloon lift. It is now the default for every circular gauge in the main demo and embedded handoff. B · Center glide remains an alternate preview.

## Selected A — Balloon lift

Grow the selected dial out of its original slot toward a nearby readable position, rather than immediately placing it in the center. Preserve its exact initial screen center and diameter in the first frame. Use uniform circular scaling and translation only; do not squash, stretch or rotate the contents. Opening duration: 560 ms. Grow to 103.5% at 80% of the animation, then gently settle to 100%. The destination stays near the source, clamped inside the phone’s safe region.

## Alternate B — Center glide

Move from the tapped dial’s actual position and diameter into the center of the usable phone area. Opening duration: 460 ms, smooth eased growth without overshoot. This keeps the side instruments especially easy to see around the larger central dial.

## Shared motion and visibility

Both transitions use a transparent overlay with no background blur and only an 8% black backdrop tint. Other dials and the satin console remain visible, though the enlarged dial can naturally cover portions behind it. Hide only the selected source while its live clone is lifted; reveal it atomically when the clone reaches the original slot. Enlarge the bezel padding proportionally so the initial frame exactly matches the original instrument instead of changing rim thickness abruptly.

Maintain the existing 5-second timer from opening. On timeout or early close, animate back to the source over 320 ms using the source’s current bounds. Early close during growth starts from the current interpolated transform, avoiding a jump to full size. Replay or switching preview options cancels and cleans up the prior animation. Page/unit/mode rerenders close immediately. Respect reduced motion by skipping the transform animation. Keep live readings, namespace cloned SVG IDs and preserve pointer-drag rejection and keyboard/Escape controls.

Targets in the fixed 874 × 402 phone canvas respect 59 px left/right and 21 px bottom review safe margins. Enlarged target diameter is up to 300 px. Opening/closing use transform animation rather than layout animation. The normal dashboard’s dial spacing and trip/rev-match design do not change.

## Review entry points

`transitions.html` is a standalone A/B comparison with option buttons and Replay. It uses the same inner dashboard source and an initially paused sample for a fair comparison. Tap any dial to try the selected motion. The comparison controls sit outside the locked phone canvas; the canvas scales uniformly if space is smaller.

Ordinary `/` now uses the selected Balloon lift and runs the simulated drive normally. Explicit `/?transition=balloon` or `/?transition=glide` starts a paused sample for comparison; those URLs do not alter the saved default. The compass remains deferred.

Run `python3 scripts/build-preview.py` after editing `dist/dashboard.html`. It builds both the standalone main demo and, when present, `scripts/build-transition-review.py`’s standalone comparison. The comparison also works offline and is embedded/downloadable in the handoff.

Revision 17: remove the visible X/close button from enlarged views. Tap the dial/backdrop, Enter/Space on the enlarged dial, Escape or five-second timeout to close. Pointer/touch focus restoration has no outline. Keyboard Tab navigation retains a subtle neutral-white focus indicator.
