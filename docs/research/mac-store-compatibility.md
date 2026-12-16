# Which interactions can ship in a sandboxed Mac app?

**Recommendation for the first Store build**

Make the robot work by itself. A buyer looking at an ordinary browser window should be able to call it up, click Whip, build a streak, switch to Cheer and silence it without installing developer tools, granting screen access or owning a particular Mac. Treat window tracking as optional. Keep the current motion driver path and plugin installer out of the Store candidate pending separate evidence.

This is a source and documentation review of [public 1.4, build 5](https://github.com/devofthings/impatience-pro/blob/7e82472c79507206820c9344189d8d09face6b16/Source/Info.plist#L10-L14). Sandbox testing and App Review are still ahead. The [launch map](https://github.com/devofthings/impatience-pro/issues/1) distinguishes the newer local candidate.

## Start with the easiest failure to reproduce

[Focused visibility](https://github.com/devofthings/impatience-pro/blob/7e82472c79507206820c9344189d8d09face6b16/Source/App.swift#L105-L126) hides the robot when the front app is unsupported. In that state the [menu](https://github.com/devofthings/impatience-pro/blob/7e82472c79507206820c9344189d8d09face6b16/Source/Menu.swift#L31-L60) replaces both actions with a waiting message. The [default list](https://github.com/devofthings/impatience-pro/blob/7e82472c79507206820c9344189d8d09face6b16/Source/Placement.swift#L12-L27) excludes browsers. A browser counts only after the user opts in, and then every tab qualifies. A reviewer can mistake a working app for a broken one.

[Apple’s minimum functionality rules](https://developer.apple.com/app-store/review/guidelines/#minimum-functionality) expect independent use and lasting entertainment or utility. [Rules 1.1.2 and 1.1.6](https://developer.apple.com/app-store/review/guidelines/#objectionable-content) also make framing important. Show a cartoon reacting to the user. Avoid claims of faster answers, fake progress or detection of completed replies without a genuine signal.

**First test**

On a fresh account with only a browser open, ask someone to get a reaction, change it and find the robot again after hiding it. Then ask what they would repeat during their next wait. If they cannot find it, show the live robot on launch and reopen. If there is no reason to return, revisit the interactions before adding integrations. A successful test informs the product decision. Only App Review judges sufficiency.

## What to try in a signed build

### Floating robot and menu bar

[Two panels](https://github.com/devofthings/impatience-pro/blob/7e82472c79507206820c9344189d8d09face6b16/Source/Overlay.swift#L3-L22) separate the drawing from the clickable area. [AppKit documents nonactivating panels](https://developer.apple.com/documentation/appkit/nswindow/stylemask-swift.struct/nonactivatingpanel) and warns that [menu bar space can run out](https://developer.apple.com/documentation/appkit/nsstatusbar).

Type in the browser, click the robot and continue typing. Check clicks outside it, dragging across displays, switching Spaces, full screen and a crowded menu bar. Require a working hide, mute, quit and recovery path. If the panel cannot follow reliably, pin it to the visible desktop. If the icon disappears, reopening the app should expose the controls.

### Whip and Cheer

The [streak and cheer cycle](https://github.com/devofthings/impatience-pro/blob/7e82472c79507206820c9344189d8d09face6b16/Source/Motion.swift#L55-L72) and [sound playback](https://github.com/devofthings/impatience-pro/blob/7e82472c79507206820c9344189d8d09face6b16/Source/Sound.swift#L160-L199) run locally using [packaged assets](https://github.com/devofthings/impatience-pro/blob/7e82472c79507206820c9344189d8d09face6b16/build.sh#L20-L26) and [NSSound](https://developer.apple.com/documentation/appkit/nssound). These actions can operate independently of sensors and hooks. Public 1.4 [skips drawing Whip under Reduce Motion](https://github.com/devofthings/impatience-pro/blob/7e82472c79507206820c9344189d8d09face6b16/Source/Robot.swift#L48-L59).

Try a cold first click, five quick clicks and a mode switch offline. Repeat with mute and Reduce Motion together. Both actions should still be distinguishable. Use a still pose and visible count when animation or audio is unavailable.

### Following a window

[Placement](https://github.com/devofthings/impatience-pro/blob/7e82472c79507206820c9344189d8d09face6b16/Source/Placement.swift#L60-L80) checks window bounds, owner process, layer and opacity for the [frontmost app](https://developer.apple.com/documentation/appkit/nsworkspace/frontmostapplication). Apple [documents the metadata query](https://developer.apple.com/documentation/coregraphics/cgwindowlistcopywindowinfo%28_%3A_%3A%29) and [explained at WWDC](https://developer.apple.com/videos/play/wwdc2019/701/) that window names can be filtered while geometry remains available. This design needs neither titles nor pixels.

Test with Screen Recording and Accessibility ungranted on the oldest supported and current macOS. Move, minimize and restore two windows of the same selected app. Check alignment, prompts and idle energy during [periodic queries](https://github.com/devofthings/impatience-pro/blob/7e82472c79507206820c9344189d8d09face6b16/Source/App.swift#L117-L125). If geometry fails, follow app activation alone. If that fails, offer Always visible. Never infer the active website or conversation.

### Mac taps

Apple’s [HID discovery example](https://developer.apple.com/documentation/corehid/discoveringhiddevicesfromterminal) lists SPU devices. [Opening a HID device](https://developer.apple.com/documentation/iokit/1588670-iohiddeviceopen) is documented. Those sources establish no supported contract for [these driver identifiers, interval writes and 22-byte report layout](https://github.com/devofthings/impatience-pro/blob/7e82472c79507206820c9344189d8d09face6b16/Source/MacTaps.swift#L108-L177). [CMMotionManager availability](https://developer.apple.com/documentation/coremotion/cmmotionmanager) lists Mac Catalyst and omits native macOS. A working sensor alone cannot establish compliance with [public API rules](https://developer.apple.com/app-store/review/guidelines/#software-requirements).

If this interaction matters to the offer, first seek Apple Developer Technical Support guidance on the exact access pattern. Independently verify both streams in a sandbox on a supported MacBook. Check a Mac without them, recovery from sleep and silence while hidden. The [550 ms filter](https://github.com/devofthings/impatience-pro/blob/7e82472c79507206820c9344189d8d09face6b16/Source/MacTaps.swift#L46-L64) and [300 ms guard](https://github.com/devofthings/impatience-pro/blob/7e82472c79507206820c9344189d8d09face6b16/Source/App.swift#L196-L204) in public 1.4 preclude five taps 150 ms apart. Test that cadence on any replacement detector with [simulated rebounds](https://github.com/devofthings/impatience-pro/blob/7e82472c79507206820c9344189d8d09face6b16/Tests/Check.swift#L346-L378), then compare real gentle taps with typing. Follow [device care guidance](https://developer.apple.com/app-store/review/guidelines/#hardware-compatibility). If support or access remains uncertain, leave out the sensor code and let repeated clicks build streaks.

### Activity hooks

[Activity setup](https://github.com/devofthings/impatience-pro/blob/7e82472c79507206820c9344189d8d09face6b16/Source/Activity.swift#L9-L97) finds separately installed command-line tools and asks them to change plugin registrations. [Process children inherit the sandbox](https://developer.apple.com/documentation/foundation/process). Even if a tool launches, permission to change another app’s configuration is a separate issue. The installer raises direct concerns under [rules 2.4.5 and 2.5.2](https://developer.apple.com/app-store/review/guidelines/#hardware-compatibility) on self-contained distribution and additional code.

Omit setup and bundled hook resources from the baseline. If activity matters, isolate the existing receiver in a sandboxed test and send only fixed start, finish and cancel events. Verify no-plugin behavior, overlapping events and a missing finish. Treat signals as advisory animation cues. Receiving an event cannot establish permission to install plugins. Without an independently supportable integration, retain manual reactions.

## Evidence before submission

- The [current build script](https://github.com/devofthings/impatience-pro/blob/7e82472c79507206820c9344189d8d09face6b16/build.sh#L16-L44) uses an ad hoc signature and packages a disk image without enabling App Sandbox. Use Xcode distribution tooling and Store updates under [rule 2.4.5](https://developer.apple.com/app-store/review/guidelines/#hardware-compatibility). [Verify the sandbox](https://developer.apple.com/documentation/security/protecting-user-data-with-app-sandbox) on the candidate and [inspect violations](https://developer.apple.com/documentation/security/discovering-and-diagnosing-app-sandbox-violations) during every check. Keep the tested build, OS, hardware, permission state and results together.
- Audit [preferences and elapsed time](https://github.com/devofthings/impatience-pro/blob/7e82472c79507206820c9344189d8d09face6b16/Source/App.swift#L19-L37) against [required reasons](https://developer.apple.com/documentation/bundleresources/app-privacy-configuration/nsprivacyaccessedapitypes/nsprivacyaccessedapitype). Check CA92.1 for app-only defaults and 35F9.1 for elapsed intervals against actual usage in the [privacy manifest](https://developer.apple.com/documentation/bundleresources/describing-use-of-required-reason-api). Link the [privacy policy](https://developer.apple.com/app-store/review/guidelines/#privacy) in the app and listing.
- Give reviewers [precise steps](https://developer.apple.com/app-store/review/guidelines/#accurate-metadata) to reproduce each shipping interaction, especially without sensors or other software. Describe any optional dependencies and fallbacks explicitly.
