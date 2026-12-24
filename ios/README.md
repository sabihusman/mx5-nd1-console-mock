# Roadster Console for iPhone

A demo app that shows the approved dashboard full screen in landscape, with the simulated
drive from the web mock. Every gauge is synthetic. Settings → Car connection can listen to the car
through an OBDLink CX, to test the link; the gauges do not use it yet.

The dashboard is drawn natively in SwiftUI and the app contains no web page. The approved web
design, `../dist/dashboard.html`, stays the reference: the tests compare the two picture for
picture, so a design change there has to be made in `App/Dashboard/` as well.

## Run it

Open `MX5Console.xcodeproj` in Xcode, pick an iPhone simulator and press Run.

For a real iPhone, create `Config/Local.xcconfig` (git-ignored) containing
`DEVELOPMENT_TEAM = ` and your team ID, then pick the phone and press Run.

`project.yml` generates the Xcode project. After changing it, or adding a file, run `xcodegen` here.

## How it differs from the web page

- Fits the 874 x 402 canvas to any iPhone without changing its layout.
- Drives the glass reflections from the real sun: this iPhone's location, clock, compass and
  tilt. The gauge readings stay simulated. Location is asked for at launch, refreshed each time
  the app opens, and stays on the phone. After sunset the reflections are off.
- Keeps the screen awake while the app is open.
- Works offline, and remembers theme, speed units, reflection settings, driving mode and gauge layout.
- Has an ordinary iPhone settings page, and moves the window dots to the left edge when the front
  camera is on the right.
- Moves the four corner buttons in from 8 to 15 px so the display's rounded corners do not clip them.
- Shows "Simulated drive · not connected to the car" for five seconds at launch.
