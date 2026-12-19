# HermesEnabler 2

[English](README.md) · [Tiếng Việt](README.vi.md) · [한국어](README.ko.md) · [简体中文](README.zh-CN.md) · [繁體中文](README.zh-TW.md) · [日本語](README.ja.md) · [Español](README.es.md) · [Français](README.fr.md) · [Deutsch](README.de.md) · [Português](README.pt.md)

![](image.png)

HermesEnabler supports only **watchOS 27.0–27.3 beta 1** on Apple Watch or **iOS 17.0–27.3 and iOS 27.4 beta 1** on iPhone. If neither device runs a supported version, try [Clocky](https://github.com/pookjw/Clocky).

## Guide ([hotd0g-capable](https://github.com/lostfnm/hotd0g) iOS devices) - Experimental

If your watch asks you to continue on your iPhone, follow this guide to sync Hermès faces. This feature is experimental.

**Supported iOS versions:** iOS 17.0–27.3 and iOS 27.4 beta 1

**Which faces work?** On watchOS 27.3 (24S310), only **Faubourg Party (2025)** has been reported to display correctly. The 2026 edition can crash the watch face, and five older faces show a black screen. The 2025 edition also crashed during testing on watchOS 27.3 beta 1. Use this feature only if you can recover your watch.

### 1. What you need

- A paired Apple Watch and iPhone.
- **iCloud Drive** enabled on the iPhone. Open **Settings → [your name] → iCloud → iCloud Drive** (or the Files app settings on newer iOS) and turn it on; open the **Files** app once.
- A Mac or Windows PC with internet access, a USB cable for the iPhone, and your Apple ID.

### 2. Install HermesEnabler on the iPhone and Watch

1. Download the IPA from [Releases](https://github.com/pookjw/HermesEnabler/releases).
2. Install it with Sideloadly on macOS or WatchBridge on Windows:
   - **macOS:** install [Sideloadly](https://sideloadly.io), connect the iPhone, drag in the IPA, enter your Apple ID, turn off **Use automatic bundle ID**, set a fixed Bundle Identifier, and sign.
   - **Windows:** install **Apple Mobile Device Service**, connect the paired iPhone, download and run [WatchBridge](https://github.com/AdminZachary/iloader-for-windows/releases/latest), pair the Watch, request **Developer Mode**, sign in with your Apple ID, select the IPA, and install.
3. On the iPhone, trust your developer certificate under **Settings → General → VPN & Device Management**, then turn on **Settings → Privacy & Security → Developer Mode** and restart the iPhone.
4. Open the **Watch** app on the iPhone, go to **My Watch → Apps**, and install **HermesEnabler2** on the Watch.
5. On the Watch, open **Settings → Privacy & Security → Developer Mode**, turn it on, restart, and confirm.

If you build from source with Xcode instead: open [HermesEnabler2.xcodeproj](HermesEnabler2.xcodeproj), select your Apple Watch, click **Run**, and follow the on-screen steps on the Watch. Keep the same Bundle Identifier and Apple ID for future updates.

### 3. Enable the faces with HermesEnabler on the iPhone

1. Keep the paired Watch near the iPhone, unlocked, and open **HermesEnabler** on the iPhone.
2. Wait for the iPhone app to show **Checking if this iPhone can sync watch faces…**. If it shows **Ready to Sync**, continue. If it shows **Sync Unavailable**, this path cannot be used on this iPhone; restart the iPhone and retry, or use [Clocky](https://github.com/pookjw/Clocky).
3. Tap **Add Hermès Faces** and read the alert. The app adds the two Hermès entries to the iPhone's watch-face store and queues the sync messages; the default selected face is **Hermès – Faubourg Party (2025)**.
4. Restart the iPhone's companion service. The easiest way for most users is to restart the iPhone, unlock it, and open the **Watch** app once. If you have a Mac connected to the iPhone, you can instead run `scripts/reload_nanotimekitcompaniond.sh <iPhone-UDID>` from the repository.
5. Keep the Watch near the unlocked iPhone and wake it. The Watch should switch to **Hermès – Faubourg Party (2025)**. If it does not, open the Watch app on the iPhone for a few seconds and wake the Watch again.
6. If the Watch face crashes or shows black, open the **Watch** app on the iPhone and choose another face in **My Faces** / Face Gallery. You can also remove the Hermès entries from the face gallery there.

### 4. Undo the face-sync changes

1. Open **HermesEnabler** on the iPhone and tap **Remove Hermès Faces**.
2. Restart the iPhone and open the **Watch** app once (or run `scripts/reload_nanotimekitcompaniond.sh <iPhone-UDID>` on a Mac).
3. If the Watch still shows a Hermès face, choose another face in the Apple Watch app.

## Guide (watchOS 27.0~27.3 beta 1)

Enable Hermès faces directly on your Apple Watch. Check your watchOS version in **Settings → General → About**.

### 1. What you need

- A paired Apple Watch and iPhone.
- A Mac or Windows PC with internet access, a USB cable for the iPhone, and your Apple ID.
- The IPA file from [Releases](https://github.com/pookjw/HermesEnabler/releases).

### 2. Install the app from Releases

**On a Mac (Sideloadly):**

1. Install [Sideloadly](https://sideloadly.io) and connect the iPhone with a cable.
2. Drag the downloaded IPA into Sideloadly, enter your Apple ID, turn off **Use automatic bundle ID**, set a fixed Bundle Identifier (for example `com.yourname.HermesEnabler`), and start signing.
3. On the iPhone, open **Settings → General → VPN & Device Management**, trust your developer certificate, then turn on **Settings → Privacy & Security → Developer Mode** and restart the iPhone.
4. Open the **Watch** app on the iPhone, go to **My Watch → Apps**, and install **HermesEnabler2** on the Watch.
5. On the Watch, open **Settings → Privacy & Security → Developer Mode**, turn it on, restart, and confirm.

**On Windows (WatchBridge):**

1. Install **Apple Mobile Device Service** (with [iTunes](https://www.apple.com/itunes/) or the **Apple Devices** app from Microsoft Store).
2. Download and extract `watchbridge-windows.zip` from [WatchBridge Releases](https://github.com/AdminZachary/iloader-for-windows/releases/latest), then run `WatchBridge.exe`. Connect the paired iPhone over USB and select it.
3. Pair the Watch, confirm the trust prompt, request the **Developer Mode** switch, and on the Watch open **Settings → Privacy & Security → Developer Mode**, turn it on, restart, and confirm. Return to WatchBridge and click **Check again**.
4. Sign in with your Apple ID, select the HermesEnabler2 IPA, and complete signing and installation. WatchBridge installs the iPhone app first and then the Watch app. Open **HermesEnabler2** on the Watch afterward.

If you build from source with Xcode instead: open [HermesEnabler2.xcodeproj](HermesEnabler2.xcodeproj), select your Apple Watch, click **Run**, and follow the on-screen steps on the Watch. Keep the same Bundle Identifier and Apple ID for future updates so your backup is preserved.

### 3. Use HermesEnabler2 on the Watch

1. Open **HermesEnabler2** on the Watch. The first screen asks you to create an initial MobileGestalt backup; tap **Create Initial Backup**. Keep this backup safe.
2. Open **Watch Faces**, turn on the Hermès / face options you want, and confirm the prompts. The app may ask you to restart the Watch or Carousel when finished.
3. If a face does not appear immediately, restart the Watch and check the face gallery again.

> **Before deleting the app**, open **MG Backups** in HermesEnabler2 on your watch and restore your original MobileGestalt backup.

## Credits

- [Gester](https://github.com/sasobhabha/Gester)
- [hotd0g](https://github.com/lostfnm/hotd0g)
- [worse_query](https://github.com/forcequitOS/worse_query)
