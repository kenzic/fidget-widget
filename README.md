<img src="Fidget/Assets.xcassets/AppIcon.appiconset/AppIcon.png" alt="Jade Loop app icon" width="104" align="right">

# Fidget

Fidget is a collection of six pocket toys for iPhone. Pop a row of bubbles with one swipe or tilt your phone to bounce a ball around a tray. Each toy has its own sounds and haptics, the little taps you feel in your hand. Fidget works offline and remembers your last toy and settings.

[Install on your iPhone](#install-on-your-iphone) · [Try the simulator](#try-the-simulator) · [Make it your own](#make-it-your-own)

<p>
  <img src="Previews/Spin.png" alt="Spinner with three metal bearings" width="30%">
  <img src="Previews/Pop.png" alt="Bubble wrap with six rows of bubbles" width="30%">
  <img src="Previews/Bounce.png" alt="Bounce with a rubber ball in the tray" width="30%">
</p>

## Pick a toy

Tap a toy on the bottom shelf or swipe up on the shelf to see the full collection.

| Toy | Try this |
| --- | --- |
| Spinner | Flick an arm to spin it. Touch and hold to stop. |
| Bubble wrap | Pop several bubbles at once or swipe across a row. Finish the sheet for a fresh one, or tap **Refill**. |
| [Spring tabs](Previews/Flick.png) | Pull a tab and let go, then strum across all five. |
| Bounce | Tilt the phone or drag and throw the ball. Compare steel, rubber, and glass. |
| [Ratchet](Previews/Ratchet.png) | Turn the dial slowly to feel each of its 48 clicks. |
| [Keycaps](Previews/Click.png) | Press several keys together or slide across the columns to compare the switches. |

**Want to play quietly?** Tap the speaker to mute sounds and keep the haptics. Tap the sliders to adjust haptic strength or switch off tilt and shake.

## Install on your iPhone

You’ll need a Mac with [Xcode](https://developer.apple.com/xcode/), an iPhone running **iOS 17 or later**, and an Apple Account. The project includes all the artwork and has no third-party app dependencies.

### Install with a coding agent

Connect your iPhone to your Mac, then copy this prompt into Codex or Claude Code running on that Mac.

> Install Fidget on my iPhone. Use my existing checkout of https://github.com/kenzic/fidget-widget if available, or clone it into a new folder. Check that Xcode supports my phone and can see it. If there are multiple iPhones or signing teams, ask me which to use. Build the Fidget scheme in Fidget.xcodeproj with automatic signing. Use a unique local bundle identifier if needed. Pause for me to sign in to Apple, trust the Mac, or enable Developer Mode if prompted. Resume when I’m done, install and launch Fidget on my phone, and verify that it opens. If anything blocks installation, tell me exactly what to do next.

### Install manually

1. **Get the project.** On GitHub, choose **Code → Download ZIP** and unzip it, or clone the repository with Git.
2. **Open `Fidget.xcodeproj`** in Xcode. Install iOS support if prompted. The separate `Package.swift` file is for physics tests.
3. **Sign in.** Go to **Xcode → Settings → Apple Accounts** and add your Apple Account.
4. **Connect your iPhone.** Plug it into your Mac, unlock it, and tap **Trust** if asked. In Xcode’s toolbar, choose **Fidget** and your iPhone as the destination.
5. **Enable [Developer Mode](https://developer.apple.com/documentation/xcode/enabling-developer-mode-on-a-device).** On your iPhone, go to **Settings → Privacy & Security → Developer Mode**. Turn it on, restart, and confirm when prompted.
6. **Set up signing.** In Xcode’s sidebar, click the blue **Fidget** project. Under **Targets**, select **Fidget → Signing & Capabilities**. Check **Automatically manage signing** and select your **Team**. A free **Personal Team** works.
7. **Press ⌘R.** Xcode builds, installs, and opens Fidget on your phone.

**Bundle identifier already taken?** On the signing screen, change it to something unique like `com.yourname.fidget`, replacing `yourname` with your own name.

**Stopped opening after a week?** [Free Personal Team builds](https://developer.apple.com/help/account/basics/about-your-developer-account/) expire after seven days. Reconnect your iPhone and press **⌘R** again.

## Try the simulator

Open `Fidget.xcodeproj`, choose **Fidget** and an [iPhone simulator](https://developer.apple.com/documentation/xcode/running-your-app-on-simulated-or-physical-devices) in the toolbar, then press **⌘R**. Skip account setup and signing. You can drag and throw the ball with a mouse. Use an iPhone to feel haptics and test motion.

## Make it your own

### Start with one line

In [Engine/Physics.swift](Engine/Physics.swift), find `Material.rebound` and lower the rubber ball’s rebound value.

```diff
-        case .rubber: return 0.88
+        case .rubber: return 0.78
```

Press **⌘R**, open **Bounce**, select **Rubber**, and throw the ball against a wall. It now loses more speed on each hit.

### Add a new toy

Suppose you want a spring-loaded button called **Plunger**. Follow the existing `.click` toy through the code.

1. **Name it.** Add `case plunger = "Plunger"` to `Toy` in [PlayScene.swift](Fidget/PlayScene.swift). Give it a `title` and a short gesture `hint`. The shelf and drawer in [FidgetApp.swift](Fidget/FidgetApp.swift) use `Toy.allCases`, so both pick it up automatically.
2. **Give it a thumbnail.** Add `Plunger.png` to [Fidget/Art](Fidget/Art/) and include it in the Fidget target. The filename must match the case’s string value exactly. The shelf loads that image at launch.
3. **Make it move.** Create the button in `setup()`, handle presses in `sample`, and release it in `finish`. Add an `activate()` action so VoiceOver users can play too. If it keeps moving after release, put the physics in [Engine](Engine/) and advance it in `update`.
4. **Give it a click.** Try `feedback.play(.down(0), 0.8)` on press and `feedback.play(.up, 0.4)` on release. To design a new sound, see `Cue.library` and `timbre` in [Feedback.swift](Fidget/Feedback.swift).
5. **Try it out.** Run the app and check the shelf, drawer, and button. Add `"Plunger"` to the toy list in [the UI test](UITests/FidgetUITests.swift). Update its navigation checks if you change the first or last toy.

### Test and rebuild

| Task | How |
| --- | --- |
| Test the physics | Run `swift test` in the project folder. |
| Test the interface | Choose an iPhone simulator in Xcode and press **⌘U**. The walkthrough changes saved toy, sound, and material settings. |
| Regenerate the Xcode project | After editing [project.yml](project.yml), run `xcodegen generate` with [XcodeGen](https://github.com/yonaskolb/XcodeGen). Keep permanent build settings in that file. |
| Regenerate the artwork | Edit [Tools/art.py](Tools/art.py), then run `uv run --python 3.13 Tools/art.py` with [uv](https://docs.astral.sh/uv/). This overwrites the generated images. |

You only need XcodeGen or uv if you’re regenerating the project or artwork.

## License

[MIT License](LICENSE) © 2026 Chris McKenzie. You can use, change, and share Fidget. Keep the copyright and permission notices with copies or substantial portions of the project.
