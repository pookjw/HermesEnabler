# watchOS 27.3 (24S310): Enabling the Hermès faces via the face-sync path

This document describes the watchOS 27.3 support added to HermesCompanion
(`HermesFaceSync.m`, the "Enable All Hermès Faces" button and
`scripts/reload_nanotimekitcompaniond.sh`). It explains what changed from the
original MobileGestalt-cache approach, why it is needed on watchOS 27.3, and
the reverse-engineering findings behind it.

## Current companion/watch integration

- The watch app checks the watchOS build version and opens the original
  MobileGestalt flow only for watchOS 27.0 through 27.3 beta 1 builds. On other
  builds it directs the user to HermesEnabler on the paired iPhone.
- HermesCompanion hides the face-sync buttons on supported MG builds. When the
  paired watch build is outside the supported list, it runs a runtime hotd0g
  vulnerability probe (it does not decide from the iOS version) and, if the
  probe succeeds, shows a dedicated face-sync view with **Enable All Hermès
  Faces** and **Disable Hermès Faces** and no MG backup UI.
- **Disable Hermès Faces** removes the two managed face entries from the phone
  face store, drops their pending sync messages, and queues selection of the
  previous non-Hermès face (or a fallback face). See
  [`Research/FaceSync/README.md`](../Research/FaceSync/README.md) for the
  runtime probe, build gate, observed crashes, and release limitations.

## Screenshots

The Hermès watch face active on the Apple Watch Ultra 3:

![Hermès face active on Apple Watch](screenshots/incoming-E28B8D8E-0D22-4AEA-9F06-65536590421B.PNG)

## Why the original approach stopped working on 24S310

On watchOS 27.0 through 27.3 beta 1, HermesEnabler overwrites the `DeviceBrand`
slot in the MobileGestalt cache, making the watch report a Hermès watch
(`DeviceBrand = 1`). On watchOS 27.3 release (24S310) `MobileContainerManager`
refuses the sandbox-extension token for the
`systemgroup.com.apple.mobilegestaltcache` container that the write depends on,
so `DeviceBrand` stays `0`.

`DeviceBrand` is still the source of truth for the normal paths:

- `-[CLKDevice _loadDeviceInfo]` in `ClockKit` maps `MGCopyAnswer("DeviceBrand")`
  (1 -> 5, 2 -> 6) to `collectionType`; otherwise it falls back to a
  `DeviceHousingColor` table (`DeviceHousingColor = 14` -> `materialType = 13` ->
  `collectionType = 10` on the Ultra 3).
- The normal add-face validation (`NTKCanAddWatchFace` ->
  `+[NTKFace isRestrictedForDevice:]`) rejects Hermès face classes.

## The route that works on 24S310

The watch's incoming sync decoder is a separate path from the normal
add-face/library path:

`nanotimekitcompaniond` (iPhone) -> `NTKDCompanionSyncWrapper` ->
`NTKDSyncController -_queue_applyIncomingMessageLists:` ->
`_NTKDCreateFaceFromZipFile` -> `_NTKDFaceFromPayloadPath`

and it never calls `NTKCanAddWatchFace`.

Two more behaviours make the faces usable:

1. **JSON `forMigration` key.** In
   `+[NTKFace faceWithJSONObjectRepresentation:forDevice:forMigration:allowFallbackFromInvalidFaceStyle:]`
   the style-44 ("bundle") branch passes the JSON `"forMigration"` value to
   `NTKFaceBundleManager faceBundleForBundleIdentifier:onDevice:forMigration:`.
   With `"forMigration": true` the bundle lookup skips
   `isRestrictedForDevice:` and instantiates the real face class
   (`NTKHermes2025FaceBundle.Hermes2025Face` /
   `NTKHermes2026FaceBundle.Hermes2026Face`).
