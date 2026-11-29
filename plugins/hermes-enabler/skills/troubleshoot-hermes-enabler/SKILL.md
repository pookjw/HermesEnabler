---
name: troubleshoot-hermes-enabler
description: "Diagnose HermesEnabler 2 install and runtime failures: unsupported watchOS, Sideloadly Watch-app stripping, Developer Mode, backups, and missing Watch app."
---

# Troubleshoot HermesEnabler

Use this skill when install fails, the Watch app is missing, or the user is about to delete the app. Ground answers in the root README **Cautions** and install sections — do not invent unrelated fixes.

## Unsupported watchOS

- **watchOS 26 is not supported.**
- Supported range is stated in the root README banner (e.g. watchOS 27.x betas as documented there).
- For unsupported versions, point to [Clocky](https://github.com/pookjw/Clocky).

## Sideloadly stripped the Watch app

Symptom: iPhone app installs; Watch app never appears.

1. Check the Sideloadly log for: `Watch apps will be stripped from the IPA`.
2. That means the embedded Watch app was removed; installing the iPhone app alone will not install the Watch app.
3. Fix: install the Watch app with **Xcode** (`HermesEnabler2.xcodeproj`, Watch as destination, Run).

## Bundle ID / data loss on update

- Sideloadly: disable **Use automatic bundle ID**; use a fixed Bundle Identifier.
- Keep the **same** Bundle Identifier and Apple ID on every update so existing data and MobileGestalt backup are retained.

## Developer Mode missing or install blocked

- Enable Developer Mode on **both** iPhone and Watch under **Settings → Privacy & Security → Developer Mode**, then restart and confirm.
- If the Watch option is missing, install the Watch app first (via Watch app on iPhone or Xcode), then check again.
- On Windows/WatchBridge: USB is required for Developer Mode preparation; WatchBridge does not toggle Developer Mode or reboot the Watch for the user.

## Multiple Watches (Windows)

WatchBridge supports only one paired Watch. If more than one is paired, preparation stops — unpair extras and retry.

## Before deleting the app

**Always restore the MobileGestalt backup** through the HermesEnabler2 app before deleting the app. Skipping restore risks leaving the device in a bad configuration relative to the backup the app manages.

## Research / deeper failures

For MobileGestalt layout, recovery candidates, and OTA research context, see [`Research/README.md`](../../../../Research/README.md) and its linked notes. Never publish a device's MobileGestalt backup, region, serial number, or other device-specific data.

## Agent checklist

- Prefer the smallest README-backed fix before suggesting rebuilds or third-party tools.
- Distinguish “stripped Watch app” (Xcode install) from “Developer Mode not enabled” (settings + restart).
- Remind users to restore backups before uninstall.
