# Selected navigation B — revision 28

The user selected **B / Recessed graphite** from MX5_Three_Circular_Button_Styles_Review.html. It is now implemented and supersedes the earlier colored medallion and semicircle proposals. Earlier proposal files are historical references; use this selected finish for the build.

## Accepted appearance and placement

The user supplied the original pictograms in Mode icons-html.zip: steering wheel for Driving, engine block for Engine, stopwatch for Session, friction circle for Dynamics, and racing line for Drive School. Editable SVGs and their catalog are in assets/mode-icons. The export's vendor runtime and external font are not required. SVG geometry and detail colors are retained; scoped CSS hides the faint original reflection path in the selected matte treatment.

Each circular face is 64.4 px across (15% larger than the accepted 56 px baseline), with 2.3 px padding and a slim graphite rim. The rim uses linear-gradient(145deg, #87938f, #273131 35%, #111a1b 70%, #566560); the face uses radial-gradient(ellipse at 45% 20%, #25312e, #0b1213 78%). A 2.3 px lower accent follows the destination: Driving #E78A7E; Engine #FEE678; Session #FC9F51; Dynamics #95C9DD; Drive School #60B788. Colored details inside the pictograms retain the user's original colors. Styling is scoped to navigation controls and does not recolor telemetry needles, bars or reflections.

Left and right circles sit at the lower outside corners, 8 px from each edge in the locked 874 × 402 review frame. Each semantic button has a 92 × 64.4 px hit rectangle covering the 64.4 px circle and adjacent direction chevron. The right button aligns its circle to the right. Actual environment safe-area insets are respected through max(8px, env(...)). The selected positions and proportional gauge sizes are retained. Production must verify actual mounted-device safe areas and reach.

The five global page dots form a vertical column at the middle-right edge: 16 px right inset (or actual safe area), top 50%, translated vertically by −50%, 5 px dot diameter and 8 px gaps. In the review frame the column spans y172.5–229.5 and x853–858. Exactly one dot is yellow; inactive dots are gray. Inside-dial carousel dots are unchanged.

## Navigation behavior

Buttons identify the **destination** window, not the current one. The existing cyclic order remains Driving → Engine → Session → Dynamics → Drive School → Driving. Left opens the previous window and right opens the next. The icon, accent, title, accessible label and global active dot update immediately. Labels read “Previous window: [name]” / “Next window: [name]”. Button nodes stay mounted so keyboard focus survives a page change.

Native button activation supports click, tap, Enter and Space. Space on a window button must not trigger the global demo play/pause shortcut. Swipes starting on a button are excluded from page-swipe ownership, preventing a swipe release from navigating twice. Gauge dialogs remain modal. Main-page dial carousels, hold/drag stack swaps, footer page swipes, Settings reset, phone-motion-only lighting and telemetry behaviors remain.

## Verification

Two new model tests cover cyclic destination mapping, wrapping, round-trip directions and invalid-state fallback; all 69 automated tests pass. Browser checks traverse all five windows with clicks, validate destination symbols and active dots, exercise Enter/Space without toggling playback, and check footer/dial swipe ownership. The source includes a selected-design reference at dist/navigation-proposal.html, rebuilt with scripts/build-navigation-proposal.py. Physical iPhone/Safari finger testing and mounted-device ergonomics remain device validation work.
