# AniLiberty tvOS

This is a standalone **Apple TV (tvOS)** app for browsing the AniLiberty catalog. It is not an iOS app; its source code is in `AnilibriaTV/`.

## Background and attribution

This app is based on the original AniLiberty iOS client by [Ivan Morozov (@Allui)](https://github.com/Allui). Original project: [anilibria-ios](https://github.com/anilibria/anilibria-ios). The interface and app in this version have been adapted for tvOS.

## Build

Open `Anilibria.xcodeproj` in Xcode, select the `AniLiberty` scheme, and build the `Anilibria TV` target for tvOS. The minimum tvOS version configured in the project is 15.0. To install the app on a device, configure code signing and a provisioning profile in Xcode.

## Code use and license

The original client and this project based on it are distributed under the **GNU General Public License v3.0 (GPL-3.0)**. When using, modifying, or distributing the code, comply with GPL-3.0 and preserve the required copyright and license notices. The full license text is available in [`LICENSE`](LICENSE).

Original iOS client author: © 2020 Ivan Morozov. tvOS-specific changes were made in this project with assistance from GitHub Copilot, an AI programming assistant.
