# Roadster Console for iPhone

Shows the approved dashboard full screen in landscape. The gauges show either the simulated drive
from the web mock or, through an OBDLink CX, the car: choose in Settings → Gauges show. The car side
has only been tried on a pretend car so far, so none of its readings are confirmed.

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
  tilt. Location is asked for at launch, refreshed each time
  the app opens, and stays on the phone. After sunset the reflections are off.
- Keeps the screen awake while the app is open.
- Runs at up to 120 frames a second, and slides from window to window.
- Has turned-metal rims, ridged needles that catch the sun, and shift lights that
  shine brighter than the rest of the screen.
- Offers three backgrounds in Settings: matte, suede, and a simulation of Mazda's Soul Red Metallic paint.
- Works offline, and remembers theme, background, speed units, reflection settings, driving mode and gauge layout.
- Has an ordinary iPhone settings page, and moves the window dots to the left edge when the front
  camera is on the right.
- Moves the four corner buttons in from 8 to 15 px so the display's rounded corners do not clip them.
- Always says at the bottom whether the gauges show the demo or the car.
- With the car, shows a dash for anything the car does not send and takes G-force from the phone's own sensors.
