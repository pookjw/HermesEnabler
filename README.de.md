# HermesEnabler 2

[English](README.md) · [Tiếng Việt](README.vi.md) · [한국어](README.ko.md) · [简体中文](README.zh-CN.md) · [繁體中文](README.zh-TW.md) · [日本語](README.ja.md) · [Español](README.es.md) · [Français](README.fr.md) · [Deutsch](README.de.md) · [Português](README.pt.md)

![](image.png)

HermesEnabler unterstützt auf der Apple Watch nur **watchOS 27.0–27.3 beta 1** und auf dem iPhone nur **iOS 17.0–27.3 und iOS 27.4 beta 1**. Wenn auf keinem der beiden Geräte eine unterstützte Version läuft, probiere [Clocky](https://github.com/pookjw/Clocky) aus.

## Anleitung ([hotd0g-fähige](https://github.com/lostfnm/hotd0g) iOS-Geräte) - Experimentell

Wenn deine Apple Watch dich auffordert, auf dem iPhone fortzufahren, folge dieser Anleitung. Die Synchronisierung von Hermès-Zifferblättern über das iPhone ist experimentell.

**Unterstützte iOS-Versionen:** iOS 17.0–27.3, iOS 27.4 beta 1

**Wichtige Einschränkungen:** Dieser Weg zielt derzeit auf die Zifferblatt-Synchronisierung von watchOS 27.3 final (24S310). Auf 24S310 wurde nur für das Zifferblatt **Hermès – Faubourg Party (2025)** gemeldet, dass es korrekt dargestellt wird. Das Zifferblatt 2026 bringt `ClockFace` zum Absturz, die fünf älteren Hermès-Zifferblatt-Pakete werden schwarz dargestellt, und während der Tests wurde auch ein Absturz nach Auswahl des Zifferblatts 2025 unter watchOS 27.3 beta 1 (24S5284h) beobachtet. In diesem Modus gibt es keine MobileGestalt-Backup-Oberfläche. Verwende ihn nur auf einer Watch, die du wiederherstellen kannst.

### 1. Was du brauchst

- Eine Apple Watch und ein gekoppeltes iPhone.
- **iCloud Drive** auf dem iPhone aktiviert. Öffne **Einstellungen → [dein Name] → iCloud → iCloud Drive** (oder die Dateien-App-Einstellungen auf neueren iOS-Versionen), aktiviere es und öffne die **Dateien**-App einmal.
- Einen Mac oder Windows-PC mit Internetzugang, ein USB-Kabel für das iPhone und deine Apple-ID.

### 2. HermesEnabler auf iPhone und Watch installieren

1. Lade die IPA von [Releases](https://github.com/pookjw/HermesEnabler/releases) herunter.
2. Installiere sie mit Sideloadly unter macOS oder WatchBridge unter Windows:
   - **macOS:** Installiere [Sideloadly](https://sideloadly.io), verbinde das iPhone, ziehe die IPA hinein, gib deine Apple-ID ein, deaktiviere **Use automatic bundle ID**, setze einen festen Bundle Identifier und signiere.
   - **Windows:** Installiere **Apple Mobile Device Service**, verbinde das gekoppelte iPhone, lade und starte [WatchBridge](https://github.com/AdminZachary/iloader-for-windows/releases/latest), kopple die Watch, fordere **Developer Mode** an, melde dich mit deiner Apple-ID an, wähle die IPA und installiere.
3. Vertraue auf dem iPhone dem Entwicklerzertifikat unter **Einstellungen → Allgemein → VPN und Geräteverwaltung**, aktiviere dann **Einstellungen → Datenschutz und Sicherheit → Entwicklermodus** und starte das iPhone neu.
4. Öffne auf dem iPhone die **Watch**-App, gehe zu **Meine Watch → Apps** und installiere **HermesEnabler2** auf der Watch.
5. Öffne auf der Watch **Einstellungen → Datenschutz und Sicherheit → Entwicklermodus**, schalte ihn ein, starte neu und bestätige.

Wenn du mit Xcode aus dem Quellcode baust: Öffne [HermesEnabler2.xcodeproj](HermesEnabler2.xcodeproj), wähle deine Apple Watch, klicke auf **Run** und folge den Schritten auf der Watch. Behalte bei Updates denselben Bundle Identifier und dieselbe Apple-ID.

### 3. Zifferblätter mit HermesEnabler auf dem iPhone aktivieren

1. Halte die gekoppelte Watch in der Nähe des iPhones, entsperrt, und öffne **HermesEnabler** auf dem iPhone.
2. Warte, bis die iPhone-App **Checking if this iPhone can sync watch faces…** anzeigt. Wenn **Ready to Sync** erscheint, fahre fort. Wenn **Sync Unavailable** erscheint, kann dieser Weg auf diesem iPhone nicht verwendet werden; starte das iPhone neu und versuche es erneut oder verwende [Clocky](https://github.com/pookjw/Clocky).
3. Tippe auf **Add Hermès Faces** und lies den Hinweis. Die App fügt die beiden Hermès-Einträge zum Zifferblattspeicher des iPhones hinzu und stellt die Synchronisierungsnachrichten in die Warteschlange; standardmäßig ausgewählt ist **Hermès – Faubourg Party (2025)**.
4. Starte den Companion-Dienst des iPhones neu. Am einfachsten ist es für die meisten Nutzer, das iPhone neu zu starten, zu entsperren und die **Watch**-App einmal zu öffnen. Wenn du einen mit dem iPhone verbundenen Mac hast, kannst du stattdessen `scripts/reload_nanotimekitcompaniond.sh <iPhone-UDID>` im Repository ausführen.
5. Halte die Watch in der Nähe des entsperrten iPhones und wecke sie. Die Watch sollte zu **Hermès – Faubourg Party (2025)** wechseln. Falls nicht, öffne die Watch-App auf dem iPhone einige Sekunden und wecke die Watch erneut.
6. Wenn das Zifferblatt abstürzt oder schwarz bleibt, öffne die **Watch**-App auf dem iPhone und wähle unter **My Faces** / Face Gallery ein anderes Zifferblatt. Dort kannst du auch die Hermès-Einträge aus der Galerie entfernen.

### 4. Zifferblatt-Synchronisierung rückgängig machen

1. Öffne **HermesEnabler** auf dem iPhone und tippe auf **Remove Hermès Faces**.
2. Starte das iPhone neu und öffne die **Watch**-App einmal (oder führe `scripts/reload_nanotimekitcompaniond.sh <iPhone-UDID>` auf einem Mac aus).
3. Wenn die Watch noch ein Hermès-Zifferblatt zeigt, wähle in der Apple-Watch-App ein anderes Zifferblatt.

## Anleitung (watchOS 27.0~27.3 beta 1)

Aktiviere Hermès-Zifferblätter direkt auf deiner Apple Watch. Die watchOS-Version findest du unter **Einstellungen → Allgemein → Info**.

### 1. Was du brauchst

- Eine Apple Watch und ein gekoppeltes iPhone.
- Einen Mac oder Windows-PC mit Internetzugang, ein USB-Kabel für das iPhone und deine Apple-ID.
- Die IPA-Datei von [Releases](https://github.com/pookjw/HermesEnabler/releases).

### 2. Die App von Releases installieren

**Auf dem Mac (Sideloadly):**

1. Installiere [Sideloadly](https://sideloadly.io) und verbinde das iPhone per Kabel.
2. Ziehe die heruntergeladene IPA in Sideloadly, gib deine Apple-ID ein, deaktiviere **Use automatic bundle ID**, setze einen festen Bundle Identifier (zum Beispiel `com.yourname.HermesEnabler`) und starte die Signierung.
3. Öffne auf dem iPhone **Einstellungen → Allgemein → VPN und Geräteverwaltung**, vertraue dem Entwicklerzertifikat, aktiviere dann **Einstellungen → Datenschutz und Sicherheit → Entwicklermodus** und starte das iPhone neu.
4. Öffne auf dem iPhone die **Watch**-App, gehe zu **Meine Watch → Apps** und installiere **HermesEnabler2** auf der Watch.
5. Öffne auf der Watch **Einstellungen → Datenschutz und Sicherheit → Entwicklermodus**, schalte ihn ein, starte neu und bestätige.

**Unter Windows (WatchBridge):**

1. Installiere **Apple Mobile Device Service** (mit [iTunes](https://www.apple.com/itunes/) oder der **Apple Devices**-App aus dem Microsoft Store).
2. Lade `watchbridge-windows.zip` von [WatchBridge Releases](https://github.com/AdminZachary/iloader-for-windows/releases/latest) herunter, entpacke es und starte `WatchBridge.exe`. Verbinde das gekoppelte iPhone über USB und wähle es aus.
3. Kopple die Watch, bestätige die Vertrauensabfrage, fordere den **Developer Mode**-Schalter an und öffne auf der Watch **Einstellungen → Datenschutz und Sicherheit → Entwicklermodus**, schalte ihn ein, starte neu und bestätige. Kehre zu WatchBridge zurück und klicke auf **Check again**.
4. Melde dich mit deiner Apple-ID an, wähle die HermesEnabler2-IPA und schließe Signierung und Installation ab. WatchBridge installiert zuerst die iPhone-App und danach die Watch-App. Öffne anschließend **HermesEnabler2** auf der Watch.

Wenn du stattdessen mit Xcode aus dem Quellcode baust: Öffne [HermesEnabler2.xcodeproj](HermesEnabler2.xcodeproj), wähle deine Apple Watch, klicke auf **Run** und folge den Schritten auf der Watch. Behalte bei künftigen Updates denselben Bundle Identifier und dieselbe Apple-ID, damit dein Backup erhalten bleibt.

### 3. HermesEnabler2 auf der Watch verwenden

1. Öffne **HermesEnabler2** auf der Watch. Der erste Bildschirm bittet dich, ein anfängliches MobileGestalt-Backup zu erstellen; tippe auf **Create Initial Backup**. Bewahre dieses Backup sicher auf.
2. Öffne **Watch Faces**, aktiviere die gewünschten Hermès-/Zifferblattoptionen und bestätige die Hinweise. Die App bittet dich möglicherweise danach, die Watch oder Carousel neu zu starten.
3. Wenn ein Zifferblatt nicht sofort erscheint, starte die Watch neu und prüfe die Zifferblattgalerie erneut.

> Stelle vor dem Löschen der App immer dein MobileGestalt-Backup über die HermesEnabler2-App wieder her. (**MG Backups**)

## Danksagungen

- [Gester](https://github.com/sasobhabha/Gester)
- [hotd0g](https://github.com/lostfnm/hotd0g)
- [worse_query](https://github.com/forcequitOS/worse_query)
