# BrightTimer

A small, open-source macOS menu bar app that controls your external monitors' hardware brightness over **DDC/CI** and changes it automatically by time of day.

<p>
  <img src="docs/images/auto-schedule-off.png" width="300" align="top" alt="BrightTimer controls with all switches off and brightness at 0%">
  <img src="docs/images/auto-schedule-on.png" width="360" align="top" alt="BrightTimer with Auto Schedule on, showing a smooth brightness curve over the day with four points and a dotted line at the current time">
</p>

## The problem

On many external monitors, the Mac's brightness keys don't change the backlight. You have to use the buttons and menu on the monitor itself, and with multiple monitors and variable sunlight in the room, this becomes gnarly. A level that suits daytime is often too bright at night, so you do this again every day.

## Features

- **Hardware backlight control:** sets each monitor's own brightness instead of applying a software color overlay.
- **Auto Schedule:** follows a smooth brightness curve that you shape on a graph of the day.
- **Match Mac Brightness:** follows your MacBook's screen, including its automatic brightness, instead of a schedule.
- **All external monitors:** sets every connected external monitor to the same level.
- **Wake catch-up:** rechecks the schedule as soon as your Mac wakes from sleep.
- **Manual override:** move the slider at any time to pause the schedule.

This is an early version.

## Choose how it adjusts

Only one of these can be on at a time. You can switch whenever you like, and your curve is kept.

### Auto Schedule: your own curve

Your monitors follow a smooth curve that you draw on a graph of the day, from midnight to midnight and from 0 to 100%. Right-click to add a point, then drag it to the time and level you want. Choose this if you use your MacBook with the lid closed, or want the same levels every day.

