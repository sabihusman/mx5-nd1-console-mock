# Decisions

Decisions about the iPhone app, newest last. Design decisions stay in `docs/readable-revision-31.md`.

## 2026-12-23 · Native app plan

- **Native SwiftUI app** in `ios/`, replacing the web view that shows `dist/dashboard.html`. The web view stays until the native screens match the design, then goes.
- **Still a demo.** Gauge readings are simulated. Real car data waits for an OBDLink and a check in the car.
- **Real sun reflections stay:** the phone's location, compass, tilt and clock drive them.
- **Build order:** 1 project setup; 2 simulation and rules; 3 Driving window's main dials; 4 other dials and windows; 5 gestures; 6 reflections; 7 settings, Light theme and accessibility; 8 TestFlight.
- **No SwiftData yet.** The web app saves only theme, driving mode and dial layout, so `UserDefaults` is enough, using the web app's names and values. SwiftData comes in when there are trips to record.
- **Settings do not transfer from the website.** An app cannot read a browser's saved data.
- **Design-review controls** (sample warnings, unavailable readings, shift samples) are for debug builds only.
- **Bundle ID** is `com.sabihusman.mx5console`. The public name is still open; choose it before TestFlight and avoid leading with Mazda's "MX-5".
- **TestFlight waits** until the paid developer membership is active.

## 2026-12-23 · Website deploy skips app-only changes

`pages.yml` ignores pushes that touch only `ios/`. It is the repo's only workflow, so the app is built and tested on the Mac, not in CI.

## 2026-12-23 · Simulation and rules ported to Swift

- `ios/App/Core/` holds the simulated drive, shift lights, rev-match and mode scores, warnings, needle motion, dial layout rules and the wording of every reading.
- **The web app's own script produces the expected answers.** `ios/Tools/make-fixtures.cjs` runs it unmodified against a stand-in page and records the results; the app's tests replay the same steps.
- **Numbers round the way JavaScript rounds**, so both apps show the same digits.
- **Design-review samples were not ported.** Unavailable readings still show a dash.
- The dial-turn, enlarge and reflection maths come with their own steps.

## 2026-12-23 · Main Driving dials drawn natively

- `ios/App/Dashboard/` draws speed, RPM, G-force, the shift lights and the faceplate with SwiftUI, from the web design's own shapes, colours and positions.
- **Looks are tested.** `LookTests` stops the web page and the native window at the same instant under the same light, checks the readings agree, and compares the pictures.
- **Readings refresh about 20 times a second and needles move every frame**, as on the web.
- **The light on the glass is fixed** at early afternoon until the reflections step.
- **The app still opens the web page.** Debug builds show the native window when launched with `-MX5Native YES`.
- The dots at the bottom of each dial come with swiping, since they show what a swipe turns to.

## 2026-12-23 · All five windows drawn natively

- Engine, Session, Dynamics and Drive School join Driving, with all 14 dials, the footer, corner buttons, window dots, mode knob and warnings. The corner buttons change window; swiping comes with the gestures step.
- **Corner buttons sit 15 points in**, clear of the screen's rounded corners, and the window dots move to the side away from the front camera.
- **The Drive School score dial is a true circle.** Safari's engine draws the web one slightly taller than wide, and leaves out its needle's shadow; the app follows the design instead.
- **The driving mode is remembered** under the web app's name, `mx5-study-mode`.
- **Smoothness and coasting are the web design's fixed sample figures**, as before.
- **The settings button does nothing yet**, and the sun compass is fixed until the reflections step.
- For checking looks, debug builds accept `-MX5Window engine` and `-MX5Warning coolant` (or `voltage`).

## 2026-12-24 · Swiping, enlarging and rearranging dials

- Swiping a Driving dial turns it on a drum to the next in its stack. Swiping anywhere else, or on any other window, changes window. Tapping a dial enlarges it for five seconds. Holding a Driving dial lifts it, and dropping it on another swaps the two stacks.
- `DialStage` handles every touch; the thresholds and motion maths live in `ios/App/Core/` and are tested against the web app's own functions.
- **The layout is remembered** under the web app's name and format, `mx5-study-layout-v2`.
- **The turning dial keeps its perspective.** Chrome draws the web version that way; Safari's engine drops it, so those picture tests allow a larger difference.
- **An enlarged dial keeps its usual glass.** The web page switches to a flat colour there, which shows as a small jump.
- **A turning tachometer keeps its shift colour.** The web page drops back to yellow until the turn ends.
- **Lifting and dropping a dial gives a light tap** on phones, which the web page cannot do.
- **With VoiceOver on, an enlarged dial stays open** until closed. Reduce Motion skips the animations.
- Choosing dials from lists and restoring the standard layout come with the settings step.

