---
name: setup-brighttimer
description: Installs and sets up BrightTimer, a macOS menu bar app that controls external monitors' brightness over DDC/CI. Use when someone asks to install, set up or configure BrightTimer, change its brightness schedule, or have their external monitor's brightness follow the time of day or their Mac's screen.
license: MIT
compatibility: Requires macOS 14 or later, a shell on the user's own Mac, and internet access.
---

# Set up BrightTimer

Install BrightTimer on the user's Mac, check that it controls their monitor, and set it to change the brightness the way they want.

## Rules

- Ask before you install anything, replace an installed copy, or change an existing schedule.
- Never remove the quarantine attribute, turn off Gatekeeper, or use `sudo`. If macOS blocks the app, only the user can allow it.
- Don't change other settings, and don't send information about the Mac anywhere.
- Some steps need the user's hands: the monitor's own menu, macOS approvals, and switches in the app. Say exactly what to do, then wait.

If the user only wants a different schedule, go to step 5.

## 1. Check the Mac

```bash
sw_vers -productVersion
uname -m
system_profiler SPDisplaysDataType
ls -d /Applications/BrightTimer.app
```

- macOS must be 14 or later.
- `arm64` is Apple Silicon. `x86_64` is Intel, which also needs `ddcctl` and hasn't been tested. Tell the user, and ask before you run `brew install ddcctl`. If Homebrew is missing, stop and tell them. The app looks for the tool at `/usr/local/bin/ddcctl`.
- There must be an external monitor. If there isn't, ask the user to connect one.
- If BrightTimer is already installed, don't install it again unless the user wants to update it. Its version is in:

```bash
defaults read /Applications/BrightTimer.app/Contents/Info CFBundleShortVersionString
```

The graph needs version 0.3.0 or later.

## 2. Install the app

First tell the user, and wait for a yes:

- You will download BrightTimer from `https://github.com/not-cr4ck3d/bright-timer/releases` and copy it to Applications.
- The app is open source, but **Apple hasn't notarized it**, so Apple hasn't checked it for malware. macOS might not show its usual warning for a download made from the command line, so this is their chance to decide.

Then download it and compare its checksum with the one GitHub lists:

```bash
work=$(mktemp -d)
curl -fsSL -o "$work/release.json" https://api.github.com/repos/not-cr4ck3d/bright-timer/releases/latest
curl -fsSL -o "$work/BrightTimer.dmg" https://github.com/not-cr4ck3d/bright-timer/releases/latest/download/BrightTimer.dmg
grep -Eo '"digest": *"sha256:[0-9a-f]{64}"' "$work/release.json"
shasum -a 256 "$work/BrightTimer.dmg"
echo "$work"
```

**Stop if the two values differ or GitHub lists none.** This shows that the download is complete and unchanged, not that Apple has checked it.

If a copy is already installed, ask the user to quit it, and move it to the Trash rather than deleting it. Then install, using the folder printed above as `$work`:

```bash
hdiutil attach -nobrowse -readonly -mountpoint "$work/volume" "$work/BrightTimer.dmg"
ditto "$work/volume/BrightTimer.app" /Applications/BrightTimer.app
hdiutil detach "$work/volume"
codesign --verify --strict --deep /Applications/BrightTimer.app
```

Newer macOS versions print a warning that `hdiutil attach` is deprecated. It still works, so ignore the warning.

Don't open the app yet. Auto Schedule is on in a new install, so opening the app changes the brightness straight away.

## 3. Turn on DDC/CI

DDC/CI lets software control the monitor. You can't turn it on from the Mac, so ask the user to:

1. Open the menu with the buttons on the monitor itself.
2. Find **DDC/CI**. On Dell monitors it's usually under **Others**. On other brands, look under **System**, **Setup** or **Menu Settings**.
3. Set it to **On**.

On Apple Silicon, check it with the tool inside the app. These commands only read:

```bash
/Applications/BrightTimer.app/Contents/Helpers/m1ddc display list
/Applications/BrightTimer.app/Contents/Helpers/m1ddc display 1 get luminance
```

Use each number from the list. A number from 0 to 100 means the monitor responds. A failed read doesn't prove that it can't be controlled, because some monitors answer reads badly. Carry on, and let the slider in step 6 decide.

## 4. Choose a mode

Ask which one the user wants. Only one can be on at a time.

- **Auto Schedule** follows a smooth curve through times and levels they choose. It suits a closed MacBook lid, or the same levels every day. Times follow the clock, not the sun.
- **Match Mac Brightness** follows the MacBook's own screen, which can adjust to the light in the room. The lid must stay open.

For Match Mac Brightness, go to step 6.

## 5. Set the schedule

Ask what times and levels they want. If they aren't sure, suggest this and adjust it with them:

| Time | Brightness |
|---|---|
| 05:00 | 8% |
| 09:00 | 22% |
| 13:40 | 58% |
| 17:20 | 14% |

The brightness changes smoothly from each point to the next, and from the last point round to the first. To hold a level, use two points with the same brightness. Use 5-minute steps, like the graph in the app.

The user can shape the curve on the graph themselves, or you can set it with [scripts/set-schedule.sh](scripts/set-schedule.sh). If you only have this file, download the script, and read it before you run it:

```bash
curl -fsSL -o "$(mktemp -d)/set-schedule.sh" -w '%{filename_effective}\n' https://raw.githubusercontent.com/not-cr4ck3d/bright-timer/main/skills/setup-brighttimer/scripts/set-schedule.sh
```

1. Check the points. This changes nothing:

   ```bash
   bash set-schedule.sh --check 05:00=8 09:00=22 13:40=58 17:20=14
   ```

2. If BrightTimer has been used before, show the user the new points and get a yes, because they replace the whole curve.
3. If BrightTimer is open, ask the user to click the sun icon and choose **Quit**. It reads its settings only when it opens.
4. Save the schedule. This also turns on Auto Schedule and turns off Match Mac Brightness:

   ```bash
   bash set-schedule.sh 05:00=8 09:00=22 13:40=58 17:20=14
   ```

Keep the backup path and the restore command that it prints for step 7. If it reports an error, don't write the settings another way. Tell the user, and offer the graph instead.

## 6. Open it and check

Tell the user that the brightness may change now, then open the app:

```bash
open /Applications/BrightTimer.app
```

If macOS blocks it, ask the user to open **System Settings > Privacy & Security** and choose **Open Anyway**.

Then ask the user to:

1. Click the sun icon at the top right of the menu bar. If the icon is hidden, opening BrightTimer again shows the controls in a window.
2. Drag the slider and say whether the monitor changes. Their answer is the real test.
3. Turn on the mode they chose. For Auto Schedule, check that the graph shows their curve, and choose **Resume Auto Schedule** if that button is there.
4. Turn on **Open at Login** if they want BrightTimer to start with the Mac. Don't edit login items yourself.

If the monitor doesn't change:

- Read the message in the controls, and check DDC/CI again.
- On the Mac's built-in HDMI port, try a USB-C to DisplayPort or USB-C to HDMI cable.
- Turn off HDR or dynamic contrast on the monitor, because some lock the brightness in those modes.

## 7. Finish

Tell the user:

- Which version you installed and where, and which mode and schedule are on.
- What is still left for them to do, and anything you couldn't check.
- That the schedule only works while BrightTimer is open.
- How to undo it: turn off **Open at Login**, choose **Quit**, and move BrightTimer from Applications to the Trash. If you set a schedule, include the backup path and the restore command.
