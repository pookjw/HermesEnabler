# watchOS build gating and hotd0g face-sync path

## Scope

As of **2026-12-19**, HermesEnabler splits its behavior into two paths:

1. **watchOS 27.0 through 27.3 beta 1**: the watch app checks the watchOS build version (`kern.osversion`) and opens the existing MobileGestalt (MG) flow only on the supported build list. HermesCompanion shows the legacy MG backup/install UI and hides the face-sync controls.
2. **Other watchOS builds where the MG cache write is blocked**: the watch app shows an unsupported-build message telling the user to check HermesEnabler on the paired iPhone. HermesCompanion runs a runtime hotd0g vulnerability test instead of guessing from the iOS build version. If the test succeeds, it shows a dedicated face-sync view with only **Enable All Hermès Faces** / **Disable Hermès Faces** and no MG backup UI.

The watchOS 26 `bad_query` attempt was removed from `BQCore.m`. watchOS 26 builds are outside the MobileGestalt-supported list, so the watch app shows the unsupported-build message; if the paired iPhone passes the runtime hotd0g probe, the companion routes watchOS 26 to the face-sync view, but this combination has not been verified.

## Supported watchOS build list

The gate compares `kern.osversion` on the watch (and the `build` field sent by the watch over WatchConnectivity on the iPhone) against the 27.0–27.3 beta 1 builds recorded in [`MGOffsets.plist`](../../HermesEnabler2/MGOffsets.plist):

- 27.0 beta/release/RC and 27.0.1: `24R5289n`, `24R5305g`, `24R5305k`, `24R5315i`, `24R5325h`, `24R5347a`, `24R5353a`, `24R5358a`, `24R5360a`, `24R359`, `24R363`, `24R364`, `24R365`
- 27.2 beta/RC/release and 27.2.1: `24S5086l`, `24S5091f`, `24S5101f`, `24S5112a`, `24S116`, `24S118`, `24S132`
- 27.3 beta 1: `24S5284h`

The list is intentionally duplicated in `HermesEnabler2/WatchBuildSupport.swift` and `HermesCompanion/WatchBuildSupport.swift`. A new revision build of a supported watchOS version will be treated as unsupported until both lists (and the corresponding MG layout entries) are reviewed together. A build outside this list is currently routed to the face-sync gate if the runtime hotd0g test succeeds; this includes watchOS 26.x and future untested builds.

## Runtime hotd0g probe

`HermesFaceSync.m` exports `HFSHotd0gProbe()` and `HFSHotd0gProbeReport()`. The probe does not inspect the iOS build version. It tests the actual primitive:

1. Connect to `com.apple.siri.VoiceShortcuts.xpc` using `VCVoiceShortcutManagerXPCInterface` and resolve a Mobile Documents bookmark.
2. Create a carrier bookmark under `/private/var/mobile/Library/Mobile Documents` (`com~apple~CloudDocs` or the first entry), read bookmark record `0x2070`, and extract the FileProvider blob.
3. Rebuild the bookmark with `fp:/<blob>/com.apple.FileProvider.LocalStorage//fid=<inode>` for `/private/var/mobile/Library`.
4. Resolve the forged bookmark through VoiceShortcuts, consume the returned sandbox scope, and verify that `/private/var/mobile/Library` can be opened.
5. Release the probe scope handle and report success/failure to the UI.

The test therefore confirms the live VoiceShortcuts behavior rather than relying on a version check. It requires iCloud Drive / `Mobile Documents` to be available for the carrier bookmark. The current implementation caches the XPC connection and proxy without an invalidation/reconnection path; a VoiceShortcuts service restart can make a retest fail until the app is relaunched. The Mobile Documents scopes consumed while preparing the carrier are retained for later enable/disable operations.

## iPhone-side face store operations