2. **`-faceViewClass` override.** Both the 2025 and 2026 face classes override
   `-[NTKFace(ViewSupport) faceViewClass]` and return their view class directly
   (via Swift class metadata), instead of relying on the bundle lookup that
   happens at render time.

The phone app therefore does not try to change `DeviceBrand`. It writes the
watch's face store on the iPhone and queues `AddFace` (message type 0) and
`SelectFace` (message type 4) sync messages. Restarting
`nanotimekitcompaniond` makes it pick up the queue and push the messages to the
watch; the watch's `nanotimekitd` applies them and switches to the face.

### Phone-side file layout

Under `/private/var/mobile/Library/NanoTimeKit/` (owned by `mobile`):

- `CollectionStores/PerDeviceStores/<watchUUID>/LibraryFaces/`
  - `manifest.plist` – array of `{ style, uuid }` dictionaries
  - `sequence-id.string` – store sequence id
  - `selected-uuid.string`, `selected-uuid-sequence-id.string`
  - `Faces/<uuid>/face.json` – face JSON
  - `Faces/<uuid>/added-sequence-id.string`,
    `configuration-sequence-id.string`
- `Sync/<watchUUID>/`
  - `outgoing-messages.plist` – array of sync message dictionaries
  - `store-status.plist` – last synced `sequence-id`
- `Sync/MessagePayloads/<payload-id>.data` – payload blobs referenced by
  `payload-id` in `outgoing-messages.plist`

The queued messages are:

```xml
<dict>
  <key>message-type</key><integer>0</integer>       <!-- AddFace -->
  <key>face-uuid</key><string>F2F3F4F5-...</string>
  <key>payload-id</key><string>...</string>
</dict>
<dict>
  <key>message-type</key><integer>4</integer>       <!-- SelectFace -->
  <key>payload-id</key><string>...</string>
</dict>
```

- `AddFace` payload is a ZIP containing `face.json`:
  ```json
  {"bundle id":"com.apple.NTKHermes2025FaceBundle","analytics id":"hermes2025","face type":"bundle","forMigration":true,"version":4}
  ```
  (the 2026 entry uses `com.apple.NTKHermes2026FaceBundle` / `hermes2026`).
- `SelectFace` payload is the UTF-8 bytes of the selected UUID string (what
  `NTKDPayloadDataFromSelectedUUID` returns on watchOS/iOS NanoTimeKit).

Two face UUIDs are used by HermesCompanion:

| Face | UUID |
| --- | --- |
| Hermès – Faubourg Party (2025) | `F2F3F4F5-2222-4333-8444-555555555555` |
| Hermès – Fathom and Wonder (2026) | `F1F2F3F4-1111-4222-8333-444444444444` |

### Reaching the phone-side store: hotd0g

The iPhone app is sandboxed away from `/private/var/mobile/Library/NanoTimeKit`.
`HermesFaceSync.m` uses the same "hotd0g" bookmark primitive that lets an app
obtain sandbox extensions for mobile-owned files:

1. Connect to `com.apple.siri.VoiceShortcuts.xpc` (served by `siriactionsd`)
   with `VCVoiceShortcutManagerXPCInterface` and call
   `resolveBookmarkData:completion:`. The service resolves forged bookmarks
   without checking the caller.
2. Create a carrier bookmark for an iCloud Drive path in
   `/private/var/mobile/Library/Mobile Documents` and extract its FileProvider
   identifier (`fp:/<blob>/...`) from bookmark record `0x2070`.
3. Rebuild that bookmark with
   `fp:/<blob>/com.apple.FileProvider.LocalStorage//fid=<inode>` and resolve it.
   The returned scope grants access to that inode's path after
   `sandbox_extension_consume`.

`HermesFaceSync.m` stats the known directories to obtain their inodes,
discovers the paired watch UUID under `CollectionStores/PerDeviceStores`
(newest `LibraryFaces/manifest.plist` when several are present), and grants
access to `LibraryFaces`, `Sync/<watchUUID>` and `Sync/MessagePayloads`.

