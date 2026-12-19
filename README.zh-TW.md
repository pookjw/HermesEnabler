# HermesEnabler 2

[English](README.md) · [Tiếng Việt](README.vi.md) · [한국어](README.ko.md) · [简体中文](README.zh-CN.md) · [繁體中文](README.zh-TW.md) · [日本語](README.ja.md) · [Español](README.es.md) · [Français](README.fr.md) · [Deutsch](README.de.md) · [Português](README.pt.md)

![](image.png)

HermesEnabler 在 Apple Watch 上僅支援 **watchOS 27.0–27.3 beta 1**，在 iPhone 上僅支援 **iOS 17.0–27.3 和 iOS 27.4 beta 1**。如果兩部裝置的系統版本都不在支援範圍內，請試試 [Clocky](https://github.com/pookjw/Clocky)。

## 指南 (支援 [hotd0g](https://github.com/lostfnm/hotd0g) 的 iOS 裝置) - 實驗性功能

如果 Apple Watch 提示你在 iPhone 上繼續，請依照本指南同步 Hermès 錶面。此功能仍在實驗階段。

**支援的 iOS 版本:** iOS 17.0–27.3, iOS 27.4 beta 1

**重要限制：** 此路徑目前針對 watchOS 27.3 正式版 (24S310) 的錶面同步路徑。在 24S310 上只有 **Hermès – Faubourg Party (2025)** 錶面被回報能正常顯示。2026 錶面會造成 `ClockFace` 當機，五個較舊的 Hermès 錶面套件顯示黑畫面，且在測試期間於 watchOS 27.3 beta 1 (24S5284h) 上選擇 2025 錶面時也觀察到當機。此模式沒有 MobileGestalt 備份介面。請僅在可復原的手錶上使用。

### 1. 你需要準備

- 已配對的 Apple Watch 和 iPhone。
- iPhone 上已開啟 **iCloud 雲碟**。開啟 **設定 → [你的名字] → iCloud → iCloud 雲碟**（較新 iOS 也可在「檔案」App 設定中）並開啟；再開啟一次 **檔案** App。
- 可上網的 Mac 或 Windows 電腦、用於 iPhone 的 USB 線材以及你的 Apple ID。

### 2. 在 iPhone 和手錶上安裝 HermesEnabler

1. 從 [Releases](https://github.com/pookjw/HermesEnabler/releases) 下載 IPA。
2. 在 macOS 上用 Sideloadly、在 Windows 上用 WatchBridge 安裝：
   - **macOS：** 安裝 [Sideloadly](https://sideloadly.io)，連接 iPhone，拖入 IPA，輸入 Apple ID，關閉 **Use automatic bundle ID**，設定固定的 Bundle Identifier 並簽署。
   - **Windows：** 安裝 **Apple Mobile Device Service**，連接已配對的 iPhone，下載並執行 [WatchBridge](https://github.com/AdminZachary/iloader-for-windows/releases/latest)，配對手錶，要求 **Developer Mode**，使用 Apple ID 登入，選擇 IPA 並安裝。
3. 在 iPhone 上透過 **設定 → 一般 → VPN 與裝置管理** 信任開發者憑證，然後開啟 **設定 → 隱私權與安全性 → 開發者模式** 並重新啟動 iPhone。
4. 在 iPhone 上開啟 **Watch** App，前往 **我的手錶 → App**，將 **HermesEnabler2** 安裝到手錶。
5. 在手錶上開啟 **設定 → 隱私權與安全性 → 開發者模式**，開啟後重新啟動並確認。

如果你改用 Xcode 從原始碼建置：開啟 [HermesEnabler2.xcodeproj](HermesEnabler2.xcodeproj)，選擇你的 Apple Watch，按一下 **Run**，並依照手錶螢幕上的步驟操作。更新時請保持相同的 Bundle Identifier 與 Apple ID。

### 3. 在 iPhone 上使用 HermesEnabler 啟用錶面

1. 讓配對的手錶靠近 iPhone 並處於解鎖狀態，然後在 iPhone 上開啟 **HermesEnabler**。
2. 等待 iPhone App 顯示 **Checking if this iPhone can sync watch faces…**。若顯示 **Ready to Sync** 則繼續；若顯示 **Sync Unavailable**，則該 iPhone 無法使用此路徑，請重新啟動 iPhone 後重試，或使用 [Clocky](https://github.com/pookjw/Clocky)。
3. 按一下 **Add Hermès Faces** 並閱讀提示。App 會將兩個 Hermès 項目加入 iPhone 的手錶錶面儲存並排入同步訊息；預設選擇的錶面是 **Hermès – Faubourg Party (2025)**。
4. 重新啟動 iPhone 的配套服務。對大多數使用者來說最簡單的方法是重新啟動 iPhone，解鎖後開啟一次 **Watch** App。如果你有連接到 iPhone 的 Mac，也可以在儲存庫中執行 `scripts/reload_nanotimekitcompaniond.sh <iPhone-UDID>`。
5. 將手錶放在已解鎖的 iPhone 附近並喚醒它。手錶應切換到 **Hermès – Faubourg Party (2025)**。如果沒有切換，請在 iPhone 上開啟 Watch App 幾秒鐘，然後再次喚醒手錶。
6. 如果手錶錶面當機或顯示黑畫面，請在 iPhone 上開啟 **Watch** App，在 **My Faces** / Face Gallery 中選擇其他錶面。也可以在那裡刪除 Hermès 項目。

### 4. 復原錶面同步變更

1. 在 iPhone 上開啟 **HermesEnabler**，按一下 **Remove Hermès Faces**。
2. 重新啟動 iPhone 並開啟一次 **Watch** App（或在 Mac 上執行 `scripts/reload_nanotimekitcompaniond.sh <iPhone-UDID>`）。
3. 如果手錶仍然顯示 Hermès 錶面，請在 Apple Watch App 中選擇其他錶面。

## 指南 (watchOS 27.0~27.3 beta 1)

直接在 Apple Watch 上啟用 Hermès 錶面。請在手錶上開啟**設定 → 一般 → 關於本機**查看 watchOS 版本。

### 1. 你需要準備

- 已配對的 Apple Watch 和 iPhone。
- 可上網的 Mac 或 Windows 電腦、用於 iPhone 的 USB 線材以及你的 Apple ID。
- 從 [Releases](https://github.com/pookjw/HermesEnabler/releases) 下載的 IPA 檔案。

### 2. 從 Releases 安裝 App

**在 Mac 上（Sideloadly）：**

1. 安裝 [Sideloadly](https://sideloadly.io) 並用線材連接 iPhone。
2. 將下載的 IPA 拖入 Sideloadly，輸入 Apple ID，關閉 **Use automatic bundle ID**，設定固定的 Bundle Identifier（例如 `com.yourname.HermesEnabler`），然後開始簽署。
3. 在 iPhone 上開啟 **設定 → 一般 → VPN 與裝置管理**，信任開發者憑證，然後開啟 **設定 → 隱私權與安全性 → 開發者模式** 並重新啟動 iPhone。
4. 在 iPhone 上開啟 **Watch** App，前往 **我的手錶 → App**，將 **HermesEnabler2** 安裝到手錶。
5. 在手錶上開啟 **設定 → 隱私權與安全性 → 開發者模式**，開啟後重新啟動並確認。

**在 Windows 上（WatchBridge）：**

1. 安裝 **Apple Mobile Device Service**（透過 [iTunes](https://www.apple.com/itunes/) 或 Microsoft Store 的 **Apple Devices** App）。
2. 從 [WatchBridge Releases](https://github.com/AdminZachary/iloader-for-windows/releases/latest) 下載並解壓縮 `watchbridge-windows.zip`，然後執行 `WatchBridge.exe`。透過 USB 連接已配對的 iPhone 並選擇它。
3. 配對手錶並確認信任提示，要求 **Developer Mode** 開關，然後在手錶上開啟 **設定 → 隱私權與安全性 → 開發者模式**，開啟後重新啟動並確認。回到 WatchBridge 並按一下 **Check again**。
4. 使用 Apple ID 登入，選擇 HermesEnabler2 IPA，完成簽署與安裝。WatchBridge 會先安裝 iPhone App，再安裝 Watch App。之後在手錶上開啟 **HermesEnabler2**。

如果你改用 Xcode 從原始碼建置：開啟 [HermesEnabler2.xcodeproj](HermesEnabler2.xcodeproj)，選擇你的 Apple Watch，按一下 **Run**，並依照手錶螢幕上的步驟操作。日後更新時請保持相同的 Bundle Identifier 與 Apple ID，以保留備份。

### 3. 在手錶上使用 HermesEnabler2

1. 在手錶上開啟 **HermesEnabler2**。首次畫面會要求建立初始 MobileGestalt 備份，按一下 **Create Initial Backup**。請妥善保管此備份。
2. 開啟 **Watch Faces**，開啟你想要的 Hermès / 錶面選項並確認提示。完成後 App 可能會要求重新啟動手錶或 Carousel。
3. 如果錶面沒有立即出現，請重新啟動手錶並再次查看錶面圖庫。

> 刪除 App 前，請務必透過 HermesEnabler2 App 還原你的 MobileGestalt 備份。 (**MG Backups**)

## 致謝

- [Gester](https://github.com/sasobhabha/Gester)
- [hotd0g](https://github.com/lostfnm/hotd0g)
- [worse_query](https://github.com/forcequitOS/worse_query)
