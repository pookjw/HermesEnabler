---
name: build-hermes-enabler
description: "Build HermesEnabler 2 from source with Xcode, or produce an unsigned IPA that embeds the iPhone companion and Watch app via scripts/create_ipa.sh."
---

# Build HermesEnabler

Use this skill when the user needs a local build of HermesEnabler 2 (not a prebuilt Release IPA).

## Project layout

- Open [`HermesEnabler2.xcodeproj`](../../../../HermesEnabler2.xcodeproj) in Xcode.
- Watch app sources live under [`HermesEnabler2/`](../../../../HermesEnabler2/).
- iPhone companion (host) sources live under [`HermesCompanion/`](../../../../HermesCompanion/).
- The Xcode scheme used for unsigned IPA packaging is **HermesCompanion** (iPhone app with embedded Watch app).

Supported watchOS versions are documented in the root [`README.md`](../../../../README.md). Unsupported versions should use [Clocky](https://github.com/pookjw/Clocky) instead of this project.

## Build and run with Xcode (device)

1. Open `HermesEnabler2.xcodeproj` on macOS with Xcode installed.
2. Pair the iPhone with the target Apple Watch; select the Watch as the run destination.
3. Click **Run**.
4. On the Watch, open **HermesEnabler2** and follow the in-app steps.

This path signs with the developer's Xcode team/certificates. Prefer it when Sideloadly strips the Watch app from an IPA.

## Build an unsigned IPA (script)

[`scripts/create_ipa.sh`](../../../../scripts/create_ipa.sh) builds an **unsigned** iOS IPA containing the iPhone companion and its embedded Watch app. It requires **macOS**, **Xcode**, and `xcodebuild`. It does **not** need a signing certificate, provisioning profile, or Apple account.

```sh
./scripts/create_ipa.sh
# optional:
./scripts/create_ipa.sh --bundle-id com.example.HermesEnabler --output build/ipa/HermesEnabler.ipa
```

Defaults:

- Bundle ID: `com.example.HermesEnabler` (Watch ID becomes `IDENTIFIER.watchkitapp`)
- Output: `build/ipa/HermesEnabler.ipa` (under `/build/`, which is gitignored)

The script:

1. Runs `xcodebuild` for scheme `HermesCompanion`, configuration `Release`, destination `generic/platform=iOS`, with code signing disabled.
2. Verifies `HermesCompanion.app` exists and contains `Watch/*.app`.
3. Refuses to continue if an `embedded.mobileprovision` is present.
4. Packages `Payload/HermesCompanion.app` into the IPA.

Sign the iPhone app and embedded Watch app yourself before installing (see the sign-and-install skill).

## Agent checklist

- Confirm the machine is Darwin with Xcode before recommending `create_ipa.sh`.
- Point users at Releases only when they want a prebuilt IPA, not a from-source build.
- Do not invent alternate schemes or bundle IDs beyond what the script and README document.
