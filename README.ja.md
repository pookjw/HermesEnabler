# HermesEnabler 2

[English](README.md) · [Tiếng Việt](README.vi.md) · [한국어](README.ko.md) · [简体中文](README.zh-CN.md) · [繁體中文](README.zh-TW.md) · [日本語](README.ja.md) · [Español](README.es.md) · [Français](README.fr.md) · [Deutsch](README.de.md) · [Português](README.pt.md)

![](image.png)

HermesEnabler の対応バージョンは、Apple Watch では **watchOS 27.0～27.3 beta 1**、iPhone では **iOS 17.0～27.3 および iOS 27.4 beta 1** のみです。どちらも対象外の場合は [Clocky](https://github.com/pookjw/Clocky) をお試しください。

## ガイド ([hotd0g 対応](https://github.com/lostfnm/hotd0g) iOS デバイス) - 実験的機能

Apple Watch に iPhone で続けるよう案内が表示されたら、この手順に従ってください。iPhone から Hermès の文字盤を同期する実験的な機能です。

**対応 iOS バージョン:** iOS 17.0–27.3, iOS 27.4 beta 1

**重要な制限:** この経路は現在 watchOS 27.3 正式版 (24S310) のフェイス同期経路を対象としています。24S310 で正常に描画されると報告されているのは **Hermès – Faubourg Party (2025)** のみです。2026 の文字盤は `ClockFace` をクラッシュさせ、古い Hermès バンドル文字盤 5 種は黒画面になり、テスト中に watchOS 27.3 beta 1 (24S5284h) で 2025 の文字盤を選択した際もクラッシュが観測されました。このモードには MobileGestalt バックアップ UI はありません。復旧できる Watch でのみ使用してください。

### 1. 必要なもの

- ペアリング済みの Apple Watch と iPhone。
- iPhone で **iCloud Drive** を有効にしておく必要があります。**設定 → [自分の名前] → iCloud → iCloud Drive**(新しい iOS ではファイル App の設定)を開いてオンにし、**ファイル** App を一度開きます。
- インターネットに接続した Mac または Windows PC、iPhone 用 USB ケーブル、Apple ID。

### 2. iPhone と Watch に HermesEnabler をインストールする

1. [Releases](https://github.com/pookjw/HermesEnabler/releases) から IPA をダウンロードします。
2. macOS では Sideloadly、Windows では WatchBridge でインストールします。
   - **macOS:** [Sideloadly](https://sideloadly.io) をインストールして iPhone を接続し、IPA をドラッグして Apple ID を入力します。**Use automatic bundle ID** をオフにし、固定の Bundle Identifier を設定して署名します。
   - **Windows:** **Apple Mobile Device Service** をインストールし、ペアリングされた iPhone を接続します。[WatchBridge](https://github.com/AdminZachary/iloader-for-windows/releases/latest) をダウンロードして実行し、Watch をペアリングして **Developer Mode** を要求します。Apple ID でサインインし、IPA を選択してインストールします。
3. iPhone の **設定 → 一般 → VPN とデバイス管理** で開発者証明書を信頼し、**設定 → プライバシーとセキュリティ → デベロッパモード** をオンにして iPhone を再起動します。
4. iPhone の **Watch** アプリを開き、**マイ Watch → アプリ** から Watch に **HermesEnabler2** をインストールします。
5. Watch の **設定 → プライバシーとセキュリティ → デベロッパモード** をオンにし、再起動して確認します。

代わりに Xcode でソースからビルドする場合は、[HermesEnabler2.xcodeproj](HermesEnabler2.xcodeproj) を開き、Apple Watch を選択して **Run** を押し、Watch 画面の手順に従います。更新時も同じ Bundle Identifier と Apple ID を維持してください。

### 3. iPhone の HermesEnabler で文字盤を有効にする

1. ペアリングされた Watch を iPhone の近くに置いてロック解除し、iPhone で **HermesEnabler** を開きます。
2. iPhone アプリに **Checking if this iPhone can sync watch faces…** が表示されるまで待ちます。**Ready to Sync** と表示されたら次へ進みます。**Sync Unavailable** の場合はこの iPhone ではこの経路を使えません。iPhone を再起動して再試行するか、[Clocky](https://github.com/pookjw/Clocky) を使用してください。
3. **Add Hermès Faces** を押してアラートを確認します。アプリは iPhone の watch-face ストアに Hermès の 2 項目を追加し、同期メッセージをキューに入れます。既定で選択される文字盤は **Hermès – Faubourg Party (2025)** です。
4. iPhone のコンパニオンサービスを再起動します。多くの場合は iPhone を再起動してロック解除し、**Watch** アプリを一度開くのが最も簡単です。iPhone に接続した Mac がある場合は、リポジトリで `scripts/reload_nanotimekitcompaniond.sh <iPhone-UDID>` を実行しても構いません。
5. ロック解除した iPhone の近くに Watch を置いて起こします。Watch は **Hermès – Faubourg Party (2025)** に切り替わるはずです。切り替わらない場合は iPhone で Watch アプリを数秒開き、Watch をもう一度起こしてください。
6. Watch の文字盤がクラッシュしたり黒画面になったりする場合は、iPhone の **Watch** アプリを開き、**My Faces** / Face Gallery で別の文字盤を選びます。そこで Hermès の項目を削除することもできます。

### 4. フェイス同期の変更を元に戻す

1. iPhone で **HermesEnabler** を開き、**Remove Hermès Faces** を押します。
2. iPhone を再起動し、**Watch** アプリを一度開きます(Mac では `scripts/reload_nanotimekitcompaniond.sh <iPhone-UDID>` を実行)。
3. Watch にまだ Hermès の文字盤が表示される場合は、Apple Watch アプリで別の文字盤を選択してください。

## ガイド (watchOS 27.0~27.3 beta 1)

Apple Watch で直接 Hermès の文字盤を有効にします。watchOS のバージョンは **設定 → 一般 → 情報** で確認できます。

### 1. 必要なもの

- ペアリング済みの Apple Watch と iPhone。
- インターネットに接続した Mac または Windows PC、iPhone 用 USB ケーブル、Apple ID。
- [Releases](https://github.com/pookjw/HermesEnabler/releases) からダウンロードした IPA ファイル。

### 2. Releases からアプリをインストールする

**Mac の場合 (Sideloadly):**

1. [Sideloadly](https://sideloadly.io) をインストールし、ケーブルで iPhone を接続します。
2. ダウンロードした IPA を Sideloadly にドラッグし、Apple ID を入力します。**Use automatic bundle ID** をオフにし、固定の Bundle Identifier(例: `com.yourname.HermesEnabler`)を設定して署名を開始します。
3. iPhone の **設定 → 一般 → VPN とデバイス管理** で開発者証明書を信頼し、**設定 → プライバシーとセキュリティ → デベロッパモード** をオンにして iPhone を再起動します。
4. iPhone の **Watch** アプリを開き、**マイ Watch → アプリ** から Watch に **HermesEnabler2** をインストールします。
5. Watch の **設定 → プライバシーとセキュリティ → デベロッパモード** をオンにし、再起動して確認します。

**Windows の場合 (WatchBridge):**

1. **Apple Mobile Device Service** をインストールします([iTunes](https://www.apple.com/itunes/) または Microsoft Store の **Apple Devices** アプリ)。
2. [WatchBridge Releases](https://github.com/AdminZachary/iloader-for-windows/releases/latest) から `watchbridge-windows.zip` をダウンロードして展開し、`WatchBridge.exe` を実行します。USB でペアリングされた iPhone を接続して選択します。
3. Watch をペアリングして信頼プロンプトを確認し、**Developer Mode** スイッチを要求します。Watch の **設定 → プライバシーとセキュリティ → デベロッパモード** をオンにして再起動し確認したら、WatchBridge に戻って **Check again** を押します。
4. Apple ID でサインインし、HermesEnabler2 の IPA を選択して署名とインストールを完了します。WatchBridge は iPhone アプリを先に、その後 Watch アプリをインストールします。その後 Watch で **HermesEnabler2** を開きます。

代わりに Xcode でソースからビルドする場合は、[HermesEnabler2.xcodeproj](HermesEnabler2.xcodeproj) を開き、Apple Watch を選択して **Run** を押し、Watch 画面の手順に従います。今後の更新でも同じ Bundle Identifier と Apple ID を維持するとバックアップが保持されます。

### 3. Watch で HermesEnabler2 を使う

1. Watch で **HermesEnabler2** を開きます。最初の画面で MobileGestalt の初期バックアップ作成を求められたら **Create Initial Backup** を押します。このバックアップは大切に保管してください。
2. **Watch Faces** を開き、有効にしたい Hermès / 文字盤のオプションをオンにして案内を確認します。完了後に Watch または Carousel の再起動を求められる場合があります。
3. 文字盤がすぐに表示されない場合は Watch を再起動し、文字盤ギャラリーをもう一度確認してください。

> アプリを削除する前に、必ず HermesEnabler2 アプリで MobileGestalt バックアップを復元してください。 (**MG Backups**)

## クレジット

- [Gester](https://github.com/sasobhabha/Gester)
- [hotd0g](https://github.com/lostfnm/hotd0g)
- [worse_query](https://github.com/forcequitOS/worse_query)
