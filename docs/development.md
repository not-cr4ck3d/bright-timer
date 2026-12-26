# Development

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

If GitHub doesn't run the build, make `BrightTimer.dmg` on a Mac by following the steps in [release.yml](../.github/workflows/release.yml), and attach it to the release by hand.

## Roadmap

- [ ] Support Intel Macs without Homebrew.
- [ ] Possibly, schedule times that follow sunrise and sunset.
- [ ] Set a different brightness for each monitor.

Back to the [README](../README.md).
