# HermesEnabler 2

[English](README.md) · [Tiếng Việt](README.vi.md) · [한국어](README.ko.md) · [简体中文](README.zh-CN.md) · [繁體中文](README.zh-TW.md) · [日本語](README.ja.md) · [Español](README.es.md) · [Français](README.fr.md) · [Deutsch](README.de.md) · [Português](README.pt.md)

![](image.png)

HermesEnabler 在 Apple Watch 上仅支持 **watchOS 27.0–27.3 beta 1**，在 iPhone 上仅支持 **iOS 17.0–27.3 和 iOS 27.4 beta 1**。如果两台设备的系统版本都不在支持范围内，请试试 [Clocky](https://github.com/pookjw/Clocky)。

## 指南 (支持 [hotd0g](https://github.com/lostfnm/hotd0g) 的 iOS 设备) - 实验性功能

如果 Apple Watch 提示你在 iPhone 上继续，请按照本指南同步 Hermès 表盘。此功能仍处于实验阶段。

**支持的 iOS 版本:** iOS 17.0–27.3, iOS 27.4 beta 1

**重要限制：** 此路径目前针对 watchOS 27.3 正式版 (24S310) 的表盘同步路径。在 24S310 上只有 **Hermès – Faubourg Party (2025)** 表盘被报告能正常显示。2026 表盘会导致 `ClockFace` 崩溃，五个较旧的 Hermès 表盘包显示黑屏，并且在测试期间于 watchOS 27.3 beta 1 (24S5284h) 上选择 2025 表盘时也观察到崩溃。此模式没有 MobileGestalt 备份界面。请仅在可恢复的手表上使用。

### 1. 你需要准备

- 已配对的 Apple Watch 和 iPhone。
- iPhone 上已开启 **iCloud 云盘**。打开 **设置 → [你的名字] → iCloud → iCloud 云盘**（较新 iOS 也可在“文件”App 设置中）并开启；再打开一次 **文件** App。
- 可上网的 Mac 或 Windows 电脑、用于 iPhone 的 USB 线缆以及你的 Apple ID。

### 2. 在 iPhone 和手表上安装 HermesEnabler

1. 从 [Releases](https://github.com/pookjw/HermesEnabler/releases) 下载 IPA。
2. 在 macOS 上用 Sideloadly、在 Windows 上用 WatchBridge 安装：
   - **macOS：** 安装 [Sideloadly](https://sideloadly.io)，连接 iPhone，拖入 IPA，输入 Apple ID，关闭 **Use automatic bundle ID**，设置固定的 Bundle Identifier 并签名。
   - **Windows：** 安装 **Apple Mobile Device Service**，连接已配对的 iPhone，下载并运行 [WatchBridge](https://github.com/AdminZachary/iloader-for-windows/releases/latest)，配对手表，请求 **Developer Mode**，使用 Apple ID 登录，选择 IPA 并安装。
3. 在 iPhone 上通过 **设置 → 通用 → VPN 与设备管理** 信任开发者证书，然后开启 **设置 → 隐私与安全性 → 开发者模式** 并重新启动 iPhone。
4. 在 iPhone 上打开 **Watch** App，进入 **我的手表 → App**，将 **HermesEnabler2** 安装到手表。
5. 在手表上打开 **设置 → 隐私与安全性 → 开发者模式**，开启后重新启动并确认。

如果你改用 Xcode 从源码构建：打开 [HermesEnabler2.xcodeproj](HermesEnabler2.xcodeproj)，选择你的 Apple Watch，点击 **Run**，并按照手表屏幕上的步骤操作。更新时请保持相同的 Bundle Identifier 和 Apple ID。

### 3. 在 iPhone 上使用 HermesEnabler 启用表盘

1. 让配对的手表靠近 iPhone 并处于解锁状态，然后在 iPhone 上打开 **HermesEnabler**。
2. 等待 iPhone App 显示 **Checking if this iPhone can sync watch faces…**。若显示 **Ready to Sync** 则继续；若显示 **Sync Unavailable**，则该 iPhone 无法使用此路径，请重新启动 iPhone 后重试，或使用 [Clocky](https://github.com/pookjw/Clocky)。
3. 点击 **Add Hermès Faces** 并阅读提示。App 会将两个 Hermès 条目添加到 iPhone 的手表表盘存储中并排队同步消息；默认选择的表盘是 **Hermès – Faubourg Party (2025)**。
4. 重启 iPhone 的配套服务。对大多数用户来说最简单的方法是重新启动 iPhone，解锁后打开一次 **Watch** App。如果你有连接到 iPhone 的 Mac，也可以在仓库中运行 `scripts/reload_nanotimekitcompaniond.sh <iPhone-UDID>`。
5. 将手表放在已解锁的 iPhone 附近并唤醒它。手表应切换到 **Hermès – Faubourg Party (2025)**。如果没有切换，请在 iPhone 上打开 Watch App 几秒钟，然后再次唤醒手表。
6. 如果手表表盘崩溃或显示黑屏，请在 iPhone 上打开 **Watch** App，在 **My Faces** / Face Gallery 中选择其他表盘。也可以在那里删除 Hermès 条目。

### 4. 撤销表盘同步更改

1. 在 iPhone 上打开 **HermesEnabler**，点击 **Remove Hermès Faces**。
2. 重新启动 iPhone 并打开一次 **Watch** App（或在 Mac 上运行 `scripts/reload_nanotimekitcompaniond.sh <iPhone-UDID>`）。
3. 如果手表仍然显示 Hermès 表盘，请在 Apple Watch App 中选择其他表盘。

## 指南 (watchOS 27.0~27.3 beta 1)

直接在 Apple Watch 上启用 Hermès 表盘。请在手表上打开**设置 → 通用 → 关于本机**查看 watchOS 版本。

### 1. 你需要准备

- 已配对的 Apple Watch 和 iPhone。
- 可上网的 Mac 或 Windows 电脑、用于 iPhone 的 USB 线缆以及你的 Apple ID。
- 从 [Releases](https://github.com/pookjw/HermesEnabler/releases) 下载的 IPA 文件。

### 2. 从 Releases 安装 App

**在 Mac 上（Sideloadly）：**

1. 安装 [Sideloadly](https://sideloadly.io) 并用线缆连接 iPhone。
2. 将下载的 IPA 拖入 Sideloadly，输入 Apple ID，关闭 **Use automatic bundle ID**，设置固定的 Bundle Identifier（例如 `com.yourname.HermesEnabler`），然后开始签名。
3. 在 iPhone 上打开 **设置 → 通用 → VPN 与设备管理**，信任开发者证书，然后开启 **设置 → 隐私与安全性 → 开发者模式** 并重新启动 iPhone。
4. 在 iPhone 上打开 **Watch** App，进入 **我的手表 → App**，将 **HermesEnabler2** 安装到手表。
5. 在手表上打开 **设置 → 隐私与安全性 → 开发者模式**，开启后重新启动并确认。

**在 Windows 上（WatchBridge）：**

1. 安装 **Apple Mobile Device Service**（通过 [iTunes](https://www.apple.com/itunes/) 或 Microsoft Store 的 **Apple Devices** App）。
2. 从 [WatchBridge Releases](https://github.com/AdminZachary/iloader-for-windows/releases/latest) 下载并解压 `watchbridge-windows.zip`，然后运行 `WatchBridge.exe`。通过 USB 连接已配对的 iPhone 并选择它。
3. 配对手表并确认信任提示，请求 **Developer Mode** 开关，然后在手表上打开 **设置 → 隐私与安全性 → 开发者模式**，开启后重新启动并确认。返回 WatchBridge 并点击 **Check again**。
4. 使用 Apple ID 登录，选择 HermesEnabler2 IPA，完成签名和安装。WatchBridge 会先安装 iPhone App，再安装 Watch App。之后在手表上打开 **HermesEnabler2**。

如果你改用 Xcode 从源码构建：打开 [HermesEnabler2.xcodeproj](HermesEnabler2.xcodeproj)，选择你的 Apple Watch，点击 **Run**，并按照手表屏幕上的步骤操作。今后更新时请保持相同的 Bundle Identifier 和 Apple ID，以保留备份。

### 3. 在手表上使用 HermesEnabler2

1. 在手表上打开 **HermesEnabler2**。首次界面会要求创建初始 MobileGestalt 备份，点击 **Create Initial Backup**。请妥善保管此备份。
2. 打开 **Watch Faces**，开启你想要的 Hermès / 表盘选项并确认提示。完成后 App 可能会要求重新启动手表或 Carousel。
3. 如果表盘没有立即出现，请重新启动手表并再次查看表盘图库。

> 删除 App 前，请务必通过 HermesEnabler2 App 恢复你的 MobileGestalt 备份。 (**MG Backups**)

## 致谢

- [Gester](https://github.com/sasobhabha/Gester)
- [hotd0g](https://github.com/lostfnm/hotd0g)
- [worse_query](https://github.com/forcequitOS/worse_query)
