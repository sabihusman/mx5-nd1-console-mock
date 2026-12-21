# MX-5 Console for iPhone

A demo app that shows the approved dashboard full screen in landscape, with the simulated
drive from the web mock. It does not connect to a car: every reading is synthetic.

The app bundles `../dist/dashboard.html` as it is, so a design change there reaches the app
the next time it is built. Nothing in this folder holds a second copy of the design.

## Run it

Open `MX5Console.xcodeproj` in Xcode, pick an iPhone simulator and press Run.

For a real iPhone, create `Config/Local.xcconfig` (git-ignored) containing
`DEVELOPMENT_TEAM = ` and your team ID, then pick the phone and press Run.

`project.yml` generates the Xcode project. After changing it, or adding a file, run `xcodegen` here.

## What the app adds to the web page

- Fits the 874 x 402 canvas to any iPhone without changing its layout.
- Drives the glass reflections from the real sun: this iPhone's location, clock, compass and
  tilt. The gauge readings stay simulated. Location is asked for at launch, refreshed each time
  the app opens, and stays on the phone. After sunset the reflections are off; the Light source
  slider in settings previews another time of day, and "Live time" returns to the clock.
- Keeps the screen awake while the app is open.
- Works offline, and remembers theme, mode and gauge layout.
- Insets the settings drawer, and moves the window dots to the left edge when the front
  camera is on the right, so the camera covers neither.
- Moves the four corner buttons in from 8 to 15 px so the display's rounded corners do not clip them.
- Shows "Simulated drive · not connected to the car" for five seconds at launch.
