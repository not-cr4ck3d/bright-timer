# BrightTimer

A small, open-source macOS menu bar app that controls an external monitor's hardware brightness over **DDC/CI** and changes it automatically by time of day.

- **Hardware backlight control:** sets the monitor's own brightness instead of applying a software color overlay.
- **Auto-timer:** 80% from 8 AM to 8 PM, and 25% overnight.
- **Wake catch-up:** rechecks the schedule as soon as your Mac wakes from sleep.
- **Manual override:** moving the slider pauses the timer until you choose **Resume Auto-Timer Now** or your Mac wakes from sleep.

This is an early version. It sends brightness commands through a Homebrew command-line tool, and the schedule is fixed in the code.

## Requirements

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

## Build and run

You need Xcode 16 or later.

```bash
git clone https://github.com/not-cr4ck3d/bright-timer.git
cd bright-timer
open BrightTimer.xcodeproj
```

Press **Cmd + R**. A sun icon appears in the menu bar. The app has no Dock icon.

App Sandbox is off on purpose, because a sandboxed app can't run the DDC tools.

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

## License

[MIT](LICENSE)
