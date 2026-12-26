# BrightTimer

A small, open-source macOS menu bar app that controls your external monitors' hardware brightness over **DDC/CI** and changes it automatically by time of day.

<img src="docs/images/auto-schedule-off.png" width="300" alt="BrightTimer controls with all switches off and brightness at 0%">

## The problem

On many external monitors, the Mac's brightness keys don't change the backlight. You have to use the buttons and menu on the monitor itself, and with multiple monitors and variable sunlight in the room, this becomes gnarly. A level that suits daytime is often too bright at night, so you do this again every day, on each monitor. Apps that only darken the picture leave the backlight as bright as before.

Daylight makes one fixed level even harder to get right. At 8:00 AM the sun may only just be up, so a bright monitor is too much. The light usually peaks around the middle of the day, then fades towards the evening. Sunrise also moves with the seasons, and the clock jumps by an hour when daylight saving time starts or ends.

BrightTimer changes the backlight itself, on all your external monitors. It can follow your own schedule or your Mac's screen.

## Features

- **Hardware backlight control:** sets each monitor's own brightness instead of applying a software color overlay.
- **Auto Schedule:** sets the brightness at the times you choose. It starts with 80% at 8 AM and 25% at 8 PM.
- **Gradual changes:** moves to the new brightness over 15 minutes, or a length you choose.
- **Match Mac Brightness:** follows your MacBook's screen, including its automatic brightness, instead of a schedule.
- **All external monitors:** sets every connected external monitor to the same level.
- **Wake catch-up:** rechecks the schedule as soon as your Mac wakes from sleep.
- **Manual override:** moving the slider pauses the schedule until you choose **Resume Auto Schedule** or your Mac wakes from sleep.

This is an early version. On Apple Silicon Macs, the app is the only thing you install. Intel Macs also need a command-line tool from Homebrew.

## Choose how it adjusts

Only one of these can be on at a time. You can switch whenever you like, and your times are kept.

### Auto Schedule: your own times

Your monitors follow the times and levels you choose, separately from your Mac's screen. Choose this if you use your MacBook with the lid closed, or want the same levels every day. For example:

| Time | Brightness | Why |
|---|---|---|
| 8:00 AM | 50% | A gentle start, when the sun may only just be up |
| 12:00 PM | 90% | Around the brightest part of the day |
| 5:00 PM | 5% | Dim for the evening |

**Change gradually** spreads each change over 5 to 60 minutes. Add more times for a smoother curve, such as 70% at 10:00 AM.

**The times follow the clock, not the sun.** 8:00 AM stays 8:00 AM when daylight saving time starts or ends, and BrightTimer doesn't know when the sun rises where you are. You may want to adjust your times as the seasons change.

### Match Mac Brightness: the light in the room

Your monitors follow your MacBook's screen, which macOS can adjust to the light in the room. Choose this if the light changes a lot, or you don't want to set times. It follows the real light, so there's nothing to change with the seasons. The lid must be open, and **Automatically adjust brightness** must be on in macOS.

## What it costs to run

BrightTimer is free, and it uses little of your Mac while it's open:

| | BrightTimer 0.2.0 |
|---|---|
| Price | Free |
| Memory (RAM) | About 40 MB |
| Processor | About 12 seconds of CPU time in 12 hours |
| Disk space | Less than 1 MB |

These were measured on one Mac with an M4 chip and macOS 27.3, after the app had been open for about 12 hours. With both automatic modes off, it used no measurable CPU time over a minute. Your numbers will vary with your Mac and the mode you use. To check yours, open **Activity Monitor** and search for BrightTimer.

## Step-by-step guide

You need macOS 14 or later and an external monitor that supports DDC/CI. You only need to set this up once.

### Step 1: Turn on DDC/CI on your monitor

BrightTimer changes the brightness through DDC/CI, which lets software control the monitor's hardware. **A monitor ignores these commands while DDC/CI is off**, and a monitor without DDC/CI won't work.

1. Open the menu with the buttons on the monitor itself.
2. Find **DDC/CI**. On Dell monitors it's usually under **Others**. On other brands, look under **System**, **Setup** or **Menu Settings**.
3. Set it to **On**.

### Step 2: Install BrightTimer

