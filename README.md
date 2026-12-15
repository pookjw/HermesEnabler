# HermesEnabler 2 (Standalone watchOS + macOS Companion)

[English](README.md) · [Tiếng Việt](README.vi.md) · [한국어](README.ko.md) · [简体中文](README.zh-CN.md) · [繁體中文](README.zh-TW.md) · [日本語](README.ja.md) · [Español](README.es.md) · [Français](README.fr.md) · [Deutsch](README.de.md) · [Português](README.pt.md)

![](image.png)

> Supported on watchOS 27.0 through 27.3 beta 1.
> If you’re using an unsupported watchOS version, use [Clocky](https://github.com/pookjw/Clocky).

## Architecture

HermesEnabler 2 runs as a **standalone watch-only app** (`HermesEnabler2`, no iPhone companion required) paired with a native **macOS companion app** (`HermesMac`):

- **Watch app (`HermesEnabler2`)**: Runs independently on Apple Watch (`WKApplication = YES`, `WKRunsIndependentlyOfCompanionApp = YES`) and hosts an embedded HTTP/webhook server advertised over the local network via **Bonjour (`_hermesenabler._tcp`)** with a 6-digit Pairing PIN.
- **Mac app (`HermesMac`)**: Automatically discovers one or more Apple Watches via Bonjour (or manual IP/port), manages multiple watches with per-watch local backup archives, provides one-click tweak presets and all individual capability switches, and includes an accessible filesystem browser and live plist/text/hex editor.

## Installation & Usage

### 1. Build and install the Watch app (`HermesEnabler2`)

1. Open [HermesEnabler2.xcodeproj](HermesEnabler2.xcodeproj) in Xcode.
2. Select the **HermesEnabler2** scheme and configure your Signing Team, a fixed `WATCH_BUNDLE_IDENTIFIER`, and matching App Group (`group.$(WATCH_BUNDLE_IDENTIFIER)`).
3. Select your Apple Watch as the run destination and click **Run**.
4. Open **HermesEnabler2** on your Apple Watch. The local HTTP/Bonjour server starts automatically; open **Mac Remote** to view the 6-digit Pairing PIN.

### 2. Run the macOS app (`HermesMac`)

1. Select the **HermesMac** scheme in Xcode and click **Run** (macOS 14.0+).
2. Make sure your Mac and Apple Watch are on the same Wi-Fi network. Your watch(es) appear automatically in the sidebar via Bonjour (`_hermesenabler._tcp`), or click **+** to connect by IP and port.
3. Enter the 6-digit Pairing PIN shown on the Watch.
4. From the Mac app you can:
   - **Overview**: Inspect Watch build/hardware/App Group info, set custom nicknames for multiple watches, view `bqtool.log`, and respring Carousel.
   - **Tweaks & Presets**: Apply one-click presets (*Hermès Edition*, *Ultra Experience*, *Full Always-On Display*, *Smart Controls & Voice*, *Siri & Intelligence*) or toggle individual watchOS capabilities, screen resolution, and region fields.
   - **Accessible Files**: Browse all accessible system and sandbox roots (MobileGestalt Caches, SystemGroups, App Documents, MGBackups, App Group, or any custom path reachable via `BQEscape`), edit binary/XML `.plist` files with a structured key-value editor (annotated with MobileGestalt key names) or XML source editor, edit logs/JSON/text, and export/replace raw files.
   - **Backups**: Create initial/manual backups, sync all watch backups into a per-watch local Mac archive (accessible even when the Watch is offline), export/import `.plist` files via Finder, diff any backup against the live `com.apple.MobileGestalt.plist`, and restore backups safely.

### 3. Direct Webhook / REST API

You can also automate tweaks or resprings via `curl` or Shortcuts against `http://<watch-ip>:<port>`:

- `GET /` — Status page
- `GET /api/ping` — Identity & health check (unauthenticated)
- `GET /api/info` — Watch details & MobileGestalt status
- `GET /api/tweaks` — Read all tweak states
- `POST /api/tweaks` or `POST /api/webhook` — Apply a tweak (`{"key":"hermes","value":true}`), batch (`{"changes":{...}}`), preset (`{"preset":"hermes_edition"}`), or action (`{"action":"respring"}`)
- `POST /api/respring` — Restart Carousel
- `GET/POST /api/backups`, `GET/DELETE /api/backups/:id`, `POST /api/backups/:id/restore`, `POST /api/backups/import`
- `GET /api/fs/roots`, `GET /api/fs/list?path=...`, `GET/PUT/DELETE /api/fs/file?path=...`, `POST /api/fs/mkdir?path=...`
- `GET /api/logs` — Fetch `Documents/bqtool.log`

Pass `Authorization: Bearer <PIN>` (or `X-Hermes-Token: <PIN>`) when Pairing PIN protection is enabled.

## Cautions

- watchOS 26 is not supported.
- Keep the same Watch Bundle Identifier and Apple ID for updates so the app retains its existing data and initial backup.
- Before deleting the Watch app, sync your backups to `HermesMac` and restore your original MobileGestalt backup.

## Credits

This project incorporates code from [Gester](https://github.com/sasobhabha/Gester).

Use at your own risk.