## 2026-12-24 · Real sun reflections drawn natively

- The clock, the phone's place, its compass and its tilt decide where the light sits on the glass and what the sun compass shows. The sums live in `ios/App/Core/SunLight.swift` and are tested against the web app's own functions, including a phone being turned and tipped.
- **Location stays on the phone.** `PhoneSky` asks for one approximate position each time the app opens and never sends or saves it. If permission is refused, the web design's default place (40°N 95°W) is used, so the sun may be in the wrong part of the sky.
- **Reflections switch off at night**, as in the web design.
- **Without a compass, as in the simulator,** the simulated drive supplies a heading.
- **The screen stays on while the native console is open**, as the web wrapper already did.
- **Not yet checked on a real phone:** that the compass, tilt and highlight move the right way.
- For checking looks, debug builds accept `-MX5Date 2026-06-21T20:20:00Z`.

## 2026-12-24 · Settings, Light theme and accessibility

- **The top-right button opens the settings**: theme, speed units, each Driving position's dials, arranging by dragging, reflection strength, the sun compass, and restarting the simulated drive or trying a downshift. It is an ordinary iPhone settings page, so it follows the phone's text size and VoiceOver.
- **The Light theme follows `assets/themes/light.css`** and is compared with the web page picture for picture, like the Dark one. Colours that differ between themes are written as pairs, `Color(dark:light:)`; lettering, lines and lamps change differently, so `Luce` keeps them apart.
- **Two warnings stay clearer than on the web in Light:** the dial with the problem keeps its red ring, and the red trip dial keeps white lettering.
- **The theme is remembered** under the web app's name, `mx5-study-theme-v1`. Speed units, reflection strength and the compass choice are remembered too, which the web app does not do; their names (`mx5-study-unit`, `mx5-study-reflection`, `mx5-study-compass`) are the app's own.
- **Swipe choices keep the order they are added in.** The web page puts them back in its list order.
- **Left out of the settings:** pausing and scrubbing the demo, manual light controls, live time (always on) and the web's sample-data switches. Debug builds keep the warning sample.
- **VoiceOver** can turn, enlarge and swap dials, hears each window's name, messages and warnings, and is told where the sun is. The dash itself keeps its fixed size; holding a corner button with very large text on shows it enlarged.
- Debug builds accept `-MX5Theme light`.

## 2026-12-24 · The native dashboard is the app

- The app now opens the SwiftUI dashboard, in every build. The web wrapper and its bridge scripts are gone from the app, which no longer contains or runs any web page.
- **The web design stays the reference.** `dist/dashboard.html` is bundled with the tests only, where `ios/Tests/WebPage.swift` loads it for the picture comparisons.
- **Settings made in the old wrapped version start afresh.** They lived in the web page's own storage, which the native app cannot read.
- Next is TestFlight, once the developer membership is active and the public name is chosen. Real-phone checks wait for the same approval.

## 2026-12-24 · Roadster Console

- **The public name is Roadster Console**, chosen by the owner. It does not lead with Mazda's model name. The bundle ID stays `com.sabihusman.mx5console` and the Xcode project keeps its name; testers see neither.
- The first TestFlight version is 1.0, build 1. Every later upload needs a higher build number (`CURRENT_PROJECT_VERSION` in `ios/project.yml`).
- `ios/App/PrivacyInfo.xcprivacy` tells Apple that the app keeps settings on the phone and collects nothing. Update it if that ever changes.
- A TestFlight build expires 90 days after its upload.

## 2026-12-24 · For the owner only

- **The app is no longer going to friends**; the owner is its only user. No external TestFlight group, Apple review or public link is needed.
- **Installing straight from the Mac is the simplest route.** That copy is signed for a year, while a TestFlight build expires after 90 days. Build 1 stays in App Store Connect unused unless wanted.

## 2026-12-24 · Windows slide across

