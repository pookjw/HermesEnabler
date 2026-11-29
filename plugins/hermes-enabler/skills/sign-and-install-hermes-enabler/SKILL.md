---
name: sign-and-install-hermes-enabler
description: "Sign and install HermesEnabler 2 on a paired iPhone and Apple Watch using Sideloadly (macOS), WatchBridge (Windows), or Xcode, including Developer Mode setup."
---

# Sign and install HermesEnabler

Use this skill for installing a Release IPA or a locally built IPA onto a paired iPhone + Apple Watch. Prerequisites: iPhone paired with the target Watch; Watch on a supported watchOS version (see root README).

## macOS — Sideloadly (prebuilt or local IPA)

1. Get an IPA from [Releases](https://github.com/pookjw/HermesEnabler/releases) or build one with `scripts/create_ipa.sh` then sign it.
2. Install [Sideloadly](https://sideloadly.io), connect the iPhone by cable, select the device.
3. Drag the IPA into Sideloadly, enter the Apple ID.
4. Turn **off** **Use automatic bundle ID**. Set a **fixed** Bundle Identifier and keep the same Bundle Identifier + Apple ID for every update (preserves data/backup).
5. Start signing/install.
6. On iPhone: **Settings → General → VPN & Device Management** — trust the developer certificate.
7. On iPhone: **Settings → Privacy & Security → Developer Mode** — enable, restart, confirm.
8. On iPhone **Watch** app: **My Watch → Apps** — install **HermesEnabler2** on the Watch.
9. On Watch: **Settings → Privacy & Security → Developer Mode** — enable, restart, confirm. If missing, install the Watch app first, then check again.
10. Open **HermesEnabler2** on the Watch and follow the in-app steps.

## macOS — Xcode (direct)

Prefer Xcode when Sideloadly strips Watch apps:

1. Open `HermesEnabler2.xcodeproj`.
2. Select the Apple Watch as run destination → **Run**.
3. Open the app on the Watch.

## Windows — WatchBridge

[WatchBridge](https://github.com/AdminZachary/iloader-for-windows) is a community tool (not affiliated with Apple or this project). It prepares Developer Mode and installs an IPA that contains both the iPhone host and Watch app.

1. Install Apple Mobile Device Service via [iTunes](https://www.apple.com/itunes/) or the Microsoft Store **Apple Devices** app. WebView2 is built into Windows 11.
2. Ensure only one Watch is paired to the iPhone (WatchBridge stops if more than one is paired).
3. Download `watchbridge-windows.zip` from [WatchBridge Releases](https://github.com/AdminZachary/iloader-for-windows/releases/latest), extract, run `WatchBridge.exe` (unsigned; SmartScreen may warn).
4. Download the HermesEnabler IPA that contains both the iPhone host and `Watch/*.app`. Watch-only packages are not supported.
5. Connect the paired iPhone over USB; select it in WatchBridge.
6. Pair the Watch and confirm trust. Request Developer Mode, then on the Watch enable **Settings → Privacy & Security → Developer Mode**, restart, confirm. Return to WatchBridge → **Check again**. WatchBridge does not enable Developer Mode or restart for you.
7. Sign in with Apple ID, select the IPA, install (iPhone host first, then Watch app).
8. Open **HermesEnabler2** on the Watch.

Developer-mode preparation needs USB once; later installs/renewals can use Wi-Fi after that pairing.

## Agent checklist

- Always insist on a fixed Bundle Identifier with Sideloadly.
- Reject Watch-only IPAs for WatchBridge.
- After install failures, switch to the troubleshoot skill (stripped Watch apps, Developer Mode, backup restore).
