# RPM shift ring — revision 21: animated fill, 500 RPM green window, red overrun

This revision supersedes revision 20's fill-to-shift-threshold behavior, ice-blue leading bars, variable-width windows, hysteresis extending green outside the window, and lack of an overrun color. Keep the approved 18 discrete segments just outside the upper tachometer bezel, all gauge geometry, Luce materials/reflections, five windows, navigation and separate clutch cue.

## Fill and animation

Map the ring to actual RPM across the complete 0–8,000 tachometer scale: progress = clamp(18 × RPM / 8,000, 0, 18). At 4,000 RPM nine bars are filled; at 6,000 RPM thirteen and a half; at 8,000 all eighteen. Fill is independent of driving mode, so reaching a low ECO threshold never saturates the ring. Fractional progress fills the current bar continuously using normalized SVG path length and stroke dasharray; each completed bar remains full. Use 90 ms linear dash transitions and 100 ms color transitions. Unfilled track outlines remain dark. Yellow is the ordinary color throughout; there are no blue leading bars.

The normal synthetic drive starts playing, including when reduced motion is requested. Reduced motion affects decorative transitions and the green pulse, not the changing telemetry or bar values. The explicit transition-comparison URLs still start paused for fair comparison. The drawer's Animated RPM sweep is a real 12-second 800→7,200 RPM sweep, not a static sample. It updates from wall-clock time while live-loop playback is paused; its badge says RPM SWEEP. The live loop has a separate Play/Pause control.

## Exact mode windows and overrun

| Preference | Green window (exactly 500 RPM) | Yellow grace above green | Red begins |
| --- | --- | --- | --- |
| ECO | 2,000–2,500 | above 2,500 through 2,750 | above 2,750 |
| CITY | 2,750–3,250 | above 3,250 through 3,500 | above 3,500 |
| PERF | 5,800–6,300 | above 6,300 through 6,550 | above 6,550 |

ECO retains its original scoped band; CITY uses a centered 500 RPM subset of the original 2,500–3,500 band; PERF uses a 500 RPM window ending at the scoped 6,300 working-band ceiling. These are initial visualization settings, not measured optimal shifts or factory ECU recommendations. Production uses verified/calibrated mode profiles and the original context/confidence requirements. No real vehicle inference, scoring or sensor system is added.

Within the inclusive green window, the filled portion turns green (#60B788) and pulses over 750 ms between opacity 1 and 0.4. Reduced motion shows steady green. The filled length still represents actual RPM: green does not force all eighteen bars on. Green never extends outside the 500 RPM window. In the 250 RPM grace above it, the filled portion returns to yellow. More than 250 RPM above the upper bound, the filled portion becomes a clear warning red (#E7584F), steady rather than flashing. As RPM falls back, color follows the same boundaries. No change is made to scoring, gear labels or telemetry.

## Context and clutch independence

Allow shift/late colors only with confirmed forward gear 1–5, speed >1 mph, throttle >5%, brake <=5 in the synthetic demo, clutch released, no neutral and no pending/unknown gear. Clutch-in, unresolved gear, neutral, sixth gear, stopped/braking/coasting contexts suppress both green and red; yellow RPM growth remains contextual. Missing/nonfinite/invalid RPM clears active fill.

The needle stays yellow during a green ring cue. Clutch-in separately turns the needle blade and gear dash green while ring alerts are suppressed. The ring never changes the yellow rev-match score. Pending gear retains its existing dash until resolved; confirmed N retains existing behavior.

## Layout, enlargement and review

Preserve radius158 in the bezel's 300-unit SVG, sweep −80° to +80°, eighteen 6.9° bars, track width7.4 and bar width5.2. Ring overflow is intentional outside the glass but bounded within the fixed 874×402 phone canvas. It remains clear of neighboring gauges. Balloon lift clones the entire bezel and ring, namespaces SVG IDs and keeps bar state live.

Drawer review options: Live drive, Animated RPM sweep, In 500 RPM shift window, Past window · red, Clutch pressed. Mode is the persisted ECO/CITY/PERF preference in Drive School. Static fixtures pause and provide consistent synthetic RPM, speed and gear; sweep animates by wall-clock time. Playing, scrubbing, reset, blip or the Dynamics turn sample clears fixtures and restores the live synthetic loop. These are review controls only.

## Validation

Ten ring tests cover exact 500 RPM bands, every green boundary, exact 250 RPM overrun margin, mode-independent full-scale fill, fractional bar growth, invalid values, context suppression of both alerts, animated sweep progression and per-mode fixtures. All previous 36 checks remain. Browser recording verifies actual yellow growth, green passage and red overrun; static browser screenshots cover all modes and clutch/neutral/enlargement states. Physical iPhone/Safari and on-car validation remain separate.
