# BrightTimer

A small, open-source macOS menu bar app that controls your external monitors' hardware brightness over **DDC/CI** and changes it automatically by time of day.

<p>
  <img src="docs/images/auto-schedule-on.png" width="360" align="top" alt="BrightTimer with Auto Schedule on, showing a smooth brightness curve over the day with four points and a dotted line at the current time">
</p>

## The problem

On many external monitors, the Mac's brightness keys don't change the backlight. You have to use the buttons and menu on the monitor itself, and with multiple monitors and variable sunlight in the room, this becomes gnarly. A level that suits daytime is often too bright at night, so you do this again every day.

## Download the app

**[Download BrightTimer.dmg](https://github.com/not-cr4ck3d/bright-timer/releases/latest/download/BrightTimer.dmg)** (free and OSS, for macOS 14 or later). This is an early version.

Open it and drag **BrightTimer** to **Applications**. macOS blocks it the first time because it isn't notarized by Apple. [Step 3 of the guide](docs/guide.md#step-3-open-the-app) shows how to allow it.

What it does:

- **Hardware backlight control:** sets each monitor's own brightness instead of applying a software color overlay.
- **Auto Schedule:** follows a smooth brightness curve that you shape on a graph of the day.
- **Match Mac Brightness:** follows your MacBook's screen, including its automatic brightness, instead of a schedule.
- **All external monitors:** sets every connected external monitor to the same level.
- **Wake catch-up:** rechecks the schedule as soon as your Mac wakes from sleep.
- **Manual override:** move the slider at any time to pause the schedule.

BrightTimer is small and uses few of your Mac's resources while it's open:

| | BrightTimer 0.2.0 |
|---|---|
| Memory (RAM) | About 40 MB |
| Processor | About 12 seconds of CPU time in 12 hours |
| Disk space | Less than 1 MB |

These were measured on one Mac with an M4 chip and macOS 27.3, after the app had been open for about 12 hours. With both automatic modes off, it used no measurable CPU time over a minute. Your numbers will vary with your Mac and the mode you use. To check yours, open **Activity Monitor** and search for BrightTimer.

## Choose how it adjusts

Only one of these can be on at a time. You can switch whenever you like, and your curve is kept.

### Auto Schedule: your own curve

Your monitors follow a smooth curve that you draw on a graph of the day, from midnight to midnight and from 0 to 100%. Right-click to add a point, then drag it to the time and level you want. Choose this if you use your MacBook with the lid closed, or want the same levels every day.

The curve in the [picture at the top](#brighttimer) stays under 10% overnight, rises through the morning to almost 60% in the early afternoon, and is back under 15% by the evening. [Step 5](docs/guide.md#step-5-set-your-schedule) shows how to shape your own.

**The curve follows the clock, not the sun.** A point at 8:00 AM stays at 8:00 AM when daylight saving time starts or ends, and BrightTimer doesn't know when the sun rises where you are. You may want to move your points as the seasons change.

### Match Mac Brightness: the light in the room

Your monitors follow your MacBook's screen, which macOS can adjust to the light in the room. Choose this if the light changes a lot, or you don't want to set times. It follows the real light, so there's nothing to change with the seasons.

## Ask your agent to set it up

If you use an AI agent that can run commands on your Mac, paste this:

```text
Set up BrightTimer on my Mac by following https://raw.githubusercontent.com/not-cr4ck3d/bright-timer/main/skills/setup-brighttimer/SKILL.md
```

It installs the app, checks your monitor and sets the schedule you ask for. You still turn on DDC/CI on the monitor and approve the app yourself. The instructions are also an [agent skill](skills/setup-brighttimer) that you can read first or add to your agent.

To do it yourself, follow the [step-by-step guide](docs/guide.md).

## Step-by-step guide

You need macOS 14 or later and an external monitor that supports DDC/CI. [Download the app](#download-the-app), then follow the guide:

**[Open the step-by-step guide](docs/guide.md)**

It covers turning on DDC/CI on your monitor, installing the app and allowing it the first time, setting the brightness, shaping your schedule, matching your Mac's brightness, and starting BrightTimer with your Mac.

## Good to know

- **Keep it running:** the schedule only works while the app is open. If you quit, the monitor stays at its last brightness.
- **What is saved:** your curve, the **Auto Schedule** and **Match Mac Brightness** switches, the difference you chose and the last brightness. If Auto Schedule is on when the app opens, it sets the brightness to the schedule.
- **Quit:** choose **Quit**, or press **Cmd + Q** while the controls are open.
- **Several monitors:** the same percentage can look different on each model. Your Mac's built-in display isn't changed.
- **macOS updates:** Match Mac Brightness reads the built-in screen through a part of macOS that Apple doesn't document, so an update could stop it working. The slider and schedule don't depend on it.
- **Monitor buttons:** the app doesn't notice brightness changes made on the monitor itself, so the slider can show a different value.

### Troubleshooting

- **The brightness doesn't change:** look for a message in the controls. It tells you if no monitor is connected or a monitor doesn't respond. Check that DDC/CI is on in the monitor's own menu. If the monitor is connected to the Mac's built-in HDMI port, try a USB-C to DisplayPort or USB-C to HDMI cable. Some monitors also lock their brightness in HDR or dynamic contrast modes.
- **The sun icon is missing:** the notch on a MacBook can hide it when the menu bar is full. Open BrightTimer from Spotlight again, and its controls appear in a window.

## Security

- **Stays on your Mac:** BrightTimer has no network code. It doesn't collect or send anything, and your settings are saved only on your Mac.
- **No admin rights:** it never asks for your password.
- **Protected while it runs:** from version 0.3.1, the app and its monitor tool use Apple's hardened runtime, which stops other software from loading its own code into them.
- **App Sandbox is off:** a sandboxed app can't control the monitor this way, so BrightTimer has the same access to your files as other apps you run outside the sandbox.
- **Not notarized:** Apple hasn't checked the app for malware, so macOS blocks it the first time. Only download it from the [releases page](https://github.com/not-cr4ck3d/bright-timer/releases). Each release lists a SHA-256 checksum. To compare it with your download, run `shasum -a 256 ~/Downloads/BrightTimer.dmg`.

Found a security problem? [Open an issue](https://github.com/not-cr4ck3d/bright-timer/issues), but leave out the details and ask for a private way to share them.

## Credits

BrightTimer includes [m1ddc](https://github.com/waydabber/m1ddc) by waydabber, which talks to the monitor on Apple Silicon Macs. It's used under the MIT License. Its unmodified source and license are in [Vendor/m1ddc](Vendor/m1ddc), and the license is also inside the app.

BrightTimer itself is under the [MIT License](LICENSE). To build it, make a release or see what's planned, read the [development notes](docs/development.md).
