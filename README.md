# HermesEnabler 2

[English](README.md) · [Tiếng Việt](README.vi.md) · [한국어](README.ko.md) · [简体中文](README.zh-CN.md) · [繁體中文](README.zh-TW.md) · [日本語](README.ja.md) · [Español](README.es.md) · [Français](README.fr.md) · [Deutsch](README.de.md) · [Português](README.pt.md)

![](image.png)

> Supported on watchOS 27.0 through 27.3 beta 1.
> If you’re using an unsupported watchOS version, use [Clocky](https://github.com/pookjw/Clocky).

> **watchOS 27.3 (24S310) experimental face-sync path:** the MobileGestalt cache
> write is blocked on 27.3 release, so the original unlock reports
> "MobileGestalt Access Failed". On this build the two modern Hermès face bundles
> (Faubourg Party 2025 and Fathom and Wonder 2026) can be installed via the
> watch-face sync path instead: tap **Enable All Hermès Faces** in HermesCompanion
> and reload `nanotimekitcompaniond` with
> `scripts/reload_nanotimekitcompaniond.sh <iPhone-UDID>`. Only the 2025 face
> renders reliably; the 2026 face crashes ClockFace on 27.3 and the five older
> Hermès bundle faces render black. See [docs/watchos-27.3.md](docs/watchos-27.3.md)
> for details, requirements, and the reverse-engineering notes.

## Installation

### macOS

On macOS you can install the prebuilt IPA with Sideloadly or build the app directly with Xcode. Either way, the iPhone must be paired with the target Apple Watch, and the Watch must run a supported watchOS version.

#### Install the IPA

1. Download the IPA from [Releases](https://github.com/pookjw/HermesEnabler/releases).
2. Install [Sideloadly](https://sideloadly.io) on your Mac, connect your iPhone with a cable, and select it in Sideloadly.
3. Drag the IPA into Sideloadly and enter your Apple ID. Turn off **Use automatic bundle ID**, set a fixed Bundle Identifier, and start signing.
4. On the iPhone, open **Settings → General → VPN & Device Management** and trust your developer certificate.
5. On the iPhone, open **Settings → Privacy & Security → Developer Mode**, turn it on, restart, and confirm.
6. On the iPhone, open the **Watch** app, go to **My Watch → Apps**, and install **HermesEnabler2** on the Watch.
7. On the Apple Watch, open **Settings → Privacy & Security → Developer Mode**, turn it on, restart, and confirm. If the option is not shown, install the Watch app first and check again.
8. Open **HermesEnabler2** on your Apple Watch and follow the steps in the app.

#### Build with Xcode

1. Open [HermesEnabler2.xcodeproj](HermesEnabler2.xcodeproj) in Xcode.
2. Select your Apple Watch as the run destination and click **Run**.
3. Open **HermesEnabler2** on your Apple Watch and follow the steps in the app.

### Windows

Windows uses [WatchBridge](https://github.com/AdminZachary/iloader-for-windows), a community tool that prepares Developer Mode and installs an IPA containing both an iPhone host app and a Watch app. It is not affiliated with Apple or with this project.

1. Install **Apple Mobile Device Service** by installing [iTunes](https://www.apple.com/itunes/) or the **Apple Devices** app from the Microsoft Store. WatchBridge needs it for USB and Wi-Fi communication. WebView2 is built into Windows 11.
2. Make sure your iPhone is paired with the target Apple Watch. WatchBridge supports only one paired Watch at a time; if more than one is paired, the preparation step stops instead of guessing.
3. Download `watchbridge-windows.zip` from [WatchBridge Releases](https://github.com/AdminZachary/iloader-for-windows/releases/latest), extract it, and run `WatchBridge.exe`. The executable is unsigned, so Windows SmartScreen may warn on first launch.
4. Download the IPA from [Releases](https://github.com/pookjw/HermesEnabler/releases). Use the original IPA that contains both the iPhone host and the `Watch/*.app`; Watch-only packages are not supported.
5. Connect the paired iPhone over USB and select it in WatchBridge.
6. Pair the Watch and confirm the trust prompt on the Watch. Request the **Developer Mode** switch, then on the Watch open **Settings → Privacy & Security → Developer Mode**, turn it on, restart, and confirm. Return to WatchBridge and click **Check again**. WatchBridge does not enable Developer Mode or restart the Watch for you.
7. Sign in with your Apple ID, select the HermesEnabler2 IPA, and start signing and installation. WatchBridge installs the iPhone host app first, then the Watch app.
8. Open **HermesEnabler2** on your Apple Watch and follow the steps in the app.

> Developer-mode preparation requires a USB connection. After pairing over USB once, installs and renewals can use Wi-Fi.

### Linux

WatchBridge supports Linux on x86_64 starting with [v0.1.3](https://github.com/AdminZachary/WatchBridge/releases/tag/v0.1.3).

1. Download the `.deb` for Debian/Ubuntu or the `.rpm` for Fedora. In the download directory, run the command for your distribution (Debian/Ubuntu first, Fedora second).

   ```bash
   sudo apt install usbmuxd ./WatchBridge_0.1.3_amd64.deb
   ```
   ```bash
   sudo dnf install usbmuxd ./WatchBridge-0.1.3-1.x86_64.rpm
   ```

2. Connect the iPhone already paired with the target Apple Watch over USB, then launch WatchBridge (`watchbridge`) and select the iPhone. Make sure `usbmuxd` is running if the phone is not detected.
3. Follow the prompts in WatchBridge to prepare Developer Mode. Enable it on the watch, restart the watch, and confirm.
4. Download the original IPA from [HermesEnabler Releases](https://github.com/pookjw/HermesEnabler/releases) with both the iPhone app and the embedded Watch app. Sign in with your Apple ID in WatchBridge, select the IPA, and install it. Open **HermesEnabler2** on the watch.

## Cautions

- watchOS 26 is not supported.
- In Sideloadly, disable **Use automatic bundle ID** and use a fixed Bundle Identifier. Keep the same Bundle Identifier and Apple ID for every update so the app can retain its existing data and backup.
- If the iPhone app installs but the Watch app does not appear, check the Sideloadly log for `Watch apps will be stripped from the IPA`. This means the embedded Watch app was removed; installing the iPhone app alone will not install it. Use Xcode to install the Watch app.
- Before deleting the app, always restore your MobileGestalt backup through the HermesEnabler2 app.

## Agent skills marketplace

This repository ships an agent-agnostic skills marketplace for HermesEnabler (build, sign/install, troubleshoot, contribute). Point a compatible coding agent at [`.agents/plugins/marketplace.json`](.agents/plugins/marketplace.json) and enable the `hermes-enabler` plugin. Claude Code and Codex can consume the same plugin via their optional manifests under `plugins/hermes-enabler/`; there is no MCP server.

## Credits

This project incorporates code from [Gester](https://github.com/sasobhabha/Gester).

Use at your own risk.
