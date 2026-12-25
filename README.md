# BrightTimer

A small, open-source macOS menu bar app that controls an external monitor's hardware brightness over **DDC/CI** and changes it automatically by time of day.

- **Hardware backlight control:** sets the monitor's own brightness instead of applying a software color overlay.
- **Auto-timer:** 80% from 8 AM to 8 PM, and 25% overnight.
- **Wake catch-up:** rechecks the schedule as soon as your Mac wakes from sleep.
- **Manual override:** moving the slider pauses the timer until you choose **Resume Auto-Timer Now** or your Mac wakes from sleep.

This is an early version. It sends brightness commands through a Homebrew command-line tool, and the schedule is fixed in the code.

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

## Build and run

You need Xcode 16 or later.

```bash
git clone https://github.com/not-cr4ck3d/bright-timer.git
cd bright-timer
open BrightTimer.xcodeproj
```

Press **Cmd + R**. A sun icon appears in the menu bar. The app has no Dock icon.

App Sandbox is off on purpose, because a sandboxed app can't run the DDC tools.

## How to use

Click the sun icon in the menu bar to open the controls.

- **Set the brightness:** drag the slider. It moves in steps of 5%, and the monitor changes when you let go.
- **Use the schedule:** keep **Auto-Timer** on. It sets 80% at 8 AM and 25% at 8 PM.
- **Turn the schedule off:** switch **Auto-Timer** off. The brightness then stays where you set it.
- **Quit:** choose **Quit**, or press **Cmd + Q** while the controls are open.

If you move the slider while Auto-Timer is on, the schedule pauses. Choose **Resume Auto-Timer Now** to go back to it. It also resumes when your Mac wakes from sleep.

If the brightness doesn't change, check that DDC/CI is on and that `m1ddc` or `ddcctl` is installed. The app doesn't show an error when the tool is missing.

## Good to know

- **After a restart:** BrightTimer doesn't open by itself yet. Open it again, or add it under **System Settings > General > Login Items**.
- **Keep it running:** the schedule only works while the app is open. If you quit, the monitor stays at its last brightness.
- **After sleep:** you don't need to do anything. The app goes back to the schedule when your Mac wakes, even if you had moved the slider.
- **Settings aren't saved:** each time the app opens, Auto-Timer is on and the brightness is set to the schedule.
- **Fixed times:** changing the 8 AM and 8 PM times or the brightness levels means editing the code.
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
- [ ] Add a schedule editor and save the schedule.
- [ ] Add Launch at Login.

## Credits

BrightTimer uses [m1ddc](https://github.com/waydabber/m1ddc) by waydabber (MIT License) to talk to the monitor on Apple Silicon Macs.

You install it separately with Homebrew. BrightTimer runs it as a command-line tool and doesn't include its code.

## License

[MIT](LICENSE)
