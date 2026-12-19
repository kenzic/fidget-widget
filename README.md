# Fidget

Six offline pocket toys for iPhone, built with SwiftUI, SpriteKit, Core Motion, Core Haptics and AVFoundation. Requires iOS 17 or later.

<p>
<img src="Previews/Spin.png" alt="Spinner" width="30%">
<img src="Previews/Pop.png" alt="Bubble wrap" width="30%">
<img src="Previews/Flick.png" alt="Spring tabs" width="30%">
<br>
<img src="Previews/Bounce.png" alt="Bounce" width="30%">
<img src="Previews/Ratchet.png" alt="Ratchet" width="30%">
<img src="Previews/Click.png" alt="Keycaps" width="30%">
</p>

## Run

Open **Fidget.xcodeproj** and select the **Fidget** scheme and an iPhone destination. Press **⌘R**. The generated project and all art are included, with no third-party app dependencies.

For physical hardware, select your signing team under **Fidget → Signing & Capabilities**. Choose a unique bundle identifier if needed. The simulator supports touch play. Use a physical iPhone for motion, haptics, Silent Mode and feedback timing.

## Play

- **Spinner** — Flick the arms and touch to brake.
- **Bubble wrap** — Tap with several fingers or sweep across a row. The sheet refills automatically after the last pop. Tap Refill for an early reset.
- **Spring tabs** — Pull and release an individual tab or strum the five together.
- **Bounce** — Tilt the phone, give it a small nudge or drag and release the ball. Choose steel, rubber or glass.
- **Ratchet** — Drag around the rim to click through 48 stops.
- **Keycaps** — Chord or glide across three columns of different switches.

Tap a miniature to switch, or pull up the shelf to see the full collection. The speaker button mutes sounds. Set haptic strength to zero to disable vibration. Tilt and shake can be disabled separately. The app remembers these choices, the selected toy and the ball material on this device.

## Verification

Run `swift test` in the project root for the portable physics tests. Use **⌘U** with the Fidget scheme and an iPhone simulator for the interaction walkthrough. The walkthrough changes the last toy, material and mute preferences on its test device.

On a physical iPhone, check that the ball follows gravity, stronger impacts feel stronger, a stationary ball stays quiet, and a swipe across several bubbles gives distinct pops. Check audio alongside music and in Silent Mode. Background and reopen the app to check feedback recovery.

## Development

- `Engine/` holds the portable Swift physics and hit testing. The Swift package exists for these tests.
- `Fidget/` contains the application, SpriteKit scene, feedback engine and bundled art. Audio effects are synthesized locally and cached in memory.
- Regenerate the project with `xcodegen generate` after editing `project.yml`. Regenerate the original artwork with `uv run --python 3.13 Tools/art.py`. Neither command is required for a normal build.