Requirement: iCloud Drive / "Mobile Documents" must exist on the iPhone
(the carrier bookmark comes from `com~apple~CloudDocs` or the first entry in
`Mobile Documents`).

## Why only 2025 and 2026 render

At render time `_ViewClassForFace` (`NanoTimeKit 0x1c4167934`, called from
`+[NTKFaceView newFaceViewForFace:]`) calls `[face faceViewClass]`. The base
`-[NTKFace(ViewSupport) faceViewClass]` (`0x1c413d2b0`) returns 0; only the
Hermès 2025/2026 face classes override it. For the other five Hermès bundle
faces the renderer falls back to the bundle lookup:

`faceBundleForBundleIdentifier:onDevice:` (`0x1c417746c`, `forMigration = 0`)
-> `[[bundle faceClass] isRestrictedForDevice:device]` (`0x1c4177600`)
-> only the face snapshot service process (`NTKFaceSnapshotService` /
`NTKComplicationSnapshotService`, checked by `_CLKIsFaceSnapshotService`)
is allowed to render restricted face classes.

`ClockFace` is not a snapshot service, so `_ViewClassForFace` returns nil and
those five faces render black. The five older Hermès bundle faces are:

| Face | Bundle | Why it stays blocked on an Ultra 3 |
| --- | --- | --- |
| Hades | `com.apple.NTKHadesFaceBundle` | requires `collectionType == 5`; additionally rejects `[device isUltra]` |
| Poodle | `com.apple.NTKPoodleFaceBundle` | requires `collectionType == 5` |
| Bellona | `com.apple.NTKBellonaFaceBundle` | requires `collectionType == 5` and feature flag `NanoTimeKit/bellona` |
| Secretariat | `com.apple.NTKSecretariatFaceBundle` | requires `collectionType == 5`; rejects device categories 1, 4, and 6 (Ultra 3 is 6) |
| Squall | `com.apple.NTKSquallFaceBundle` | requires `collectionType == 5` and feature flag `NanoTimeKit/squall` |

On the Ultra 3 (`deviceCategory = 6`, `isUltra = 1`, `collectionType = 10`),
Hades and Secretariat are blocked even with a real set `collectionType = 5`, and
the others need `collectionType == 5` which is tied to the protected
`DeviceBrand`. HermesCompanion therefore installs only the 2025 and 2026 faces.

## Known issue: selected Hermès faces crash ClockFace

Selecting either injected Hermès face (2025 or 2026) as the active face on a
non-Hermès watch crashes `ClockFace.app` repeatedly (roughly every 1–10
minutes):

```
-[CLKUIAnalogTimeViewConfiguration activeTickColor]: unrecognized selector
SmartStackUI -> ClockKitUI -[CLKUIDigitalClockView setConfiguration:] ->
SIGABRT
```

Root cause: `-[NTKFaceViewController _homeScreenClockViewClass]`
(`NanoTimeKit 0x1c428dd64`) resolves the Smart Stack clock view class with
`faceBundleForBundleIdentifier:onDevice:` (`0x1c417746c`, `forMigration = 0`),
which returns `nil` for restricted Hermès face classes on a device whose
`collectionType` is not `5`. `NSStringFromClass(nil)` is `nil`, so
`SSUISClockAppearance` has no view class string while the Hermès face view still
supplies a `CLKUIAnalogTimeViewConfiguration`. SmartStackUI keeps its default
`CLKUIDigitalClockView` and passes the analog configuration to
`-setConfiguration:` (`0x23f5c9f94`), which raises the unrecognized-selector
exception. The `"forMigration": true` JSON flag only affects face decoding and
does not reach this lookup.