- **Changing window slides the dials and the bottom readings across**, at the owner's request; the web design switches at once. The faceplate and the controls round the edge stay still.
- **A swipe on the dash moves the window with the finger.** Letting go early slides it back; how far or fast a swipe must go is unchanged.
- **The slide has weight:** it gathers speed, glides and settles over about 0.7 seconds without a bounce, and a swipe passes on its speed. `DialStage.slidePull` sets it; lower is slower and heavier. The first version, 0.4 seconds from a running start, felt too light.
- Pressing again part way carries on from where the windows are. Dials cannot be touched while they slide.
- With Reduce Motion on, windows still switch at once.
- Judge the smoothness on a phone, not in the simulator, which drops most frames.

## 2026-12-24 · Listening to the car

- **The adapter is an OBDLink CX**, chosen over the WiCAN PRO, whose raw Bluetooth mode is still beta. It is ordered, not yet tried. The OBDLink MX+ was ruled out: a home-made iPhone app would need the maker's permission.
- **Settings → Car connection** connects, shows each reading as it arrives, and measures how well the adapter keeps up. This is the first test in the car. The gauges still show the simulated drive.
- **The app only listens.** `STCMM 0` stops the adapter acknowledging the car's messages, and no command asks the car for anything. A test holds the app to its list of commands.
- **The adapter works in its raw CAN mode (`STP 31`)**, because the ordinary diagnostic mode can alter raw messages. Commands come from the maker's reference manual, revision F.
- **Only 11 kinds of message are let through**, to spare Bluetooth. The one carrying the VIN is not among them, and "Share these results" contains nothing personal.
- **The readings' formulas come from other cars** and are unproven on the 2016 one: github.com/gitgc/mx5-miata-nd2-obd-can (MIT, 2020-2021 cars) and github.com/takakka/CAN_DBC_MAZDA_MX-5_2015 (CC BY 4.0, a 2015 car). Both clutch signals and both gear signals are shown, to find out which this car has.
- **"Keeping up"** means that over 20 seconds or more at least 90 of the 100 RPM messages a second arrived, with no pause above 0.15 seconds and nothing lost or damaged. It cannot measure the delay from car to phone.
- **Leaving the app disconnects**, after telling the adapter to stop, so that it can sleep and spare the car's battery. Coming back connects again.
- Readings the car does not broadcast, such as battery voltage, are left for later: asking for them interrupts listening.
- Bluetooth cannot run in the simulator; debug builds accept `-MX5Car pretend`, which makes up a car.

## 2026-12-24 · The gauges can show the car

- **Settings → Gauges show** picks Demo or Car, and is remembered. Choosing Car connects, starts a new trip and connects again whenever the app opens. A line at the bottom always says which is on show, and that the car's readings are not checked yet.
- **Only a pretend car has driven the gauges so far.** Every rule below needs the real car.
- **Nothing is made up.** Anything the car does not send is a dash: engine load, battery voltage, fuel economy, range, horsepower and torque, ignition, airflow, air/fuel, oxygen sensor, lambda and oil. Fixed sample figures appear only in the demo.
- **An old reading never stays on show.** It turns into a dash after 1 second without a new message, or 5 for coolant, intake air and fuel. With no engine messages at all, a yellow "No car data" banner says why.
- **The needles chase the newest message** instead of the number on show, which changes 20 times a second.
- **The gear is worked out from revs and speed**, once they fit for 0.15 seconds; the car's own gear signals are not trusted yet. Neutral is only claimed when the car stands still with the clutch out and the engine running. Reverse shows a dash.
- **The gearing is the published one** (5.087, 2.991, 2.035, 1.594, 1.286, 1.000, final drive 2.866, 205/45R17 tyres), not the handoff's top speeds of 37 to 168 mph, which are up to 16 percent off and would give the wrong gear. The app then trims it by up to 7 percent to fit the car.
- **Downshifts are graded as the scope describes**, against the revs the new gear needs when the clutch comes up, 0.35 seconds later. Only revs raised with the accelerator count as a blip, because a slowly released clutch also drags the engine up to the right speed. Without a blip, the lowest revs count.
- **The clutch counts as pressed if either clutch signal says so**, until the parked test shows which one this car has.
- **With the car, the Drive School dial shows the rev-match average**, with the latest score beside it. The mode score needs smoothness and coasting, which are not measured yet.
- **G-force comes from the phone**, corrected for how far it leans. It assumes the screen faces straight back; a phone turned towards the driver mixes cornering with braking. The dot moves the way the car speeds up.
- The trip lasts until the app is closed or a new trip is started. Trips are not saved.

## 2026-12-24 · Smoother and richer graphics

