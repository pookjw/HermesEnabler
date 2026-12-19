# HermesEnabler 2

[English](README.md) · [Tiếng Việt](README.vi.md) · [한국어](README.ko.md) · [简体中文](README.zh-CN.md) · [繁體中文](README.zh-TW.md) · [日本語](README.ja.md) · [Español](README.es.md) · [Français](README.fr.md) · [Deutsch](README.de.md) · [Português](README.pt.md)

![](image.png)

HermesEnabler prend uniquement en charge **watchOS 27.0 à 27.3 beta 1** sur l’Apple Watch et **iOS 17.0 à 27.3 ainsi qu’iOS 27.4 beta 1** sur l’iPhone. Si aucun des deux appareils n’utilise une version compatible, essayez [Clocky](https://github.com/pookjw/Clocky).

## Guide (appareils iOS [compatibles hotd0g](https://github.com/lostfnm/hotd0g)) - Expérimental

Si votre Apple Watch vous invite à poursuivre sur l’iPhone, suivez ce guide pour synchroniser les cadrans Hermès. Cette fonction est expérimentale.

**Versions d’iOS compatibles:** iOS 17.0–27.3, iOS 27.4 beta 1

**Limites importantes :** cette voie cible actuellement la synchronisation des cadrans de watchOS 27.3 final (24S310). Sur 24S310, seul le cadran **Hermès – Faubourg Party (2025)** est signalé comme s’affichant correctement. Le cadran 2026 fait planter `ClockFace`, les cinq anciens cadrans du paquet Hermès s’affichent en noir, et un plantage a aussi été observé lors de la sélection du cadran 2025 sur watchOS 27.3 beta 1 (24S5284h) pendant les tests. Ce mode ne comporte pas d’interface de sauvegarde MobileGestalt. Utilisez-le uniquement sur une montre que vous pouvez récupérer.

### 1. Ce qu’il vous faut

- Une Apple Watch jumelée à un iPhone.
- **iCloud Drive** activé sur l’iPhone. Ouvrez **Réglages → [votre nom] → iCloud → iCloud Drive** (ou les réglages de l’app Fichiers sur les iOS plus récents), activez-le et ouvrez une fois l’app **Fichiers**.
- Un Mac ou un PC Windows avec accès à Internet, un câble USB pour l’iPhone et votre identifiant Apple.

### 2. Installer HermesEnabler sur l’iPhone et la montre

1. Téléchargez l’IPA depuis [Releases](https://github.com/pookjw/HermesEnabler/releases).
2. Installez-le avec Sideloadly sur macOS ou WatchBridge sur Windows :
   - **macOS :** installez [Sideloadly](https://sideloadly.io), connectez l’iPhone, glissez l’IPA, saisissez votre identifiant Apple, désactivez **Use automatic bundle ID**, définissez un Bundle Identifier fixe et signez.
   - **Windows :** installez **Apple Mobile Device Service**, connectez l’iPhone associé, téléchargez et lancez [WatchBridge](https://github.com/AdminZachary/iloader-for-windows/releases/latest), associez la montre, demandez **Developer Mode**, connectez-vous avec votre identifiant Apple, sélectionnez l’IPA et installez.
3. Sur l’iPhone, faites confiance au certificat de développeur dans **Réglages → Général → VPN et gestion de l’appareil**, activez **Réglages → Confidentialité et sécurité → Mode développeur** puis redémarrez l’iPhone.
4. Ouvrez l’app **Watch** sur l’iPhone, allez dans **Ma Montre → Apps** et installez **HermesEnabler2** sur la montre.
5. Sur la montre, ouvrez **Réglages → Confidentialité et sécurité → Mode développeur**, activez-le, redémarrez et confirmez.

Si vous compilez depuis le code avec Xcode : ouvrez [HermesEnabler2.xcodeproj](HermesEnabler2.xcodeproj), sélectionnez votre Apple Watch, cliquez sur **Run** et suivez les étapes sur la montre. Conservez le même Bundle Identifier et identifiant Apple lors des mises à jour.

### 3. Activer les cadrans avec HermesEnabler sur l’iPhone

1. Gardez la montre associée près de l’iPhone, déverrouillée, et ouvrez **HermesEnabler** sur l’iPhone.
2. Attendez que l’app iPhone affiche **Checking if this iPhone can sync watch faces…**. Si elle affiche **Ready to Sync**, continuez. Si elle affiche **Sync Unavailable**, cette voie n’est pas utilisable sur cet iPhone ; redémarrez l’iPhone et réessayez, ou utilisez [Clocky](https://github.com/pookjw/Clocky).
3. Touchez **Add Hermès Faces** et lisez l’alerte. L’app ajoute les deux entrées Hermès au stockage de cadrans de l’iPhone et met en file les messages de synchronisation ; le cadran sélectionné par défaut est **Hermès – Faubourg Party (2025)**.
4. Redémarrez le service compagnon de l’iPhone. Le plus simple pour la plupart des utilisateurs est de redémarrer l’iPhone, de le déverrouiller et d’ouvrir une fois l’app **Watch**. Si vous avez un Mac connecté à l’iPhone, vous pouvez aussi exécuter `scripts/reload_nanotimekitcompaniond.sh <iPhone-UDID>` depuis le dépôt.
5. Gardez la montre près de l’iPhone déverrouillé et réveillez-la. La montre doit passer à **Hermès – Faubourg Party (2025)**. Sinon, ouvrez l’app Watch sur l’iPhone quelques secondes puis réveillez à nouveau la montre.
6. Si le cadran de la montre plante ou s’affiche en noir, ouvrez l’app **Watch** sur l’iPhone et choisissez un autre cadran dans **My Faces** / Face Gallery. Vous pouvez aussi y supprimer les entrées Hermès de la galerie.

### 4. Annuler les modifications de synchronisation des cadrans

1. Ouvrez **HermesEnabler** sur l’iPhone et touchez **Remove Hermès Faces**.
2. Redémarrez l’iPhone et ouvrez une fois l’app **Watch** (ou exécutez `scripts/reload_nanotimekitcompaniond.sh <iPhone-UDID>` sur un Mac).
3. Si la montre affiche encore un cadran Hermès, choisissez un autre cadran dans l’app Apple Watch.

## Guide (watchOS 27.0~27.3 beta 1)

Activez les cadrans Hermès directement sur votre Apple Watch. Vérifiez la version de watchOS dans **Réglages → Général → Informations**.

### 1. Ce qu’il vous faut

- Une Apple Watch jumelée à un iPhone.
- Un Mac ou un PC Windows avec accès à Internet, un câble USB pour l’iPhone et votre identifiant Apple.
- Le fichier IPA téléchargé depuis [Releases](https://github.com/pookjw/HermesEnabler/releases).

### 2. Installer l’app depuis Releases

**Sur Mac (Sideloadly) :**

1. Installez [Sideloadly](https://sideloadly.io) et connectez l’iPhone avec un câble.
2. Glissez l’IPA téléchargé dans Sideloadly, saisissez votre identifiant Apple, désactivez **Use automatic bundle ID**, définissez un Bundle Identifier fixe (par exemple `com.yourname.HermesEnabler`) et lancez la signature.
3. Sur l’iPhone, ouvrez **Réglages → Général → VPN et gestion de l’appareil**, faites confiance au certificat de développeur, activez **Réglages → Confidentialité et sécurité → Mode développeur** puis redémarrez l’iPhone.
4. Ouvrez l’app **Watch** sur l’iPhone, allez dans **Ma Montre → Apps** et installez **HermesEnabler2** sur la montre.
5. Sur la montre, ouvrez **Réglages → Confidentialité et sécurité → Mode développeur**, activez-le, redémarrez et confirmez.

**Sur Windows (WatchBridge) :**

1. Installez **Apple Mobile Device Service** (avec [iTunes](https://www.apple.com/itunes/) ou l’app **Apple Devices** du Microsoft Store).
2. Téléchargez et extrayez `watchbridge-windows.zip` depuis [WatchBridge Releases](https://github.com/AdminZachary/iloader-for-windows/releases/latest), puis lancez `WatchBridge.exe`. Connectez l’iPhone associé en USB et sélectionnez-le.
3. Associez la montre, confirmez l’invite de confiance, demandez le commutateur **Developer Mode**, puis sur la montre ouvrez **Réglages → Confidentialité et sécurité → Mode développeur**, activez-le, redémarrez et confirmez. Revenez à WatchBridge et cliquez sur **Check again**.
4. Connectez-vous avec votre identifiant Apple, sélectionnez l’IPA HermesEnabler2 et terminez la signature et l’installation. WatchBridge installe d’abord l’app iPhone puis l’app Montre. Ouvrez ensuite **HermesEnabler2** sur la montre.

Si vous compilez depuis le code avec Xcode : ouvrez [HermesEnabler2.xcodeproj](HermesEnabler2.xcodeproj), sélectionnez votre Apple Watch, cliquez sur **Run** et suivez les étapes affichées sur la montre. Conservez le même Bundle Identifier et le même identifiant Apple lors des mises à jour pour préserver la sauvegarde.

### 3. Utiliser HermesEnabler2 sur la montre

1. Ouvrez **HermesEnabler2** sur la montre. Le premier écran demande de créer une sauvegarde initiale de MobileGestalt ; touchez **Create Initial Backup**. Conservez cette sauvegarde en lieu sûr.
2. Ouvrez **Watch Faces**, activez les options Hermès / cadrans souhaitées et confirmez les invites. L’app peut demander de redémarrer la montre ou Carousel à la fin.
3. Si un cadran n’apparaît pas immédiatement, redémarrez la montre et vérifiez à nouveau la galerie.

> Avant de supprimer l’app, restaurez toujours votre sauvegarde MobileGestalt via l’app HermesEnabler2. (**MG Backups**)

## Crédits

- [Gester](https://github.com/sasobhabha/Gester)
- [hotd0g](https://github.com/lostfnm/hotd0g)
- [worse_query](https://github.com/forcequitOS/worse_query)
