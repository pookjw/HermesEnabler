# HermesEnabler 2

[English](README.md) · [Tiếng Việt](README.vi.md) · [한국어](README.ko.md) · [简体中文](README.zh-CN.md) · [繁體中文](README.zh-TW.md) · [日本語](README.ja.md) · [Español](README.es.md) · [Français](README.fr.md) · [Deutsch](README.de.md) · [Português](README.pt.md)

![](image.png)

HermesEnabler는 Apple Watch에서 **watchOS 27.0~27.3 beta 1**만, iPhone에서 **iOS 17.0~27.3 및 iOS 27.4 beta 1**만 지원합니다. 두 기기 모두 지원 범위에 해당하지 않으면 [Clocky](https://github.com/pookjw/Clocky)를 사용해 보세요.

## 가이드 ([hotd0g 지원](https://github.com/lostfnm/hotd0g) iOS 기기) - 실험적 기능

Apple Watch에 iPhone에서 계속하라는 안내가 나오면 이 가이드를 따르세요. iPhone에서 Hermès 페이스를 동기화하는 실험적 기능입니다.

**지원 버전:** iOS 17.0~27.3 및 iOS 27.4 beta 1

**어떤 페이스를 쓸 수 있나요?** watchOS 27.3 정식 버전(24S310)에서 정상적으로 표시됐다는 보고가 있는 페이스는 **Faubourg Party(2025)**뿐입니다. 2026년 버전은 선택하면 페이스 앱이 종료될 수 있고, 이전 페이스 5종은 화면이 검게 나옵니다. watchOS 27.3 베타 1에서는 2025년 버전을 선택한 뒤에도 앱이 종료된 사례가 있습니다. 시계를 복구할 수 있는 경우에만 사용하세요.

### 1. 준비물

- 서로 페어링된 Apple Watch와 iPhone.
- iPhone에서 **iCloud Drive**가 켜져 있어야 합니다. **설정 → [내 이름] → iCloud → iCloud Drive**(또는 최신 iOS의 파일 앱 설정)를 열어 켜고 **파일** 앱을 한 번 여세요.
- 인터넷에 연결된 Mac 또는 Windows PC, iPhone용 USB 케이블, Apple ID.

### 2. iPhone과 Watch에 HermesEnabler 설치하기

1. [Releases](https://github.com/pookjw/HermesEnabler/releases)에서 IPA를 다운로드합니다.
2. macOS에서는 Sideloadly, Windows에서는 WatchBridge로 설치합니다.
   - **macOS:** [Sideloadly](https://sideloadly.io)를 설치하고 iPhone을 연결한 뒤 IPA를 끌어다 놓고 Apple ID를 입력합니다. **Use automatic bundle ID**를 끄고 고정된 Bundle Identifier를 설정한 뒤 서명합니다.
   - **Windows:** **Apple Mobile Device Service**를 설치하고 페어링된 iPhone을 연결한 뒤 [WatchBridge](https://github.com/AdminZachary/iloader-for-windows/releases/latest)를 다운로드해 실행합니다. Watch를 페어링하고 **Developer Mode**를 요청한 뒤 Apple ID로 로그인해 IPA를 선택하고 설치합니다.
3. iPhone에서 **설정 → 일반 → VPN 및 기기 관리**에서 개발자 인증서를 신뢰하고, **설정 → 개인정보 보호 및 보안 → 개발자 모드**를 켠 뒤 iPhone을 재시동합니다.
4. iPhone에서 **Watch** 앱을 열고 **내 Watch → 앱**으로 이동해 Watch에 **HermesEnabler2**를 설치합니다.
5. Watch에서 **설정 → 개인정보 보호 및 보안 → 개발자 모드**를 켜고 재시동한 뒤 확인합니다.

대신 Xcode로 직접 빌드하려면 [HermesEnabler2.xcodeproj](HermesEnabler2.xcodeproj)를 열고 Apple Watch를 선택한 뒤 **Run**을 누르고 Watch 화면의 안내를 따르세요. 업데이트할 때도 같은 Bundle Identifier와 Apple ID를 유지하세요.

### 3. iPhone의 HermesEnabler로 페이스 활성화하기

1. 페어링된 Watch를 iPhone 가까이에 두고 잠금 해제한 상태에서 iPhone의 **HermesEnabler**를 엽니다.
2. iPhone 앱에 **Checking if this iPhone can sync watch faces…**가 표시될 때까지 기다립니다. **Ready to Sync**이 나오면 계속 진행하세요. **Sync Unavailable**이 나오면 이 iPhone에서는 이 경로를 쓸 수 없습니다. iPhone을 재시동해 다시 시도하거나 [Clocky](https://github.com/pookjw/Clocky)를 사용하세요.
3. **Add Hermès Faces**를 누르고 안내를 확인합니다. 기본으로 선택되는 페이스는 **Hermès – Faubourg Party (2025)**입니다.
4. iPhone의 컴패니언 서비스를 재시작합니다. 대부분의 사용자에게는 iPhone을 재시동한 뒤 잠금 해제하고 **Watch** 앱을 한 번 여는 방법이 가장 쉽습니다. Mac이 iPhone에 연결되어 있다면 저장소에서 `scripts/reload_nanotimekitcompaniond.sh <iPhone-UDID>`를 실행해도 됩니다.
5. 잠금 해제된 iPhone 가까이에 Watch를 두고 깨웁니다. Watch가 **Hermès – Faubourg Party (2025)**로 바뀌어야 합니다. 바뀌지 않으면 iPhone에서 Watch 앱을 몇 초간 연 뒤 Watch를 다시 깨우세요.
6. Watch 페이스가 크래시하거나 검게 보이면 iPhone의 **Watch** 앱을 열어 **My Faces** / Face Gallery에서 다른 페이스를 선택하세요. 거기서 Hermès 항목을 삭제해도 됩니다.

### 4. 페이스 동기화 변경 되돌리기

1. iPhone에서 **HermesEnabler**를 열고 **Remove Hermès Faces**를 누릅니다.
2. iPhone을 재시동하고 **Watch** 앱을 한 번 엽니다(Mac에서는 `scripts/reload_nanotimekitcompaniond.sh <iPhone-UDID>` 실행).
3. Watch에 여전히 Hermès 페이스가 보이면 Apple Watch 앱에서 다른 페이스를 선택하세요.

## 가이드 (watchOS 27.0~27.3 beta 1)

Apple Watch에서 직접 Hermès 페이스를 활성화합니다. watchOS 버전은 시계의 **설정 → 일반 → 정보**에서 확인하세요.

### 1. 준비물

- 서로 페어링된 Apple Watch와 iPhone.
- 인터넷에 연결된 Mac 또는 Windows PC, iPhone용 USB 케이블, Apple ID.
- [Releases](https://github.com/pookjw/HermesEnabler/releases)에서 받은 IPA 파일.

### 2. Releases에서 앱 설치하기

**Mac (Sideloadly):**

1. [Sideloadly](https://sideloadly.io)를 설치하고 iPhone을 케이블로 연결합니다.
2. 다운로드한 IPA를 Sideloadly로 끌어다 놓고 Apple ID를 입력한 뒤 **Use automatic bundle ID**를 끄고 고정된 Bundle Identifier(예: `com.yourname.HermesEnabler`)를 설정하고 서명을 시작합니다.
3. iPhone에서 **설정 → 일반 → VPN 및 기기 관리**를 열어 개발자 인증서를 신뢰한 다음, **설정 → 개인정보 보호 및 보안 → 개발자 모드**를 켜고 iPhone을 재시동합니다.
4. iPhone에서 **Watch** 앱을 열고 **내 Watch → 앱**으로 이동해 Watch에 **HermesEnabler2**를 설치합니다.
5. Watch에서 **설정 → 개인정보 보호 및 보안 → 개발자 모드**를 켜고 재시동한 뒤 확인합니다.

**Windows (WatchBridge):**

1. **Apple Mobile Device Service**를 설치합니다([iTunes](https://www.apple.com/itunes/) 또는 Microsoft Store의 **Apple Devices** 앱).
2. [WatchBridge Releases](https://github.com/AdminZachary/iloader-for-windows/releases/latest)에서 `watchbridge-windows.zip`을 내려받아 압축을 풀고 `WatchBridge.exe`를 실행합니다. USB로 페어링된 iPhone을 연결해 선택합니다.
3. Watch를 페어링하고 신뢰 프롬프트를 확인한 뒤 **Developer Mode** 스위치를 요청합니다. Watch에서 **설정 → 개인정보 보호 및 보안 → 개발자 모드**를 켜고 재시동한 뒤 확인하고, WatchBridge로 돌아가 **Check again**을 누릅니다.
4. Apple ID로 로그인하고 HermesEnabler2 IPA를 선택해 서명과 설치를 마칩니다. WatchBridge는 iPhone 앱을 먼저 설치한 뒤 Watch 앱을 설치합니다. 이후 Watch에서 **HermesEnabler2**를 여세요.

대신 Xcode로 직접 빌드하려면 [HermesEnabler2.xcodeproj](HermesEnabler2.xcodeproj)를 열고 Apple Watch를 선택한 뒤 **Run**을 누르고 Watch 화면의 안내를 따르세요. 나중에 업데이트할 때도 같은 Bundle Identifier와 Apple ID를 유지해야 백업이 보존됩니다.

### 3. Watch에서 HermesEnabler2 사용하기

1. Watch에서 **HermesEnabler2**를 엽니다. 첫 화면에서 초기 MobileGestalt 백업을 만들라고 하면 **Create Initial Backup**을 누릅니다. 이 백업은 안전하게 보관하세요.
2. **Watch Faces**를 열고 원하는 Hermès 페이스 옵션을 켠 뒤 안내를 확인합니다. 완료 후 Watch나 Carousel을 재시동하라는 안내가 나올 수 있습니다.
3. 페이스가 바로 보이지 않으면 Watch를 재시동하고 페이스 갤러리를 다시 확인하세요.

> **앱을 삭제하기 전에** Apple Watch에서 HermesEnabler2의 **MG Backups**를 열고 처음 저장한 MobileGestalt 백업을 반드시 복원하세요.

## 크레딧

- [Gester](https://github.com/sasobhabha/Gester)
- [hotd0g](https://github.com/lostfnm/hotd0g)
- [worse_query](https://github.com/forcequitOS/worse_query)
