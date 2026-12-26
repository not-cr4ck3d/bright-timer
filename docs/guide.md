# Step-by-step guide

You need macOS 14 or later and an external monitor that supports DDC/CI. You only need to set this up once.

## Step 1: Turn on DDC/CI on your monitor

DDC/CI lets software control the monitor's hardware. **A monitor ignores BrightTimer while DDC/CI is off.**

1. Open the menu with the buttons on the monitor itself.
2. Find **DDC/CI**. On Dell monitors it's usually under **Others**. On other brands, look under **System**, **Setup** or **Menu Settings**.
3. Set it to **On**.

## Step 2: Install BrightTimer

1. Download `BrightTimer.dmg` from the [releases page](https://github.com/not-cr4ck3d/bright-timer/releases).
2. Open it and drag **BrightTimer** to **Applications**.

**Intel Macs only:** also run `brew install ddcctl` with [Homebrew](https://brew.sh). This version hasn't been tested on an Intel Mac.

## Step 3: Open the app

Press **Cmd + Space**, type **BrightTimer** and press **Return**. A sun icon appears at the top right of the menu bar. The app has no Dock icon.

macOS blocks the app the first time because it isn't notarized by Apple. To allow it, open **System Settings > Privacy & Security** and choose **Open Anyway**.

## Step 4: Set the brightness

Click the sun icon and drag the slider. It moves in steps of 5%, and your monitor should change. If it doesn't, see [Troubleshooting](../README.md#troubleshooting).

## Step 5: Set your schedule

Turn on **Auto Schedule** to see the graph. Time runs from midnight to midnight, and brightness goes from 0 to 100%. The dotted line marks the current time.

<img src="images/auto-schedule-on.png" width="360" alt="BrightTimer with Auto Schedule on, showing a smooth brightness curve over the day with four points and a dotted line at the current time">

- **Add a point:** right-click an empty spot, or double-click it.
- **Move a point:** drag it. Points snap to 5 minutes and 1%.
- **Remove a point:** right-click it. The last one always stays.
- **Check a time:** hover over the graph to see the time and brightness.

The brightness changes smoothly from each point to the next, and from the last point round to the first. To hold a level, add a second point with the same brightness. In the picture, the monitors are dim overnight, brightest in the early afternoon and dim again by the evening. Changes are saved as you make them.

**To pause the schedule,** move the main slider. It resumes when you choose **Resume Auto Schedule** or your Mac wakes from sleep. **To stop it,** turn off **Auto Schedule**. The brightness stays where it is.

## Step 6: Or match your Mac's brightness

1. In **System Settings > Displays**, choose the built-in display and turn on **Automatically adjust brightness**.
2. Keep the lid open. BrightTimer can't read the screen while it's closed, so your monitors stay as they are until you open it.
3. Turn on **Match Mac Brightness**. Your monitors go to the same percentage as the Mac's screen.
4. If your monitors look too bright or too dim next to the Mac, move the slider. BrightTimer remembers the difference and keeps following.

Your monitors follow almost instantly, also when you change the Mac's brightness with its keys.

## Step 7: Start it with your Mac

Turn on **Open at Login**, next to **Auto Schedule**. Otherwise, open BrightTimer again after each restart.

## Next

See [Good to know](../README.md#good-to-know) for what to expect day to day, and [Troubleshooting](../README.md#troubleshooting) if something doesn't work.