The **Add Hermès Faces** action therefore installs both faces into the face
library but keeps the current non-Hermès face selected. Selecting a Hermès
face is opt-in: set the string default `HFSSelectUUID` to
`F2F3F4F5-2222-4333-8444-555555555555` (2025) or
`F1F2F3F4-1111-4222-8333-444444444444` (2026) before tapping the button, or
pick it in the Watch app. On a non-Hermès watch the crash loop only stops if
the Smart Stack clock is switched to its digital style first, for as long as
ClockFace keeps running (see the `PreferDigitalClock` workaround below).

### Workaround: `PreferDigitalClock`

The crash happens only when Smart StackUI keeps its default
`CLKUIDigitalClockView` and feeds the Hermès analog configuration to it. If the
`PreferDigitalClock` user default is true in the watch's `com.apple.NanoHomeScreen`
preferences (the suite read by the ClockFace process), the appearance builder
(`SmartStackUI 0x23f5c596c`) rewrites the clock appearance to a digital one
with `clockViewClassString = "CLKUIDigitalClockView"` and
`clockViewConfiguration = nil`. `-setConfiguration:` then receives `nil`, so the
unrecognized-selector exception never fires and an injected Hermès 2025/2026
face can stay active without killing ClockFace.

Enable it on the watch by **long-pressing the clock in the Smart Stack header**
(swipe up from the watch face) until the small status clock switches to the
large digital clock; the gesture is handled by
`-[StackCollectionViewHeaderView clockButtonLongPressed:]` (`0x23f5cbf4c`),
which toggles `PreferDigitalClock` in `com.apple.NanoHomeScreen`. The value is
only held by the running ClockFace process: ClockFace cannot persist the suite
write (no `/var/mobile/Library/Preferences/com.apple.NanoHomeScreen.plist` is
created), so the workaround is lost when ClockFace relaunches or the watch
reboots. If a Hermès face is the active face at boot, the crash loop comes
back; select a non-Hermès face (on the watch or in the Watch app) or redo the
long-press to stop it. Long-pressing again switches the header back to the
analog style and re-enables the crash loop while a Hermès face is the active
face.

## Installation and usage

### Requirements

- Apple Watch paired with the iPhone and running **watchOS 27.3 (24S310)**.
  On watchOS 27.0 through 27.3 beta 1 continue using the original
  MobileGestalt flow instead.
- iPhone with **iCloud Drive** enabled (the installer needs a bookmark carrier
  from `/private/var/mobile/Library/Mobile Documents`).
- Both **HermesCompanion** (iPhone) and its embedded **HermesEnabler2** watch app
  installed. Follow the main [README](../README.md) for Developer Mode, trust
  settings, and signing. Building/installing the watch app requires a paid
  Apple Developer team because of its App Group entitlement, and a fixed
  Bundle Identifier must be kept across updates.
- For the daemon-reload step: a Mac with Xcode (`xcrun devicectl`) connected to
  the iPhone by cable or Wi-Fi. Without a Mac, rebooting the iPhone also
  restarts the companion daemon (see step 4).

### Step 1 — Build and install

1. Get this repository (this branch) and open `HermesEnabler2.xcodeproj` in
   Xcode.
2. Set `DEVELOPMENT_TEAM` to your paid team and `COMPANION_BUNDLE_IDENTIFIER`
   to a fixed, unique bundle identifier (e.g. `com.yourname.HermesEnabler`).
3. Select your paired Apple Watch as the run destination and click **Run**.
   Xcode installs the iPhone app and the embedded watch app. (Sideloadly/IPA
   installation is also possible; see the main README, and make sure the watch
   app is actually installed — Sideloadly can strip it.)
4. On the iPhone, confirm the **Apple Watch** card in HermesCompanion shows
   watchOS 27.3 / 24S310. If the watch was just paired, open the Apple Watch app
   once and let it sync so the face library exists on the iPhone.

### Step 2 — Tap "Add Hermès Faces"

1. Open **HermesEnabler** on the iPhone (unlock the phone, keep it near the
   watch).
