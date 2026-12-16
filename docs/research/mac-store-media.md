# Launch artwork, audio and footage for Impatience Pro

Research for [Which artwork, recordings and footage can we use at launch?](https://github.com/devofthings/impatience-pro/issues/5) · 17 December 2026 · [Public 1.4 baseline](https://github.com/devofthings/impatience-pro/tree/7e82472c79507206820c9344189d8d09face6b16)

**Recapture the shipping Mac app.** Start with three screenshots. Add one short preview if motion makes the joke clearer. Keep the 3D robot and deadpan narration for a separate ad, subject to the checks below. None of the five existing video exports is ready for the Store.

## A small capture plan

Use a clean Mac account, a plain background we own and the actual release candidate. Keep real conversations, other companies’ apps, notifications and personal details out of frame. [Apple requires accurate depictions, rights to the material and fictional account information](https://developer.apple.com/app-store/review/guidelines/#accurate-metadata).

1. Show the robot and its two buttons where someone can find them without a coding tool. Use a genuine visible state such as [Always visible](https://github.com/devofthings/impatience-pro/blob/7e82472c79507206820c9344189d8d09face6b16/README.md#choose-when-the-robot-appears).
2. Catch a Cheer with confetti and a legible phrase. This explains the payoff without sound.
3. Show the actual menu with a useful escape hatch such as Mute or Hide. Verify all controls against the release. [Public 1.4](https://github.com/devofthings/impatience-pro/blob/7e82472c79507206820c9344189d8d09face6b16/README.md#tap-your-macbook) has taps off and a sensitivity toggle. The [local candidate](https://github.com/devofthings/impatience-pro/issues/1) changes both.

For the optional 20-second preview, record the robot appearing, a real click, a repeat reaction and muting the app. Use a clear reaction as the poster frame. [Apple allows explanatory text, pointer indicators and narration](https://developer.apple.com/app-store/review/guidelines/#accurate-metadata). [Previews autoplay muted](https://developer.apple.com/app-store/app-previews/). Keep the story legible in silence. Leave the hardware shot, simulated notifications, full-screen ad cards and staged speed comparisons out of the preview.

## Mac delivery checks

| Asset | App Store Connect specification |
| --- | --- |
| [Screenshots](https://developer.apple.com/help/app-store-connect/reference/app-information/screenshot-specifications/) | 1–10 opaque PNG or JPEG files. Mac accepts 1280 × 800, 1440 × 900, 2560 × 1600 or 2880 × 1800. Use a 16∶10 capture separate from the video. |
| [Preview](https://developer.apple.com/help/app-store-connect/reference/app-information/app-preview-specifications/) | Optional, up to three per supported size and language. Mac accepts 1920 × 1080 landscape, 15–30 seconds, maximum 30 fps and 500 MB. The default poster is at five seconds. |
| [Suggested export](https://developer.apple.com/help/app-store-connect/reference/app-information/app-preview-specifications/) | Progressive H.264 MP4, up to High Profile Level 4.0, targeting 10–12 Mbps. Use one enabled two-channel stereo AAC track at 256 kbps and 48 kHz. Apple also accepts 44.1 kHz and documents a ProRes 422 HQ alternative. |

[Review guidelines 2.3.3–2.3.9](https://developer.apple.com/app-store/review/guidelines/#accurate-metadata) call for screenshots of the app in use and preview video captured from the app itself. Keep metadata suitable for age 4+, omit price and avoid trademark stuffing. Favor the playful reactions over an impact close-up. Keep the joke about waiting honest.

## Reuse and clearance

**Video.** Inspection of the production exports with ffprobe found that the [launch film](https://github.com/devofthings/impatience-pro/blob/7e82472c79507206820c9344189d8d09face6b16/README.md#launch-film) and the update film run 50 and 41 seconds respectively at 1920 × 1080. Both 15-second edits are 1080 × 1920 portrait. The demo is 12.5 seconds at 1080 × 840. All five run at 60 fps. Even after transcoding, the rendered ads and [scripted demo](https://github.com/devofthings/impatience-pro/blob/7e82472c79507206820c9344189d8d09face6b16/Tools/Render.swift#L48-L85) would still lack a genuine recording of the running app.

**Artwork and sound.** The [robot](https://github.com/devofthings/impatience-pro/blob/7e82472c79507206820c9344189d8d09face6b16/Source/Robot.swift), [icon](https://github.com/devofthings/impatience-pro/blob/7e82472c79507206820c9344189d8d09face6b16/Tools/Render.swift#L23-L34) and [sound effects](https://github.com/devofthings/impatience-pro/blob/7e82472c79507206820c9344189d8d09face6b16/Source/Sound.swift#L21-L66) have inspectable source. Capture them in use. Retain the authorship record for the art, score and scripts. Check the right to use each font for standalone ad titles separately from displaying system UI. [Apple’s downloadable San Francisco license](https://developer.apple.com/fonts/) limits that font’s uses.

**Voices.** The [ten bundled recordings](https://github.com/devofthings/impatience-pro/blob/7e82472c79507206820c9344189d8d09face6b16/README.md#L63) play offline. The production notes identify a synthetic narrator, and the update script conditions on that earlier take. [OpenBMB](https://huggingface.co/openbmb/VoxCPM2) explicitly allows commercial model use. The [MLX conversion](https://huggingface.co/mlx-community/VoxCPM2-8bit) also lists Apache 2.0. [That license](https://www.apache.org/licenses/LICENSE-2.0) covers the licensed work. It does not establish rights to a particular voice or reference recording. Privately retain model revisions, prompts, seeds, original takes, input permissions and any commercial releases. Re-record unresolved material before distribution. Recheck redistribution terms if the model ever ships.

**External ad.** Replace the recognizable rendered Mac hardware with the robot or original abstract keys. Retire “Wait different.” Apple’s [marketing guidance](https://developer.apple.com/app-store/marketing/guidelines/) bars simulated Apple products and specifies official badge artwork. Its [trademark guidance](https://www.apple.com/legal/intellectual-property/guidelinesfor3rdparties.html) restricts slogan imitations. Clear any assistant names, logos and UI before promotional use, or use generic language and our own visuals. Check [Apple’s intellectual property rules](https://developer.apple.com/app-store/review/guidelines/#intellectual-property) and [OpenAI’s brand guidance](https://openai.com/brand/). Keep proof of permissions for each channel and territory available privately.
