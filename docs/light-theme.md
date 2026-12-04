# Optional light appearance · revision 30

Dark is the default. The existing dark CSS and simulation/rendering script are retained without changes. A fixed paused Driving-frame comparison was pixel-identical before and after adding the theme. Settings gains Appearance → Theme, with Dark and Light choices. The explicit choice is stored under mx5-study-theme-v1; missing, invalid or inaccessible storage defaults to Dark. No automatic OS-theme selection is used.

Light follows the user's first accepted proposal: satin aluminium console, warm ivory faces, graphite typography, burgundy RPM needle, orange speed needle, green fuel markings, yellow Rev Match and Drive School faces. Readability adaptations use dark amber for yellow text on ivory, deeper green for labels and clutch state, and darker cyan/lavender for backpanel text. The estimated HP/torque dial keeps a dark inset face so its red/yellow channels remain visible. The red ND1 car is retained.

Light CSS is isolated in assets/themes/light.css and every rule requires html[data-theme="light"]. build-preview.py embeds it and scripts/theme-controller.js into the standalone demos. Theme selection changes only appearance, without resetting the selected page, simulation, gauge choices, preferences, or lighting settings. Existing five-second detail, phone-motion reflection handling, clutch gear dash and shift-band calculations continue to operate.

All five windows share the theme, including backpanel signals, destination controls, page dots, Settings and detail overlays. The light treatment reduces the opacity of the shared reflection and uses softer highlights. Dark lighting is unchanged. Keep dark as the initial production preference and let the user choose Light in Settings.

The actual palette is documented in docs/color-inventory.json and dist/color-inventory.html. It includes role mappings, both themes' materials, navigation colors, reflection tints, every explicit source color and observed CSS values from the five windows and Settings. Source values include retained prototype rules; image pixels and blended gradient shades are outside the design-token catalog.