1. Download `BrightTimer.dmg` from the [releases page](https://github.com/not-cr4ck3d/bright-timer/releases). The repository is private, so you need access to it.
2. Open it and drag **BrightTimer** to **Applications**.

**Intel Macs only:** also run `brew install ddcctl` with [Homebrew](https://brew.sh). This version hasn't been tested on an Intel Mac.

### Step 3: Open the app

Press **Cmd + Space**, type **BrightTimer** and press **Return**. A sun icon appears at the top right of the menu bar. The app has no Dock icon.

macOS blocks the app the first time because it isn't notarized by Apple. To allow it, open **System Settings > Privacy & Security** and choose **Open Anyway**.

### Step 4: Set the brightness

Click the sun icon and drag the slider. It moves in steps of 5%, and your monitor should change. If it doesn't, see [Troubleshooting](#troubleshooting).

### Step 5: Set your schedule

1. Turn on **Auto Schedule**. Your times appear, along with the next change.
2. For each row, set a time and drag its slider to the brightness you want.
3. Choose **Add Time** for another change during the day, or the trash icon to remove one.
4. Choose how long **Change gradually** takes, or turn it off to change at once.

<img src="docs/images/auto-schedule-on.png" width="300" alt="BrightTimer controls with Auto Schedule on, showing 50% at 8:00 AM, 90% at 12:00 PM, 5% at 5:00 PM and a 15-minute gradual change">

Each brightness lasts until the next time in the list. In the picture, the monitor stays at 50% through the morning, goes up to 90% at noon and drops to 5% at 5:00 PM. Changes are saved as you make them.

A gradual change starts at the time you set, and it works for both dimming and brightening. With 25% at 8:00 PM and 15 minutes, the monitor starts dimming at 8:00 PM and reaches 25% at 8:15 PM. If the next time comes sooner, the change finishes by then.

**To pause the schedule,** move the main slider. Choose **Resume Auto Schedule** to go back to it. **To stop it,** turn off **Auto Schedule**. The brightness stays where it is, and your times are kept.

### Step 6: Or match your Mac's brightness

1. In **System Settings > Displays**, choose the built-in display and turn on **Automatically adjust brightness**.
2. Keep the lid open. BrightTimer can't read the screen while it's closed, so your monitors stay as they are until you open it.
3. Turn on **Match Mac Brightness**. Your monitors go to the same percentage as the Mac's screen. This turns off **Auto Schedule** but keeps your times.
4. If your monitors look too bright or too dim next to the Mac, move the slider. BrightTimer remembers the difference and keeps following.

Your monitors follow almost instantly, also when you change the Mac's brightness with its keys.

### Step 7: Start it with your Mac

Turn on **Open at Login**, next to **Auto Schedule**. Otherwise, open BrightTimer again after each restart.

## Good to know

- **Keep it running:** the schedule only works while the app is open. If you quit, the monitor stays at its last brightness.
- **After sleep:** you don't need to do anything. The app goes back to the schedule when your Mac wakes, even if you had moved the slider.
- **What is saved:** your schedule, the **Change gradually** settings, the **Auto Schedule** and **Match Mac Brightness** switches, the difference you chose and the last brightness. If Auto Schedule is on when the app opens, it sets the brightness to the schedule.
- **Quit:** choose **Quit**, or press **Cmd + Q** while the controls are open.
- **Several monitors:** all external monitors get the same percentage, which can look different on each model. Your Mac's built-in display isn't changed.
- **macOS updates:** Match Mac Brightness reads the built-in screen through a part of macOS that Apple doesn't document, so an update could stop it working. The slider and schedule don't depend on it.
- **Monitor buttons:** the app doesn't notice brightness changes made on the monitor itself, so the slider can show a different value.

## Troubleshooting

- **The brightness doesn't change:** look for a message in the controls. It tells you if no monitor is connected or a monitor doesn't respond. Check that DDC/CI is on in the monitor's own menu. If the monitor is connected to the Mac's built-in HDMI port, try a USB-C to DisplayPort or USB-C to HDMI cable. Some monitors also lock their brightness in HDR or dynamic contrast modes.
- **The sun icon is missing:** the notch on a MacBook can hide it when the menu bar is full. Open BrightTimer from Spotlight again, and its controls appear in a window.

## Build from source

You need Xcode 16 or later. Use Xcode 26 or later for the Liquid Glass look on macOS 26 and later.

```bash
git clone https://github.com/not-cr4ck3d/bright-timer.git
cd bright-timer
xcodebuild -project BrightTimer.xcodeproj -target BrightTimer -configuration Release SYMROOT="$PWD/build" build
cp -R build/Release/BrightTimer.app /Applications/
```

To work on the code, open `BrightTimer.xcodeproj` in Xcode and press **Cmd + R**. App Sandbox is off on purpose, because a sandboxed app can't control the monitor this way. The Xcode build runs `scripts/build-m1ddc.sh` to add m1ddc to the app.

## Releases

Pushing a version tag builds `BrightTimer.dmg` and attaches it to a GitHub release:

```bash
git tag v0.3.0
git push origin v0.3.0
```

## Roadmap

- [ ] Support Intel Macs without Homebrew.
- [ ] Possibly, schedule times that follow sunrise and sunset.
- [ ] Set a different brightness for each monitor.

## Credits

BrightTimer includes [m1ddc](https://github.com/waydabber/m1ddc) by waydabber, which talks to the monitor on Apple Silicon Macs. It's used under the MIT License. Its unmodified source and license are in [Vendor/m1ddc](Vendor/m1ddc), and the license is also inside the app.

## License

[MIT](LICENSE)
