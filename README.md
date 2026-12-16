# Impatience Pro

**All the power of middle management. In two buttons.**

While Codex works, a tiny robot floats over its window. Click **Whip** for a dramatic burst of typing, or **Cheer** if HR is watching. Both make Codex exactly **0% faster**.

[**Download for Mac**](https://github.com/devofthings/impatience-pro/releases/latest/download/Impatience-Pro.dmg) · macOS 13 or later · Apple silicon and Intel · [All releases](https://github.com/devofthings/impatience-pro/releases)

## Launch film

https://github.com/user-attachments/assets/56df6b57-ed75-4857-a016-fbe43459d9ff

[Download the 50-second film](https://github.com/devofthings/impatience-pro/releases/download/v1.2/Impatience-Pro.mp4) · [Download the 15-second cut](https://github.com/devofthings/impatience-pro/releases/download/v1.2/Impatience-Pro-Vertical.mp4)

## Install on your Mac

1. Open [Impatience-Pro.dmg](https://github.com/devofthings/impatience-pro/releases/latest/download/Impatience-Pro.dmg), drag **Impatience Pro** to **Applications** (**Programme**), then open the app from there.
2. The app is locally signed and has not been notarized by Apple. If macOS says it can’t verify the developer, dismiss the alert. If you trust this download, open **System Settings → Privacy & Security**, scroll down to **Security**, find **Impatience Pro**, click **Open Anyway**, then confirm with **Open**.

   **Auf einem Mac mit deutscher Systemsprache** öffnest du nach dem ersten Startversuch **Systemeinstellungen → Datenschutz & Sicherheit**. Scrolle zu **Sicherheit** und klicke bei **Impatience Pro** auf **Dennoch öffnen**. Bestätige mit **Öffnen**.
3. Switch to Codex or ChatGPT. The robot appears automatically. Both buttons work without a plugin.

If macOS reports malware or a damaged app, stop. [Apple explains the different alerts](https://support.apple.com/en-us/102445) · [Apple-Hilfe auf Deutsch](https://support.apple.com/de-de/102445)

## While you wait

- **Whip** cracks, the robot jumps, and its typing speeds up. Tap again to build a streak.
- **Cheer** throws confetti and calls out **¡Vamos!**, **Los jetzt!**, **Yallah!**, **Dai!** or **Kom op!**. Each phrase has two built-in voice recordings. Pick a favorite under **Cheer phrase**.
- **Click the robot** to repeat the last action. Drag to move it. Right-click it or use the lightning icon in the menu bar to mute it, reduce motion, or reset its position.
- **Using Codex in a terminal?** Enable **Show in all apps**.

## Optional Codex activity

Choose **Codex activity… → Install Plugin** in the robot’s menu if you want it to type while Codex works and celebrate when a turn ends. Review the [bundled hooks](Marketplace/plugins/impatience-activity/hooks/hooks.json) under **Settings → Hooks** in Codex or run `/hooks` in the CLI. Restart Codex if needed. The robot follows the latest local event across chats.

The app uses window positions to place the robot. The hooks ignore chat input and send only fixed start, finish, and cancel signals on this Mac. The buttons never send a prompt or change agent speed.

To uninstall, remove the optional plugin from **Codex activity…** if you installed it, quit Impatience Pro, and move it to the Trash.

## Build and check

From this directory on a Mac with a recent Xcode toolchain, run `/bin/bash build.sh`. This compiles both Mac architectures, generates the icon, signs the app locally, and creates the shareable disk image in `Release`. No package downloads are needed.

Run `/bin/bash build.sh test` to exercise the animation state, audio, window events, menu, layout, and local notifications. Tests create temporary preferences and send the same activity signals the robot receives from Codex. They do not install plugins or send prompts.

The ten 48 kHz mono WAVs in `Source/Voices` were generated locally with VoxCPM2. Each language has two takes. The robot alternates takes for each phrase independently. Playback uses the files packaged with the app and needs no internet connection, speech model, or downloaded system voices.

The separate `Tools/preview.sh` script requires FFmpeg and renders a simulated pointer, the app artwork, the sound effects and the first recording in each language. To check the voices in a mounted disk image, run `/bin/bash build.sh test "/Volumes/Impatience Pro/Impatience Pro.app/Contents/Resources/Voices"`.

Leave the app in its installed location while the local marketplace is registered. Impatience Pro is an independent toy for macOS.
