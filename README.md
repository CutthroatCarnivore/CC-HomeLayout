# CC HomeLayout

An offline iPhone layout editor with an experimental USB restore tool for macOS. Create presets, arrange the Dock and Home Screen pages, and edit folders with multiple pages. Requires iOS 17 or later.

**The IPA alone cannot read or move system icons.** The Mac tool uses Apple Configurator’s cfgutil. Compatibility varies by iOS and Configurator version. Physical restore has not been verified on iOS 27. This is an app-order snapshot, not a full device backup. Widgets, gaps, web clips, repeated icons, hidden page settings and Focus assignments are unsupported. Some snapshots may omit details or fail validation. Keep screenshots of your Home Screen.

## Install

Download [CC-HomeLayout.ipa and homelayout.py](https://github.com/CutthroatCarnivore/CC-HomeLayout/releases/latest). The IPA is unsigned. Sign it using your own Apple account with your preferred sideloading tool, or generate the Xcode project below and select your team in Signing & Capabilities.

On the Mac install [Apple Configurator](https://apps.apple.com/us/app/apple-configurator/id1037126344) and Python 3.11 or newer. Quit Configurator before running the USB commands. Connect only your unlocked iPhone by USB and accept the trust prompt. In Terminal, from the folder containing homelayout.py, run

```sh
python3 -m venv .venv
source .venv/bin/activate
python -m pip install pymobiledevice3
python homelayout.py backup
```

## Save and restore

1. Keep Original.json safe. AirDrop a copy to Files on the iPhone and select **Import JSON**. These files reveal your apps and folder names. Keep them private.
2. Swipe right on a preset to duplicate. Tap the copy. Choose **Edit** to reorder or delete, use arrows to move icons, or tap a folder to edit its contents. Enter one bundle ID per line with a blank line between folder pages. Add a folder with **Add or arrange**. Preserve every app exactly once.
3. Choose **Export for Mac** and send HomeLayout.json back to the Mac. In the same Terminal environment run

```sh
python homelayout.py apply HomeLayout.json
```

4. Review the device, fresh backup path and proposed layout before typing APPLY. The tool checks the app set and reads the layout back. If the command fails, inspect your phone before retrying. To attempt rollback, run the same command with the full path to Original.json. Changes in the app set will block rollback.

## Build and test

Requires Xcode, XcodeGen and Python. Run from the repository root.

```sh
bash build.sh
swiftc App/Layout.swift tests/main.swift -o /tmp/cc-layout-tests && /tmp/cc-layout-tests
python3 -m unittest test_usb
```

Tests exercise Swift serialization and validation, conversion and mocked USB operations. They do not establish device compatibility.

[USB layout format reference](https://github.com/tmad4000/iphone-layout-tool) · [pymobiledevice3](https://github.com/doronz88/pymobiledevice3)