2. Tap the orange **Add Hermès Faces** button.
3. Wait for the alert. On success it reads:

   ```
   Your Hermès faces are ready to sync. Restart your iPhone, then open the Watch app with your Apple Watch nearby and unlocked.
   ```

   The button writes the two face entries into the phone's watch-face store and
   queues `AddFace` sync messages. It keeps the current non-Hermès face selected
   (and if a Hermès face is currently selected, it queues a `SelectFace` message
   for the saved previous non-Hermès face). It does not restart the system
   daemon itself; that is step 3.

   If it says the faces are **already in your collection**, nothing needs to be
   queued — continue to step 4 only if the watch has not synced yet.

### Step 3 — Restart `nanotimekitcompaniond`

The queued messages are only sent after the iPhone's companion daemon
restarts. With the iPhone connected to a Mac (cable or paired Wi-Fi):

1. Find the iPhone UDID:

   ```sh
   xcrun devicectl list devices
   ```

   Use the identifier shown in parentheses next to your iPhone, e.g.
   `00008150-0004490C3652401C`.
2. From the repository root, run:

   ```sh
   ./scripts/reload_nanotimekitcompaniond.sh <iPhone-UDID>
   ```

   The script kills `nanotimekitcompaniond`, launches the Watch app
   (`com.apple.Bridge`) to start it again, and waits 16 seconds. Keep the
   iPhone unlocked while it runs. (If the UDID is omitted and only one physical
   iPhone is connected, the script finds it automatically.)

**No Mac?** Restart the iPhone instead, unlock it, and open the Apple Watch
app once. That restarts `nanotimekitcompaniond`, which then pushes the queued
messages on the next watch connection.

### Step 4 — Apply on the watch

1. Keep the watch near the iPhone and wake/unlock it. If the sync does not
   start, open the Watch app on the iPhone for a few seconds.
2. The faces appear in **My Faces** in the Watch app on the iPhone and in the
   watch face gallery. Your current face stays selected. Selecting an added
   Hermès face on a non-Hermès watch will make `ClockFace` restart repeatedly
   (see "Known issue" above), so keep a non-Hermès face active.

### Troubleshooting

| Symptom | What to do |
| --- | --- |
| Alert: "Could not connect to the VoiceShortcuts bookmark service." | Reboot the iPhone and try again; make sure iCloud Drive is enabled. |
| Alert: "Could not create a bookmark carrier in Mobile Documents. iCloud Drive must be enabled on the iPhone." | Enable iCloud Drive in Settings (Files), open the Files app once, then retry. |
| Alert: "No paired Apple Watch face store was found." | Open the Apple Watch app on the iPhone, let it connect to the watch, then tap the button again. |
| Alert: "Could not read the watch face library manifest." | Open the Apple Watch app once so the face library is initialized, keep the watch near and unlocked, then retry. |
| Alert says "Both Hermès faces are already installed and active" but the watch does not show the face | Restart `nanotimekitcompaniond` (step 3) and wake the watch. Check `Documents/hermes_face_sync.log` in HermesCompanion. |
| Alert says "installed and waiting for the watch to sync" | Run the daemon restart script again and keep the watch near/unlocked. |
| Watch shows a black face / crash-loop after selecting Fathom and Wonder (2026) | Choose another face in the watch face gallery; 2026 crashes `ClockFace` on 27.3. The installer defaults to 2025. |
| Button shows "intended for watchOS 27.3" | The paired watch is not on 27.3; use the original MobileGestalt flow for supported older versions. |

Optional failure logs live in the iPhone app's `Documents/hermes_face_sync.log`
(retrieve with Xcode's Devices window or
`xcrun devicectl device copy from --device <iPhone-UDID> --domain-type appDataContainer --domain-identifier <bundle-id> --source Documents/hermes_face_sync.log --destination ./hermes_face_sync.log`).

### Optional settings

All optional, set through `NSUserDefaults` or launch arguments:

