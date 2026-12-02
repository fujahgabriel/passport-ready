# Setup: build and run in Xcode

This guide takes you from the downloaded project to the app running on a simulator or your iPhone. No prior iOS experience needed.

## 1. Install the tools (once)

1. **Xcode 16 or later** from the Mac App Store. Open it once and let it finish installing components.
2. **Accept the Xcode license.** Open Terminal and run:
   ```sh
   sudo xcodebuild -license accept
   ```
   You'll need to do this again after Xcode updates.
3. **An iOS simulator.** In Xcode, open **Settings → Components** (called **Platforms** in older versions) and install an iOS runtime if none is listed.
4. **Homebrew**, if you don't have it: see [brew.sh](https://brew.sh).
5. **XcodeGen**, which creates the Xcode project file:
   ```sh
   brew install xcodegen
   ```

## 2. Open the project

1. Unzip the project and open Terminal in its folder:
   ```sh
   cd path/to/passport-app
   ```
2. Generate the project and open it in Xcode:
   ```sh
   make open
   ```
   This runs `xcodegen generate`, then opens `PassportPhoto.xcodeproj`.

> The `.xcodeproj` isn't included in the download because it's generated. After you change `project.yml` or anything in `Configs/`, run `make project` again.

## 3. Run on the simulator

1. In the Xcode toolbar, check that the scheme says **PassportPhoto**.
2. Click the device menu next to it and choose an iPhone simulator, for example **iPhone 16**.
3. Press **⌘R** (or the ▶︎ Run button). The first build takes a minute.
4. The app opens with its introduction.

**The simulator has no camera.** To try the full flow:
1. Drag a portrait photo of a face from Finder onto the simulator window. It's saved to the simulator's Photos.
2. In the app, tap **Choose from library** and pick it.

## 4. Run on your iPhone

1. Connect your iPhone with a cable, or use the same Wi-Fi network after pairing once by cable.
2. On the iPhone, turn on **Settings → Privacy & Security → Developer Mode** and restart when asked (iOS 16 or later).
3. In Xcode, open **Settings → Accounts** and sign in with your Apple ID. A free account works for personal testing.
4. Find your **Team ID**: Settings → Accounts → select your team. It's also at [developer.apple.com/account](https://developer.apple.com/account) under Membership.
5. Create `Configs/Local.xcconfig` in the project folder with:
   ```
   DEVELOPMENT_TEAM = YOURTEAMID
   BUNDLE_ID_PREFIX = com.yourname
   ```
   The bundle prefix must be unique to you. Free accounts can't use someone else's.
6. Run `make project`, then choose your iPhone in Xcode's device menu and press **⌘R**.
7. If the iPhone says "Untrusted Developer", go to **Settings → General → VPN & Device Management**, tap your Apple ID, then **Trust**.

## 5. Run the tests

In Xcode, press **⌘U**. Or in Terminal:

```sh
make test                             # newest installed iPhone simulator
make test SIMULATOR="iPhone 16"       # a specific simulator
```

## 6. Build a release (optional)

1. In Xcode choose **Any iOS Device (arm64)** as the destination.
2. Select **Product → Archive**.
3. In the Organizer window, choose **Distribute App** to upload to TestFlight or the App Store. This needs a paid Apple Developer account.

## Troubleshooting

| Problem | Fix |
|---|---|
| "You have not agreed to the Xcode license agreements" | `sudo xcodebuild -license accept`, again after every Xcode update |
| `make: xcodegen: command not found` | `brew install xcodegen` |
| "Unable to find a device matching the provided destination" | Install a simulator runtime (step 1.3), or run `make test SIMULATOR="<name>"` using a name from `xcrun simctl list devices available` |
| "Signing for PassportPhoto requires a development team" | Add `DEVELOPMENT_TEAM` to `Configs/Local.xcconfig` (step 4.5), then `make project` |
| "Failed to register bundle identifier" | Choose a different `BUNDLE_ID_PREFIX` in `Configs/Local.xcconfig` |
| Build settings changes don't take effect | Run `make project` again after editing `project.yml` or `Configs/` |
| Camera shows "Camera unavailable" | Expected in the simulator. Use **Choose from library**, or run on an iPhone |
| Anything else odd | `make clean`, then `make open` |

Next: [customise the app](CUSTOMIZING.md), or read the [contributor guide](../CONTRIBUTING.md).
