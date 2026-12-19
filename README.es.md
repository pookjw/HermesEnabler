# HermesEnabler 2

[English](README.md) · [Tiếng Việt](README.vi.md) · [한국어](README.ko.md) · [简体中文](README.zh-CN.md) · [繁體中文](README.zh-TW.md) · [日本語](README.ja.md) · [Español](README.es.md) · [Français](README.fr.md) · [Deutsch](README.de.md) · [Português](README.pt.md)

![](image.png)

HermesEnabler solo admite **watchOS 27.0–27.3 beta 1** en el Apple Watch e **iOS 17.0–27.3 e iOS 27.4 beta 1** en el iPhone. Si ninguno de los dos dispositivos tiene una versión compatible, prueba [Clocky](https://github.com/pookjw/Clocky).

## Guía (dispositivos iOS [compatibles con hotd0g](https://github.com/lostfnm/hotd0g)) - Experimental

Si el Apple Watch te pide que continúes en el iPhone, sigue esta guía para sincronizar las esferas Hermès. Esta función es experimental.

**Versiones de iOS compatibles:** iOS 17.0–27.3, iOS 27.4 beta 1

**Límites importantes:** esta ruta apunta actualmente a la ruta de sincronización de esferas de watchOS 27.3 final (24S310). En 24S310 solo se ha informado que se muestra correctamente la esfera **Hermès – Faubourg Party (2025)**. La esfera 2026 bloquea `ClockFace`, las cinco esferas antiguas del paquete Hermès se ven en negro y durante las pruebas también se observó un bloqueo al seleccionar la esfera 2025 en watchOS 27.3 beta 1 (24S5284h). Este modo no tiene interfaz de copia de seguridad de MobileGestalt. Úsalo solo en un reloj que puedas recuperar.

### 1. Qué necesitas

- Un Apple Watch y un iPhone enlazados.
- **iCloud Drive** activado en el iPhone. Abre **Ajustes → [tu nombre] → iCloud → iCloud Drive** (o los ajustes de la app Archivos en iOS más recientes), actívalo y abre la app **Archivos** una vez.
- Un Mac o PC con Windows con conexión a internet, un cable USB para el iPhone y tu Apple ID.

### 2. Instala HermesEnabler en el iPhone y el reloj

1. Descarga el IPA desde [Releases](https://github.com/pookjw/HermesEnabler/releases).
2. Instálalo con Sideloadly en macOS o WatchBridge en Windows:
   - **macOS:** instala [Sideloadly](https://sideloadly.io), conecta el iPhone, arrastra el IPA, introduce tu Apple ID, desactiva **Use automatic bundle ID**, define un Bundle Identifier fijo y firma.
   - **Windows:** instala **Apple Mobile Device Service**, conecta el iPhone emparejado, descarga y ejecuta [WatchBridge](https://github.com/AdminZachary/iloader-for-windows/releases/latest), empareja el reloj, solicita **Developer Mode**, inicia sesión con tu Apple ID, selecciona el IPA e instala.
3. En el iPhone, confía en el certificado de desarrollador en **Ajustes → General → VPN y gestión de dispositivos**, activa **Ajustes → Privacidad y seguridad → Modo desarrollador** y reinicia el iPhone.
4. Abre la app **Watch** en el iPhone, ve a **Mi Watch → Apps** e instala **HermesEnabler2** en el reloj.
5. En el reloj, abre **Ajustes → Privacidad y seguridad → Modo desarrollador**, actívalo, reinicia y confirma.

Si compilas desde el código con Xcode: abre [HermesEnabler2.xcodeproj](HermesEnabler2.xcodeproj), selecciona tu Apple Watch, pulsa **Run** y sigue los pasos en el reloj. Mantén el mismo Bundle Identifier y Apple ID en futuras actualizaciones.

### 3. Activa las esferas con HermesEnabler en el iPhone

1. Mantén el reloj emparejado cerca del iPhone, desbloqueado, y abre **HermesEnabler** en el iPhone.
2. Espera a que la app del iPhone muestre **Checking if this iPhone can sync watch faces…**. Si muestra **Ready to Sync**, continúa. Si muestra **Sync Unavailable**, esta ruta no se puede usar en este iPhone; reinicia el iPhone y vuelve a intentarlo, o usa [Clocky](https://github.com/pookjw/Clocky).
3. Pulsa **Add Hermès Faces** y lee el aviso. La app añade las dos entradas de Hermès al almacén de esferas del iPhone y pone en cola los mensajes de sincronización; la esfera seleccionada por defecto es **Hermès – Faubourg Party (2025)**.
4. Reinicia el servicio complementario del iPhone. La forma más sencilla para la mayoría es reiniciar el iPhone, desbloquearlo y abrir la app **Watch** una vez. Si tienes un Mac conectado al iPhone, puedes ejecutar `scripts/reload_nanotimekitcompaniond.sh <iPhone-UDID>` desde el repositorio.
5. Mantén el reloj cerca del iPhone desbloqueado y despiértalo. El reloj debería cambiar a **Hermès – Faubourg Party (2025)**. Si no cambia, abre la app Watch en el iPhone unos segundos y vuelve a despertar el reloj.
6. Si la esfera del reloj se bloquea o se ve negra, abre la app **Watch** en el iPhone y elige otra esfera en **My Faces** / Face Gallery. También puedes eliminar las entradas de Hermès desde la galería de esferas.

### 4. Deshaz los cambios de sincronización de esferas

1. Abre **HermesEnabler** en el iPhone y pulsa **Remove Hermès Faces**.
2. Reinicia el iPhone y abre la app **Watch** una vez (o ejecuta `scripts/reload_nanotimekitcompaniond.sh <iPhone-UDID>` en un Mac).
3. Si el reloj sigue mostrando una esfera de Hermès, elige otra esfera en la app Apple Watch.

## Guía (watchOS 27.0~27.3 beta 1)

Activa las esferas Hermès directamente en el Apple Watch. Consulta la versión de watchOS en **Ajustes → General → Información**.

### 1. Qué necesitas

- Un Apple Watch y un iPhone enlazados.
- Un Mac o PC con Windows con conexión a internet, un cable USB para el iPhone y tu Apple ID.
- El archivo IPA de [Releases](https://github.com/pookjw/HermesEnabler/releases).

### 2. Instala la app desde Releases

**En Mac (Sideloadly):**

1. Instala [Sideloadly](https://sideloadly.io) y conecta el iPhone con un cable.
2. Arrastra el IPA descargado a Sideloadly, introduce tu Apple ID, desactiva **Use automatic bundle ID**, define un Bundle Identifier fijo (por ejemplo `com.yourname.HermesEnabler`) e inicia la firma.
3. En el iPhone, abre **Ajustes → General → VPN y gestión de dispositivos**, confía en el certificado de desarrollador, activa **Ajustes → Privacidad y seguridad → Modo desarrollador** y reinicia el iPhone.
4. Abre la app **Watch** en el iPhone, ve a **Mi Watch → Apps** e instala **HermesEnabler2** en el reloj.
5. En el reloj, abre **Ajustes → Privacidad y seguridad → Modo desarrollador**, actívalo, reinicia y confirma.

**En Windows (WatchBridge):**

1. Instala **Apple Mobile Device Service** (con [iTunes](https://www.apple.com/itunes/) o la app **Apple Devices** de Microsoft Store).
2. Descarga y extrae `watchbridge-windows.zip` desde [WatchBridge Releases](https://github.com/AdminZachary/iloader-for-windows/releases/latest) y ejecuta `WatchBridge.exe`. Conecta el iPhone emparejado por USB y selecciónalo.
3. Empareja el reloj, confirma el aviso de confianza, solicita el interruptor **Developer Mode** y en el reloj abre **Ajustes → Privacidad y seguridad → Modo desarrollador**, actívalo, reinicia y confirma. Vuelve a WatchBridge y pulsa **Check again**.
4. Inicia sesión con tu Apple ID, selecciona el IPA de HermesEnabler2 y completa la firma e instalación. WatchBridge instala primero la app del iPhone y después la app del reloj. Abre **HermesEnabler2** en el reloj.

Si prefieres compilar desde el código con Xcode: abre [HermesEnabler2.xcodeproj](HermesEnabler2.xcodeproj), selecciona tu Apple Watch, pulsa **Run** y sigue los pasos en pantalla en el reloj. Mantén el mismo Bundle Identifier y Apple ID en futuras actualizaciones para conservar la copia de seguridad.

### 3. Usa HermesEnabler2 en el reloj

1. Abre **HermesEnabler2** en el reloj. La primera pantalla pide crear una copia de seguridad inicial de MobileGestalt; pulsa **Create Initial Backup**. Guarda esa copia en un lugar seguro.
2. Abre **Watch Faces**, activa las opciones de Hermès / esferas que quieras y confirma los avisos. Al terminar, la app puede pedirte reiniciar el reloj o Carousel.
3. Si una esfera no aparece de inmediato, reinicia el reloj y revisa de nuevo la galería de esferas.

> Antes de eliminar la app, restaura siempre tu copia de seguridad de MobileGestalt mediante la app HermesEnabler2. (**MG Backups**)

## Créditos

- [Gester](https://github.com/sasobhabha/Gester)
- [hotd0g](https://github.com/lostfnm/hotd0g)
- [worse_query](https://github.com/forcequitOS/worse_query)