The curve in the [picture at the top](#brighttimer) stays under 10% overnight, rises through the morning to almost 60% in the early afternoon, and is back under 15% by the evening. [Step 5](#step-5-set-your-schedule) shows how to shape your own.

**The curve follows the clock, not the sun.** A point at 8:00 AM stays at 8:00 AM when daylight saving time starts or ends, and BrightTimer doesn't know when the sun rises where you are. You may want to move your points as the seasons change.

### Match Mac Brightness: the light in the room

Your monitors follow your MacBook's screen, which macOS can adjust to the light in the room. Choose this if the light changes a lot, or you don't want to set times. It follows the real light, so there's nothing to change with the seasons.

## What it costs to run

**Free and OSS.** BrightTimer uses few of your Mac's resources while it's open:

| | BrightTimer 0.2.0 |
|---|---|
| Memory (RAM) | About 40 MB |
| Processor | About 12 seconds of CPU time in 12 hours |
| Disk space | Less than 1 MB |

These were measured on one Mac with an M4 chip and macOS 27.3, after the app had been open for about 12 hours. With both automatic modes off, it used no measurable CPU time over a minute. Your numbers will vary with your Mac and the mode you use. To check yours, open **Activity Monitor** and search for BrightTimer.

## Ask your agent to set it up

If you use an AI agent that can run commands on your Mac, paste this:

```text
Set up BrightTimer on my Mac by following https://raw.githubusercontent.com/not-cr4ck3d/bright-timer/main/skills/setup-brighttimer/SKILL.md
```

It installs the app, checks your monitor and sets the schedule you ask for. You still turn on DDC/CI on the monitor and approve the app yourself. The instructions are also an [agent skill](skills/setup-brighttimer) that you can read first or add to your agent.

To do it yourself, follow the guide below.

## Step-by-step guide

You need macOS 14 or later and an external monitor that supports DDC/CI. You only need to set this up once.

### Step 1: Turn on DDC/CI on your monitor

DDC/CI lets software control the monitor's hardware. **A monitor ignores BrightTimer while DDC/CI is off.**

1. Open the menu with the buttons on the monitor itself.
2. Find **DDC/CI**. On Dell monitors it's usually under **Others**. On other brands, look under **System**, **Setup** or **Menu Settings**.
3. Set it to **On**.

### Step 2: Install BrightTimer

1. Download `BrightTimer.dmg` from the [releases page](https://github.com/not-cr4ck3d/bright-timer/releases).
2. Open it and drag **BrightTimer** to **Applications**.

**Intel Macs only:** also run `brew install ddcctl` with [Homebrew](https://brew.sh). This version hasn't been tested on an Intel Mac.

### Step 3: Open the app

Press **Cmd + Space**, type **BrightTimer** and press **Return**. A sun icon appears at the top right of the menu bar. The app has no Dock icon.

macOS blocks the app the first time because it isn't notarized by Apple. To allow it, open **System Settings > Privacy & Security** and choose **Open Anyway**.

### Step 4: Set the brightness

Click the sun icon and drag the slider. It moves in steps of 5%, and your monitor should change. If it doesn't, see [Troubleshooting](#troubleshooting).

### Step 5: Set your schedule

Turn on **Auto Schedule** to see the graph. Time runs from midnight to midnight, and brightness goes from 0 to 100%. The dotted line marks the current time.

- **Add a point:** right-click an empty spot, or double-click it.
- **Move a point:** drag it. Points snap to 5 minutes and 1%.
- **Remove a point:** right-click it. The last one always stays.
- **Check a time:** hover over the graph to see the time and brightness.

The brightness changes smoothly from each point to the next, and from the last point round to the first. To hold a level, add a second point with the same brightness. In the [picture at the top](#brighttimer), the monitors are dim overnight, brightest in the early afternoon and dim again by the evening. Changes are saved as you make them.

**To pause the schedule,** move the main slider. It resumes when you choose **Resume Auto Schedule** or your Mac wakes from sleep. **To stop it,** turn off **Auto Schedule**. The brightness stays where it is.

### Step 6: Or match your Mac's brightness

1. In **System Settings > Displays**, choose the built-in display and turn on **Automatically adjust brightness**.
2. Keep the lid open. BrightTimer can't read the screen while it's closed, so your monitors stay as they are until you open it.
3. Turn on **Match Mac Brightness**. Your monitors go to the same percentage as the Mac's screen.
4. If your monitors look too bright or too dim next to the Mac, move the slider. BrightTimer remembers the difference and keeps following.

Your monitors follow almost instantly, also when you change the Mac's brightness with its keys.

### Step 7: Start it with your Mac

Turn on **Open at Login**, next to **Auto Schedule**. Otherwise, open BrightTimer again after each restart.

## Good to know

- **Keep it running:** the schedule only works while the app is open. If you quit, the monitor stays at its last brightness.
- **What is saved:** your curve, the **Auto Schedule** and **Match Mac Brightness** switches, the difference you chose and the last brightness. If Auto Schedule is on when the app opens, it sets the brightness to the schedule.
- **Quit:** choose **Quit**, or press **Cmd + Q** while the controls are open.
- **Several monitors:** the same percentage can look different on each model. Your Mac's built-in display isn't changed.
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

To work on the code, open `BrightTimer.xcodeproj` in Xcode and press **Cmd + R**. App Sandbox is off on purpose, because a sandboxed app can't control the monitor this way. The Xcode build runs `scripts/build-m1ddc.sh` to add m1ddc to the app. Run the checks with `scripts/test.sh`.

## Releases

Pushing a version tag builds `BrightTimer.dmg` and attaches it to a GitHub release:

```bash
git tag v0.4.0
git push origin v0.4.0
```

## Roadmap

- [ ] Support Intel Macs without Homebrew.
- [ ] Possibly, schedule times that follow sunrise and sunset.
- [ ] Set a different brightness for each monitor.

## Credits

BrightTimer includes [m1ddc](https://github.com/waydabber/m1ddc) by waydabber, which talks to the monitor on Apple Silicon Macs. It's used under the MIT License. Its unmodified source and license are in [Vendor/m1ddc](Vendor/m1ddc), and the license is also inside the app.

## License

[MIT](LICENSE)