The face-sync implementation writes `/private/var/mobile/Library/NanoTimeKit/CollectionStores/PerDeviceStores/<watchUUID>/LibraryFaces/` and `/private/var/mobile/Library/NanoTimeKit/Sync/<watchUUID>/` using scopes obtained through the same hotd0g bookmark technique.

### Enable

- Adds fixed entries for Hermès Faubourg Party 2025 (`F2F3F4F5-2222-4333-8444-555555555555`) and Hermès Fathom and Wonder 2026 (`F1F2F3F4-1111-4222-8333-444444444444`).
- Writes `Faces/<uuid>/face.json` with `"forMigration": true` and updates `manifest.plist`, `sequence-id.string`, `selected-uuid.string`, and `selected-uuid-sequence-id.string`.
- Queues `AddFace` (message type 0) ZIP payloads and a `SelectFace` (message type 4) UUID payload in `outgoing-messages.plist` / `MessagePayloads/`.
- Leaves the current non-Hermès face selected by default. Selecting an injected Hermès face on a non-Hermès watch crashes ClockFace (see below), so selection is opt-in via `HFSSelectUUID` (set it to a Hermès UUID to select one anyway).
- Successful delivery requires restarting `nanotimekitcompaniond` (or rebooting the iPhone) and keeping the watch near and unlocked. The watch's incoming sync decoder (`NTKDCompanionSyncWrapper` -> `_NTKDFaceFromPayloadPath`) does not run `NTKCanAddWatchFace`, and `forMigration: true` skips `isRestrictedForDevice:` during bundle lookup. The exact reverse-engineering details are in [`docs/watchos-27.3.md`](../../docs/watchos-27.3.md).
- Records the previous non-Hermès selected UUID in `NSUserDefaults` key `HFSLastNonHermesUUID` before switching.

### Disable

- Removes any manifest entries with the two managed Hermès UUIDs and deletes their `Faces/<uuid>` directories from the iPhone face store.
- Discards queued `AddFace` messages with those face UUIDs and queued `SelectFace` payloads that target them.
- Selects a safe non-Hermès face: the saved `HFSLastNonHermesUUID` if present in the remaining manifest, otherwise the current non-Hermès selection if present, otherwise the first remaining non-Hermès manifest entry. The selection is written to `selected-uuid.string` and a new `SelectFace` message is queued.
- Does not have a dedicated watch-side "RemoveFace" message; the managed faces may remain in the watch face gallery and must be removed there if desired. The catalogue of sync message types observed in this investigation covers AddFace (0) and SelectFace (4).

## Observed face behavior and risks

