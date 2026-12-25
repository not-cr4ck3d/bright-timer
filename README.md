# BrightTimer

A small, open-source macOS menu bar app that controls an external monitor's hardware brightness over **DDC/CI** and changes it automatically by time of day.

- **Hardware backlight control:** sets the monitor's own brightness instead of applying a software color overlay.
- **Auto-timer:** sets the brightness at the times you choose. It starts with 80% at 8 AM and 25% at 8 PM.
- **Wake catch-up:** rechecks the schedule as soon as your Mac wakes from sleep.
- **Manual override:** moving the slider pauses the timer until you choose **Resume Auto-Timer Now** or your Mac wakes from sleep.

This is an early version. It sends brightness commands through a Homebrew command-line tool.

## Prerequisites

1. macOS 14 or later.
2. A monitor with DDC/CI turned on. Look for **DDC/CI** in the monitor's on-screen menu, usually under **Others** or **Menu Settings**.
3. The [Homebrew](https://brew.sh) tool for your Mac's chip:

   ```bash
   # Apple Silicon
   brew install m1ddc

   # Intel
   brew install ddcctl
   ```

If an Apple Silicon Mac doesn't control the monitor over its built-in HDMI port, try a USB-C to DisplayPort or USB-C to HDMI cable.

You only need to do this setup once.

## Build

You need Xcode 16 or later.

```bash
git clone https://github.com/not-cr4ck3d/bright-timer.git
cd bright-timer
open BrightTimer.xcodeproj
```

The app runs in the menu bar and has no Dock icon.

App Sandbox is off on purpose, because a sandboxed app can't run the DDC tools.

## Start the app

With the project open in Xcode, press **Cmd + R**.

To keep the app without opening Xcode each time, build it and copy it to your Applications folder:

```bash
xcodebuild -project BrightTimer.xcodeproj -target BrightTimer -configuration Release SYMROOT="$PWD/build" build
cp -R build/Release/BrightTimer.app /Applications/
open /Applications/BrightTimer.app
```

After that, open **BrightTimer** from Applications like any other app.

A sun icon appears at the top right of the menu bar. On a MacBook with a notch, it may be hidden if the menu bar is full.

## How to use

Click the sun icon in the menu bar to open the controls.

- **Set the brightness:** drag the slider. It moves in steps of 5%, and the monitor changes when you let go.
- **Use the schedule:** keep **Auto-Timer** on. The line below it shows the next change.
- **Turn the schedule off:** switch **Auto-Timer** off. The brightness then stays where you set it.
- **Quit:** choose **Quit**, or press **Cmd + Q** while the controls are open.

If you move the slider while Auto-Timer is on, the schedule pauses. Choose **Resume Auto-Timer Now** to go back to it. It also resumes when your Mac wakes from sleep.

### Set your own schedule

1. Open the controls and choose **Edit Schedule**.
2. For each row, set a time and drag its slider to the brightness you want.
3. Choose **Add Time** for another change during the day, or the trash icon to remove one.
4. Choose **Done**.

Each brightness lasts until the next time in the list. For example, 80% at 8:00 AM, 50% at 6:00 PM and 25% at 10:00 PM dims the monitor in two steps. Changes are saved as you make them.

### If the brightness doesn't change

Check that DDC/CI is on and that `m1ddc` or `ddcctl` is installed. The app doesn't show an error when the tool is missing.

## Good to know

- **After a restart:** BrightTimer doesn't open by itself yet. Open it again, or add it under **System Settings > General > Login Items**.
- **Keep it running:** the schedule only works while the app is open. If you quit, the monitor stays at its last brightness.
- **After sleep:** you don't need to do anything. The app goes back to the schedule when your Mac wakes, even if you had moved the slider.
- **What is saved:** your schedule and the **Auto-Timer** switch. If Auto-Timer is on when the app opens, it sets the brightness to the schedule.
- **One monitor:** the app controls a single external monitor. You can't choose which one.
- **Monitor buttons:** the app doesn't notice brightness changes made on the monitor itself, so the slider can show a different value.

## Releases

Pushing a version tag builds `BrightTimer.dmg` and attaches it to a GitHub release:

```bash
git tag v0.1.0
git push origin v0.1.0
```

The app is not signed with an Apple Developer ID or notarized, so macOS blocks a downloaded copy the first time. To allow it, open **System Settings > Privacy & Security** and choose **Open Anyway**.

## Roadmap

- [ ] Replace the command-line tools with native `IOAVService` I2C calls, so Homebrew isn't needed.
- [ ] Detect multiple monitors using EDID serial numbers.
- [ ] Fade brightness gradually over 15 minutes.
- [ ] Add Launch at Login.

## Credits

BrightTimer uses [m1ddc](https://github.com/waydabber/m1ddc) by waydabber (MIT License) to talk to the monitor on Apple Silicon Macs.

You install it separately with Homebrew. BrightTimer runs it as a command-line tool and doesn't include its code.

## License

[MIT](LICENSE)
