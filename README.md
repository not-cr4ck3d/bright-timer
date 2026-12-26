# BrightTimer

A small, open-source macOS menu bar app that controls your external monitors' hardware brightness over **DDC/CI** and changes it automatically by time of day.

## The problem

On many external monitors, the Mac's brightness keys don't change the backlight. You have to use the buttons and menu on the monitor itself. A level that suits daytime is often too bright at night, so you do this again every day, on each monitor. Apps that only darken the picture leave the backlight as bright as before.

BrightTimer changes the backlight itself. You choose the times and levels once, and it adjusts all your external monitors for you.

## Features

- **Hardware backlight control:** sets each monitor's own brightness instead of applying a software color overlay.
- **Auto Schedule:** sets the brightness at the times you choose. It starts with 80% at 8 AM and 25% at 8 PM.
- **Gradual changes:** moves to the new brightness over 15 minutes, or a length you choose.
- **All external monitors:** sets every connected external monitor to the same level.
- **Wake catch-up:** rechecks the schedule as soon as your Mac wakes from sleep.
- **Manual override:** moving the slider pauses the schedule until you choose **Resume Auto Schedule** or your Mac wakes from sleep.

This is an early version. It sends brightness commands through a Homebrew command-line tool.

## Step-by-step guide

You need macOS 14 or later and an external monitor that supports DDC/CI. You only need to set this up once.

### Step 1: Turn on DDC/CI on your monitor

BrightTimer changes the brightness through DDC/CI, which lets software control the monitor's hardware. **A monitor ignores these commands while DDC/CI is off**, and a monitor without DDC/CI won't work.

1. Open the menu with the buttons on the monitor itself.
2. Find **DDC/CI**. On Dell monitors it's usually under **Others**. On other brands, look under **System**, **Setup** or **Menu Settings**.
3. Set it to **On**.

### Step 2: Install the command-line tool

Use [Homebrew](https://brew.sh) to install the tool for your Mac's chip:

```bash
# Apple Silicon
brew install m1ddc

# Intel
brew install ddcctl
```

On Apple Silicon, check that your monitor responds. This prints its current brightness as a number:

```bash
m1ddc get luminance
```

If it doesn't and the monitor is connected to the built-in HDMI port, try a USB-C to DisplayPort or USB-C to HDMI cable.

### Step 3: Install BrightTimer

There is no release to download yet, so build the app from source. You need Xcode 16 or later. Use Xcode 26 or later for the Liquid Glass look on macOS 26 and later.

```bash
git clone https://github.com/not-cr4ck3d/bright-timer.git
cd bright-timer
xcodebuild -project BrightTimer.xcodeproj -target BrightTimer -configuration Release SYMROOT="$PWD/build" build
cp -R build/Release/BrightTimer.app /Applications/
```

From the first release, you'll be able to download `BrightTimer.dmg` from the [releases page](https://github.com/not-cr4ck3d/bright-timer/releases) and drag **BrightTimer** to **Applications** instead.

### Step 4: Open the app

Press **Cmd + Space**, type **BrightTimer** and press **Return**. A sun icon appears at the top right of the menu bar. The app has no Dock icon.

If you downloaded the app, macOS blocks it the first time because it isn't notarized by Apple. To allow it, open **System Settings > Privacy & Security** and choose **Open Anyway**.

### Step 5: Set the brightness

Click the sun icon and drag the slider. It moves in steps of 5%, and your monitor should change. If it doesn't, see [Troubleshooting](#troubleshooting).

<img src="docs/images/auto-schedule-off.png" width="300" alt="BrightTimer controls with Auto Schedule off and brightness at 5%">

### Step 6: Set your schedule

1. Turn on **Auto Schedule**. Your times appear, along with the next change.
2. For each row, set a time and drag its slider to the brightness you want.
3. Choose **Add Time** for another change during the day, or the trash icon to remove one.
4. Choose how long **Change gradually** takes, or turn it off to change at once.

<img src="docs/images/auto-schedule-on.png" width="300" alt="BrightTimer controls with Auto Schedule on, showing 80% at 8:00 AM, 5% at 5:00 PM and a 15-minute gradual change">

Each brightness lasts until the next time in the list. For example, 80% at 8:00 AM, 50% at 6:00 PM and 25% at 10:00 PM dims the monitor in two steps. Changes are saved as you make them.

A gradual change starts at the time you set, and it works for both dimming and brightening. With 25% at 8:00 PM and 15 minutes, the monitor starts dimming at 8:00 PM and reaches 25% at 8:15 PM. If the next time comes sooner, the change finishes by then.

**To pause the schedule,** move the main slider. Choose **Resume Auto Schedule** to go back to it. **To stop it,** turn off **Auto Schedule**. The brightness stays where it is, and your times are kept.

### Step 7: Start it with your Mac

Turn on **Open at Login**, next to **Auto Schedule**. Otherwise, open BrightTimer again after each restart.

## Good to know

- **Keep it running:** the schedule only works while the app is open. If you quit, the monitor stays at its last brightness.
- **After sleep:** you don't need to do anything. The app goes back to the schedule when your Mac wakes, even if you had moved the slider.
- **What is saved:** your schedule, the **Change gradually** settings, the **Auto Schedule** switch and the last brightness. If Auto Schedule is on when the app opens, it sets the brightness to the schedule.
- **Quit:** choose **Quit**, or press **Cmd + Q** while the controls are open.
- **Several monitors:** all external monitors get the same percentage, which can look different on each model. Your Mac's built-in display isn't changed.
- **Monitor buttons:** the app doesn't notice brightness changes made on the monitor itself, so the slider can show a different value.

## Troubleshooting

- **The brightness doesn't change:** look for a message in the controls. It tells you if no monitor is connected, the command-line tool is missing or a monitor doesn't respond. Check that DDC/CI is on in the monitor's own menu. Some monitors also lock their brightness in HDR or dynamic contrast modes.
- **The sun icon is missing:** the notch on a MacBook can hide it when the menu bar is full. Open BrightTimer from Spotlight again, and its controls appear in a window.

## Work on the code

Open `BrightTimer.xcodeproj` in Xcode and press **Cmd + R**. App Sandbox is off on purpose, because a sandboxed app can't run the command-line tools.

## Releases

Pushing a version tag builds `BrightTimer.dmg` and attaches it to a GitHub release:

```bash
git tag v0.1.0
git push origin v0.1.0
```

## Roadmap

- [ ] Replace the command-line tools with native `IOAVService` I2C calls, so Homebrew isn't needed.
- [ ] Set a different brightness for each monitor.

## Credits

BrightTimer uses [m1ddc](https://github.com/waydabber/m1ddc) by waydabber (MIT License) to talk to the monitor on Apple Silicon Macs.

You install it separately with Homebrew. BrightTimer runs it as a command-line tool and doesn't include its code.

## License

[MIT](LICENSE)