- **The owner asked for more texture, smoother motion and all five upgrades of the audit.** The web design is still the reference for layout, colours and readings, but its flat brushing, rims, needles and lamps are no longer matched line for line.
- **The app runs at 120 frames a second** where the screen can. It drops to 60 while iOS reports the phone as hot.
- **All five windows are drawn once and kept.** Sliding moves the finished pictures; before, both windows were drawn again on every frame of a slide.
- **Dials take turns showing new readings**, a few in each frame, because drawing them all at once made that frame late. Every dial still changes about 20 times a second, and the needles and shift lights are not held back. Windows out of view are not fed at all.
- **Shadows, rims and reflections are drawn once and then only moved or turned** as the light changes. Keep it that way: a blur or gradient that depends on the light or on a reading is worked out again every time. Only the parts that follow the light read it; reading it higher up checks the whole dial for changes.
- **A dial's face is drawn again only when something it shows has changed**, not each time a reading arrives. Each drawing lists what it shows (`ReadingCanvas`); `KeptDialTests` fails if something is left off the list, because that dial would then show an old reading.
- **The faceplate is real brushed metal**, made by the app when it opens (`BrushedMetal.swift`), so no picture file is needed. The owner asked for a sharper one: each scratch is one screen pixel thick, and the sheet is as large as the screen, so it never repeats.
- **The brushed metal was replaced the same day**; see the next section.
- **Everything is drawn with a dot for every pixel of the screen**, at the owner's request. `SharpnessTests` measures every layer of every window, also with a dial enlarged.
- **Rims are turned metal** with fine grooves and a polished inner lip. **Needles have a ridge:** the side facing the sun shines and the other is shaded, and the shadow always falls down the dial.
- **The glass reflection is brightest along its curved edge** and thins out towards the rim.
- **The shift lights are bright lamps without a halo**, at the owner's request: a first version glowed onto the metal round them. They come on at once and fade over 0.12 seconds.
- **They shine brighter than white on the rest of the screen:** four times in daylight and twice otherwise. The screen gives extra brightness only when asked (measured on the owner's iPhone 17 Pro: four times within a third of a second), so the lamps ask for a quarter more than it gives until they get there. They do not ask for it all at once, because on a screen that cannot go that far every colour would turn white. This needs iOS 26 and a screen that can do it. Without the phone's location they count it as night, and while the phone is hot they are no brighter than the rest.

## 2026-12-24 · Choosing the background

- **The settings offer matte, suede and Mazda's Soul Red Metallic, starting with matte.** The owner did not enjoy the brushed metal, looked at six materials on the dashboard and picked matte, suede and a general metallic paint. Soul Red Metallic then took that paint's place. Leather, carbon fiber and the brushed metal were left out.
- **Each has a dark and a light finish** that goes with the theme. The choice is remembered as `mx5-study-background`, a name of the app's own. A saved choice that no longer exists becomes matte.
- **They are pictures as large as the largest iPhone's screen** (2868 x 1320), shown one dot to a pixel; a smaller iPhone shows the top left part. `ios/Tools/MakeBackgrounds.swift` draws them, so they are the project's own work and need no licence. They are not photographs of real parts.
- **The small lettering must stay as readable as on the web design's metal** (a contrast of 4.2), which `BackdropTests` measures.
- **Soul Red Metallic is a simulation, not Mazda's color data.** The owner's car is red, and dealer listings give a 2016 car as Soul Red Metallic (41V). The later Soul Red Crystal (46V) was drawn too, and the owner chose the car's own red.
  - *From Mazda's own paper on Soul Red* ("Development of SOUL RED", Mazda Technical Review No. 30, 2012, pp. 83-87): bright aluminum flakes lying flat under a translucent red layer, two color layers of 12 microns each on its test panels, a vividness (C\*) of about 80 in the highlight and 34 in the shade in one chart, and about 87 in another. The drawn pictures give 78 (Dark) and 89 (Light) in the highlight, 38 and 44 in the shade.
  - *Judged by eye against press photographs of the cars*: the hue, the overall brightness, how fast the light falls away, and the size of the flakes (14 microns, because a 2017 article gives 12 to 15 for Crystal). No hex, RGB or L\*a\*b\* value was found.
- **Soul Red is red in both themes**, brighter in Light. Its colour depends on the light, so the light is part of the picture and the faceplate adds none. Lettering on it is always pale.