- Both injected Hermès faces crash `ClockFace` when selected on a non-Hermès watch (`-[CLKUIAnalogTimeViewConfiguration activeTickColor]: unrecognized selector` in `ClockKitUI`). The 2025 face renders, but the crash repeats every few minutes (on the test Ultra 3: roughly every 1–10 minutes), so the earlier report that 2025 was stable only covered a short observation window.
- Root cause: `-[NTKFaceViewController _homeScreenClockViewClass]` (`NanoTimeKit 0x1c428dd64`) calls the restricted-aware `faceBundleForBundleIdentifier:onDevice:` (`0x1c417746c`, `forMigration = 0`) — not the migration-aware lookup used to decode the face. Both `Hermes2025Face` and `Hermes2026Face` override `+isRestrictedForDevice:` (`0x213dd76dc`, `0x213e1c52c`) and reject a device whose `collectionType` is not `5` (it is `10` on the Ultra 3 because `DeviceBrand` is `0`). On non-snapshot processes (`_CLKIsFaceSnapshotService` is false in ClockFace) the lookup returns `nil`, so `_homeScreenClockViewClass` returns `nil` and `NSStringFromClass(nil)` is `nil`. `SSUISClockAppearance` therefore carries no usable `clockViewClassString`, while the Hermès face view's `_homeScreenTimeViewConfiguration` still returns a `CLKUIAnalogTimeViewConfiguration`. SmartStackUI (`0x23f5c9c28`) cannot resolve a replacement view class, keeps its default `CLKUIDigitalClockView`, and calls `-[CLKUIDigitalClockView setConfiguration:]` with the analog configuration at `0x23f5c9f94`, which sends the missing `activeTickColor` selector.
- Because the failing lookup is hardcoded to `forMigration = 0`, the JSON `"forMigration": true` flag cannot reach it, and a face created from a style-44 "bundle" entry always stores a non-empty `bundleIdentifier`. There is no face-JSON workaround; the companion avoids the crash by not selecting the injected faces automatically.
- Workaround for manual selection: with `PreferDigitalClock` true in the watch's `com.apple.NanoHomeScreen` defaults (toggled by long-pressing the Smart Stack header clock), SmartStackUI (`0x23f5c596c`) forces a digital clock appearance with a nil configuration, so the analog configuration is not applied to `CLKUIDigitalClockView` and a selected Hermès 2025/2026 face no longer crashes ClockFace. The value lives only in the running ClockFace process: ClockFace's suite write is not persisted (no `com.apple.NanoHomeScreen.plist` is created), so the workaround is lost on ClockFace relaunch or watch reboot, and the crash loop returns if a Hermès face is active at boot. Long-pressing again restores the analog header and re-enables the crash.
- The five older Hermès bundle faces (Hades, Poodle, Bellona, Secretariat, Squall) render black on 27.3 release because they lack the `-faceViewClass` override and the render-time bundle lookup applies `isRestrictedForDevice:`; Hades and Secretariat also reject Ultra, and the others require `collectionType == 5` derived from `DeviceBrand`.
- During local testing on watchOS 27.3 beta 1 (`24S5284h`), selecting the 2025 face through the face-sync path also produced a `ClockFace` crash loop. That build is in the MG-supported list, so the new companion routes it to the MG UI; this observation reinforces that the face-sync path should be treated as experimental and should not be shown without a verified watchOS build/face matrix.
- The two managed UUIDs are fixed constants. On a genuine Hermès watch, **Disable Hermès Faces** would remove entries matching those UUIDs from the phone store; this path should not be used on such devices without additional ownership checks.

## Release limitations and open issues

- Face-sync writes the NanoTimeKit files with direct truncating writes and no full pre-change snapshot/rollback of the phone face store (only the previous selected UUID is saved). A power loss or app termination during a write could corrupt face-library state.
- The face-sync UI is currently shown for all builds outside the 27.0–27.3 beta 1 list when the hotd0g probe succeeds; watchOS 26.x, 27.4, and future revisions have not been validated. A face-sync-specific allowlist or explicit warning is advisable.
- The hotd0g test requires iCloud Drive; the VoiceShortcuts connection has no invalidation/reconnect handler; the probe consumes real sandbox scopes; and a future iOS update could patch the VoiceShortcuts behavior.
- `HermesFaceSync.m` contains GPL-3.0 hotd0g-derived bookmark code in an MIT-licensed repository. This license conflict must be resolved before public distribution.
- The path uses private APIs and services (`VoiceShortcuts` XPC, bookmark wrapper KVC, `sandbox_extension_consume`), so it is unsuitable for App Store distribution and is intended for sideload/self-signed development builds.
- New UI strings for the unsupported-build and face-sync views are not present in all `Localizable.xcstrings` translations, and the companion/watch supported-build lists are manually duplicated. Both targets should be updated together and the build lists reviewed when Apple ships new revision builds.

## References

- [docs/watchos-27.3.md](../../docs/watchos-27.3.md) — face-sync workflow, phone-side file layout, and reverse-engineering notes from the original contribution.
- [MobileGestalt cache layout and offsets](../MobileGestalt/README.md) — supported build families and cache layouts.
- [Physical OTA research and reproduction](../OTA/README.md) — build labels and analyzed assets.
- [Watch face availability research](../WatchFaces/README.md) — Hermès/Ultra face restrictions and unresolved questions.
