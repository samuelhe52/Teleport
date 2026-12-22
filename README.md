<div align="center">
  <img src="Resources/teleport-icon.webp" alt="Teleport app icon" width="200"/>

  <h1>Teleport</h1>

  <p>Simulate iOS device locations from your Mac, on simulators and physical devices over USB or Wi-Fi.</p>

  <p>
    <img src="https://img.shields.io/badge/platform-macOS%2014%2B-34C759" alt="macOS 14 or later" />
    <img src="https://img.shields.io/badge/license-MIT-blue" alt="MIT License" />
    <a href="https://github.com/samuelhe52/Teleport/releases/latest"><img src="https://img.shields.io/badge/Download-Latest%20release-007AFF?logo=apple&logoColor=white" alt="Download the latest Teleport release" /></a>
  </p>

  <p><a href="README.zh-CN.md">简体中文</a> · <a href="README.zh-TW.md">繁體中文</a> · <a href="#install">Install</a></p>
</div>

---

Test geofences, navigation and movement tracking without leaving your desk. Click the map, hit Simulate, and your iPhone or simulator thinks it's there.

![Teleport – location simulation](Resources/screenshot-main.jpg)

## Features

- **Simulators and real iPhones** — over USB or Wi-Fi, from the same app
- **Pick any location** — click the map, search by name, or type coordinates, and save the places you come back to
- **Virtual joystick** — move the simulated location around in real time
- **Routes** — draw straight lines between stops, or follow real roads with Apple Maps driving or walking directions
- **Playback control** — use recorded timing, a fixed interval, or a target travel speed
- **Route library and GPX** — save, rename, edit, and duplicate routes, or import and export them as GPX
- **Interface language** — English, Simplified Chinese or Traditional Chinese, chosen in Settings independently of the system language

![Teleport – route builder](Resources/screenshot-route.jpg)

## Requirements

For simulators:

- macOS 14 or later
- Xcode, installed and opened at least once

Physical iPhones, including those on iOS 27, also need:

- Developer Mode enabled on the iPhone
- `python3` and `pymobiledevice3` 5.0 or newer:

  ```sh
  python3 -m pip install --upgrade pymobiledevice3
  ```

- For Wi-Fi: pair over USB first, then keep the iPhone unlocked on the same network

## Install

### Homebrew

```sh
brew tap samuelhe52/teleport
brew trust --cask samuelhe52/teleport/teleport-location
brew install --cask teleport-location
```

### Direct download

Download the latest `.dmg` from [Releases](https://github.com/samuelhe52/Teleport/releases), drag `Teleport.app` to Applications, and launch it.

## Getting Started

1. Select a device and click `Connect`.
2. Pick a location on the map, by search, or by coordinates.
3. Click `Simulate`, and `Stop` when you're done.

A physical iPhone asks for your Mac's administrator password when its connection tunnel starts.

## Troubleshooting

**macOS says developer tools are missing**

```sh
xcode-select --install
```

**`xcrun` points at the wrong Xcode**

```sh
sudo xcode-select -s /Applications/Xcode.app/Contents/Developer
```

Then open Xcode once to let it finish setup.

**Teleport can't find `pymobiledevice3`**

Install it with the `python3` Teleport reports in the app. It shows the exact command to run.

**An iPhone doesn't show up over Wi-Fi**

Connect it over USB once, then check that it's unlocked and on the same network as your Mac.

**Search only returns places in China**

In mainland China, Apple Maps search tends to stay within the country. Searching overseas usually needs a VPN, but you can still pan the map anywhere and pick a spot by hand.

## Build from Source

Open `Teleport.xcodeproj` in Xcode and run the `Teleport` scheme, or use the command line:

```sh
make build    # Debug build
make launch   # build, then (re)launch the app
make format   # format the code with swift format
make lint     # check formatting
```

## Disclaimer

Teleport is meant for developer testing and debugging. Using it for anything else is on you — the app and its developer aren't responsible for whatever happens.

---

Teleport is built with SwiftUI and MapKit, and was originally called iOSAnywhere.
