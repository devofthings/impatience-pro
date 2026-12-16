# Impatience Pro

**All the power of middle management. In two buttons.**

A tiny robot floats over **Claude**, **Codex**, or **ChatGPT** on your Mac. Click **Whip** for a dramatic burst of typing, or **Cheer** if HR is watching. Now making more AI assistants exactly **0% faster**.

[**Download for Mac**](https://github.com/devofthings/impatience-pro/releases/latest/download/Impatience-Pro.dmg) · macOS 13 or later · Apple silicon and Intel · [All releases](https://github.com/devofthings/impatience-pro/releases)

## Launch film

https://github.com/user-attachments/assets/56df6b57-ed75-4857-a016-fbe43459d9ff

[Download the 50-second film](https://github.com/devofthings/impatience-pro/releases/download/v1.2/Impatience-Pro.mp4) · [Download the 15-second cut](https://github.com/devofthings/impatience-pro/releases/download/v1.2/Impatience-Pro-Vertical.mp4)

## Install on your Mac

1. Open [Impatience-Pro.dmg](https://github.com/devofthings/impatience-pro/releases/latest/download/Impatience-Pro.dmg), drag **Impatience Pro** to **Applications** (**Programme**), then open the app from there.
2. The app is locally signed and has not been notarized by Apple. If macOS says it can’t verify the developer, dismiss the alert. If you trust this download, open **System Settings → Privacy & Security**, scroll down to **Security**, find **Impatience Pro**, click **Open Anyway**, then confirm with **Open**.

   **Auf einem Mac mit deutscher Systemsprache** öffnest du nach dem ersten Startversuch **Systemeinstellungen → Datenschutz & Sicherheit**. Scrolle zu **Sicherheit** und klicke bei **Impatience Pro** auf **Dennoch öffnen**. Bestätige mit **Öffnen**.
3. Bring a **Claude**, **Codex**, or **ChatGPT** desktop window to the front. The robot appears automatically. Both buttons work without a plugin.

If macOS reports malware or a damaged app, stop. [Apple explains the different alerts](https://support.apple.com/en-us/102445) · [Apple-Hilfe auf Deutsch](https://support.apple.com/de-de/102445)

## While you wait

- **Whip** cracks, the robot jumps, and its typing speeds up. Tap again to build a streak.
- **Cheer** throws confetti and calls out **¡Vamos!**, **Los jetzt!**, **Yallah!**, **Dai!** or **Kom op!**. Each phrase has two built-in voice recordings. Pick a favorite under **Cheer phrase**.
- **Click the robot** to repeat the last action. Drag to move it. Right-click it or use the lightning icon in the menu bar to mute it, reduce motion, or reset its position.

## Tap your MacBook

On a supported MacBook, right-click the robot or open the lightning bubble in the menu bar. Under **Mac taps**, choose **Whip**, **Cheer**, or **Repeat selected action**. With the robot visible and the MacBook resting on a desk, tap the palm rest gently with a fingertip. If light taps go unnoticed, try **More sensitive**. Choose **Off** to disable the feature.

Mac taps are off by default. The app uses the built-in accelerometer and gyroscope while the robot is visible. It processes motion locally, without saving readings or using the microphone. Support depends on the Mac model and macOS version. If **Mac taps (unavailable)** appears, both buttons still work.

## Choose when the robot appears

Right-click the robot or open the lightning bubble in the Mac menu bar, then choose **Visibility**. The menu bar works even while the robot is hidden.

- **Always visible** keeps the robot floating across apps without taking keyboard focus. If you had **Show in all apps** enabled, this is already selected.
- **Only when focused** is the default. The robot follows the frontmost Claude, Codex, or ChatGPT desktop window. Switch away or minimize the last window and it hides. Go back and it reappears.

**Using Claude Code or Codex in a terminal?** With **Only when focused** selected, bring your terminal to the front and open the lightning bubble → **Visibility → Also follow Terminal**. The menu uses the name of your active app. This also works for a browser or editor. It includes every window and tab in that app. Uncheck the same option to remove it.

## Optional activity plugins

The robot can type while an agent works and celebrate when a turn ends. Install either integration from the robot’s menu after moving Impatience Pro to Applications.

- **Claude Code activity… → Install Plugin** uses your local Claude Code CLI. Restart Claude Code and run `/hooks` to review the [Claude Code hooks](Marketplace/plugins/impatience-pro-activity/hooks/hooks.json). Regular Claude desktop chats work with the buttons alone.
- **Codex activity… → Install Plugin** uses the Codex CLI. Review the [Codex hooks](Marketplace/plugins/impatience-activity/hooks/hooks.json) under **Settings → Hooks** in Codex or run `/hooks` in the CLI. Restart Codex if needed.

The robot follows the latest local signal across connected chats. Overlapping tasks can interrupt each other’s animations. The app checks the foreground app and window geometry without inspecting tab titles or chat content. The hooks ignore their input and send only fixed start, finish, and cancel signals on this Mac. The buttons never send a prompt or change agent speed.

To uninstall, choose **Remove Plugin** in each activity menu you used, quit Impatience Pro, and move it to the Trash.

## Build and check

From this directory on a Mac with a recent Xcode toolchain, run `/bin/bash build.sh`. This compiles both Mac architectures, generates the icon, signs the app locally, and creates the shareable disk image in `Release`. No package downloads are needed.

Run `/bin/bash build.sh test` to exercise the animation state, audio, tap detection, visibility, window events, menu, layout, and local notifications. Tests use simulated sensor readings, create temporary preferences, and send the same activity signals the robot receives from Codex and Claude Code. They do not install plugins or send prompts.

The ten 48 kHz mono WAVs in `Source/Voices` were generated locally with VoxCPM2. Each language has two takes. The robot alternates takes for each phrase independently. Playback uses the files packaged with the app and needs no internet connection, speech model, or downloaded system voices.

The separate `Tools/preview.sh` script requires FFmpeg and renders a simulated pointer, the app artwork, the sound effects and the first recording in each language. To check the voices in a mounted disk image, run `/bin/bash build.sh test "/Volumes/Impatience Pro/Impatience Pro.app/Contents/Resources/Voices"`.

Leave the app in its installed location while the local marketplace is registered. Impatience Pro is an independent toy for macOS.
