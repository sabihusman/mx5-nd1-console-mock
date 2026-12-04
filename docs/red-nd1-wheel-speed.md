# Red ND1 wheel-speed illustration · revision 29

The approved red 2016 Mazda MX-5 ND1 soft-top roadster illustration replaces the generic outline in the center of the wheel-speed dial. Nose points upward; the black two-seat cabin is open. FL, FR, RL and RR retain their existing corner assignments, live readings, unit conversion and unavailable states.

`assets/vehicles/nd1-red-overhead.png` is the reusable transparent asset. It was prepared from the user's approved red mockup; that proposal was informed by an overhead 2016 MX-5 reference photo. It is a stylized illustration, not a dimensionally certified CAD model. No third-party photograph is embedded in the demo.

The build script embeds the PNG as a data URI in dashboard.html, keeping downloaded HTML demos and the handoff fully self-contained. The image occupies x123/y114, width54/height96 in the dial's 300×300 SVG viewBox; preserve its aspect ratio. The image is decorative (`aria-hidden`) inside the existing named wheel-speed instrument. Do not add separate focus or pointer handlers to the car.

The shared wheelSpeedDial renderer covers the Dynamics page and a wheel-speed instrument placed into any eligible main-dashboard slot. The existing five-second Balloon detail view clones the same asset, so it remains sharp when enlarged, and retains live numeric readings and the shared phone-motion glass reflection. The illustration itself does not steer, rotate, or encode wheel slip.

Normal, enlarged and customized-slot captures verify placement. Existing navigation, gauge spacing, light behavior, telemetry calculations and original functional scope are retained.