- `HFSSelectUUID` — optional UUID of a face to select explicitly. Unset by
  default (no selection change). Setting it to a Hermès UUID
  (`F2F3F4F5-2222-4333-8444-555555555555` for 2025 or
  `F1F2F3F4-1111-4222-8333-444444444444` for 2026) selects that face, which
  crashes `ClockFace` on non-Hermès watches.
- `HFSWatchUUID` — choose a specific per-device store when more than one Apple
  Watch is paired.

### Removing the faces

The two faces are regular entries in the watch face library. Remove them from
the watch face gallery (press and hold a face → Edit/Delete) or from the Watch
app's face gallery; they are not tied to the HermesCompanion app.

## Limitations

- The 5 older Hermès bundle faces cannot render on an Ultra 3 (see above).
- Both Hermès 2025 and 2026 crash `ClockFace` when selected as the active face
  on a non-Hermès watch; the installer now keeps the current non-Hermès face
  selected.
- The hotd0g file-access primitive is an iPhone-side sandbox escape and may
  stop working on future iOS versions. It is used only from the phone app writable
  mobile-owned NanoTimeKit paths; no system files are modified.
- HermesEnabler's original MobileGestalt backup/restore UI is left intact and
  unchanged; on watchOS 27.3 it still reports that MobileGestalt access failed.

## Reverse-engineering reference (watchOS 27.3 / 24S310)

| Item | Location |
| --- | --- |
| Render view class selection | `NanoTimeKit -[NTKFaceView newFaceViewForFace:]` `0x1c4215168` -> `_ViewClassForFace` `0x1c4167934` |
| Base `faceViewClass` | `NanoTimeKit -[NTKFace(ViewSupport) faceViewClass]` `0x1c413d2b0` |
| Bundle lookup (render) | `NanoTimeKit -[NTKFaceBundleManager faceBundleForBundleIdentifier:onDevice:]` `0x1c417746c` (sets `forMigration=0`) |
| Bundle lookup (migration) | `NanoTimeKit -[NTKFaceBundleManager faceBundleForBundleIdentifier:onDevice:forMigration:]` `0x1c4177474` |
| Restriction check call | `isRestrictedForDevice:` at `0x1c4177600` |
| Snapshot service exception | `_CLKIsFaceSnapshotService` (`ClockKit` `0x1b7d57120`): process name equals `NTKFaceSnapshotService` or `NTKComplicationSnapshotService` |
| JSON decode | `NanoTimeKit +[NTKFace faceWithJSONObjectRepresentation:forDevice:forMigration:allowFallbackFromInvalidFaceStyle:]` `0x1c413b2b0`; JSON `"forMigration"` passed to bundle lookup at `0x1c413b664` |
| Device info / collection | `ClockKit -[CLKDevice _loadDeviceInfo]` `0x1b7d4cd00` (retail branch at `0x1b7d4d840`) |
| Internal build check | `ClockKit _CLKInternalBuild` block `0x1b7d75410` -> `MGGetBoolAnswer(@"apple-internal-install")` |
| Hardware-specific faces gate | `NanoTimeKit NTKShowHardwareSpecificFaces` `0x1c42dd554` |
| Poodle restriction | `NTKZeusFaceBundle` +0x1734 |
| Hades restriction | `NTKZeusFaceBundle` +0x1690 |
| Bellona restriction | `NTKZeusFaceBundle` +0x22188 |
| Secretariat restriction | `NTKSecretariatFaceBundle` +0x1830 |
| Squall restriction | `NTKSquallFaceBundle` +0xd6b0 |
| Face payload extractor | `NanoTimeKit _NTKDCreateFaceFromZipFile` `0x1c42b70a4` -> `_extract_zip` `0x1c437379c` (libarchive with `SECURE_NODOTDOT|SECURE_SYMLINKS`) |
| Face bundle directories | `NTKFaceBundleManager -_init` `0x1c4176854`: `FaceBundles`, `/AppleInternal/...`, Argon `FaceSupport/ExtractedBundles/<build>` |
