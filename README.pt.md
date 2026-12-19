# HermesEnabler 2

[English](README.md) · [Tiếng Việt](README.vi.md) · [한국어](README.ko.md) · [简体中文](README.zh-CN.md) · [繁體中文](README.zh-TW.md) · [日本語](README.ja.md) · [Español](README.es.md) · [Français](README.fr.md) · [Deutsch](README.de.md) · [Português](README.pt.md)

![](image.png)

O HermesEnabler é compatível apenas com **watchOS 27.0 a 27.3 beta 1** no Apple Watch e **iOS 17.0 a 27.3 e iOS 27.4 beta 1** no iPhone. Se nenhum dos aparelhos tiver uma versão compatível, experimente o [Clocky](https://github.com/pookjw/Clocky).

## Guia (dispositivos iOS [compatíveis com hotd0g](https://github.com/lostfnm/hotd0g)) - Experimental

Se o Apple Watch pedir para continuar no iPhone, siga este guia para sincronizar os mostradores Hermès. Esse recurso é experimental.

**Versões compatíveis do iOS:** iOS 17.0–27.3, iOS 27.4 beta 1

**Limites importantes:** esta rota atualmente visa o caminho de sincronização de mostradores do watchOS 27.3 final (24S310). No 24S310, apenas o mostrador **Hermès – Faubourg Party (2025)** foi relatado como exibindo corretamente. O mostrador 2026 causa falha no `ClockFace`, os cinco mostradores antigos do pacote Hermès aparecem pretos e também foi observada uma falha ao selecionar o mostrador 2025 no watchOS 27.3 beta 1 (24S5284h) durante os testes. Este modo não tem interface de backup do MobileGestalt. Use apenas em um Watch que você consiga recuperar.

### 1. O que você precisa

- Um Apple Watch e um iPhone emparelhados.
- **iCloud Drive** ativado no iPhone. Abra **Ajustes → [seu nome] → iCloud → iCloud Drive** (ou os ajustes do app Arquivos em iOS mais recentes), ative e abra o app **Arquivos** uma vez.
- Um Mac ou PC Windows com acesso à internet, um cabo USB para o iPhone e seu Apple ID.

### 2. Instale o HermesEnabler no iPhone e no Watch

1. Baixe o IPA em [Releases](https://github.com/pookjw/HermesEnabler/releases).
2. Instale com o Sideloadly no macOS ou o WatchBridge no Windows:
   - **macOS:** instale o [Sideloadly](https://sideloadly.io), conecte o iPhone, arraste o IPA, insira seu Apple ID, desative **Use automatic bundle ID**, defina um Bundle Identifier fixo e assine.
   - **Windows:** instale o **Apple Mobile Device Service**, conecte o iPhone pareado, baixe e execute o [WatchBridge](https://github.com/AdminZachary/iloader-for-windows/releases/latest), pareie o Watch, solicite **Developer Mode**, entre com seu Apple ID, selecione o IPA e instale.
3. No iPhone, confie no certificado de desenvolvedor em **Ajustes → Geral → VPN e Gerenciamento de Dispositivos**, ative **Ajustes → Privacidade e Segurança → Modo de Desenvolvedor** e reinicie o iPhone.
4. Abra o app **Watch** no iPhone, vá em **Meu Watch → Apps** e instale o **HermesEnabler2** no Watch.
5. No Watch, abra **Ajustes → Privacidade e Segurança → Modo de Desenvolvedor**, ative-o, reinicie e confirme.

Se compilar com o Xcode: abra o [HermesEnabler2.xcodeproj](HermesEnabler2.xcodeproj), selecione seu Apple Watch, clique em **Run** e siga as etapas no Watch. Mantenha o mesmo Bundle Identifier e Apple ID nas atualizações.

### 3. Ative os mostradores com o HermesEnabler no iPhone

1. Mantenha o Watch pareado perto do iPhone, desbloqueado, e abra o **HermesEnabler** no iPhone.
2. Aguarde o app do iPhone mostrar **Checking if this iPhone can sync watch faces…**. Se mostrar **Ready to Sync**, continue. Se mostrar **Sync Unavailable**, esta rota não pode ser usada neste iPhone; reinicie o iPhone e tente novamente, ou use o [Clocky](https://github.com/pookjw/Clocky).
3. Toque em **Add Hermès Faces** e leia o alerta. O app adiciona as duas entradas Hermès ao armazenamento de mostradores do iPhone e enfileira as mensagens de sincronização; o mostrador selecionado por padrão é **Hermès – Faubourg Party (2025)**.
4. Reinicie o serviço complementar do iPhone. Para a maioria dos usuários, o mais fácil é reiniciar o iPhone, desbloqueá-lo e abrir o app **Watch** uma vez. Se tiver um Mac conectado ao iPhone, você também pode executar `scripts/reload_nanotimekitcompaniond.sh <iPhone-UDID>` no repositório.
5. Mantenha o Watch perto do iPhone desbloqueado e desperte-o. O Watch deve mudar para **Hermès – Faubourg Party (2025)**. Se não mudar, abra o app Watch no iPhone por alguns segundos e desperte o Watch novamente.
6. Se o mostrador do Watch travar ou ficar preto, abra o app **Watch** no iPhone e escolha outro mostrador em **My Faces** / Face Gallery. Você também pode remover as entradas Hermès da galeria de mostradores por lá.

### 4. Desfaça as alterações de sincronização de mostradores

1. Abra o **HermesEnabler** no iPhone e toque em **Remove Hermès Faces**.
2. Reinicie o iPhone e abra o app **Watch** uma vez (ou execute `scripts/reload_nanotimekitcompaniond.sh <iPhone-UDID>` em um Mac).
3. Se o Watch ainda mostrar um mostrador Hermès, escolha outro mostrador no app Apple Watch.

## Guia (watchOS 27.0~27.3 beta 1)

Ative os mostradores Hermès diretamente no Apple Watch. Confira a versão do watchOS em **Ajustes → Geral → Sobre**.

### 1. O que você precisa

- Um Apple Watch e um iPhone emparelhados.
- Um Mac ou PC Windows com acesso à internet, um cabo USB para o iPhone e seu Apple ID.
- O arquivo IPA obtido em [Releases](https://github.com/pookjw/HermesEnabler/releases).

### 2. Instale o app a partir de Releases

**No Mac (Sideloadly):**

1. Instale o [Sideloadly](https://sideloadly.io) e conecte o iPhone com um cabo.
2. Arraste o IPA baixado para o Sideloadly, insira seu Apple ID, desative **Use automatic bundle ID**, defina um Bundle Identifier fixo (por exemplo `com.yourname.HermesEnabler`) e inicie a assinatura.
3. No iPhone, abra **Ajustes → Geral → VPN e Gerenciamento de Dispositivos**, confie no certificado de desenvolvedor, ative **Ajustes → Privacidade e Segurança → Modo de Desenvolvedor** e reinicie o iPhone.
4. Abra o app **Watch** no iPhone, vá em **Meu Watch → Apps** e instale o **HermesEnabler2** no Watch.
5. No Watch, abra **Ajustes → Privacidade e Segurança → Modo de Desenvolvedor**, ative-o, reinicie e confirme.

**No Windows (WatchBridge):**

1. Instale o **Apple Mobile Device Service** (com o [iTunes](https://www.apple.com/itunes/) ou o app **Apple Devices** da Microsoft Store).
2. Baixe e extraia o `watchbridge-windows.zip` em [WatchBridge Releases](https://github.com/AdminZachary/iloader-for-windows/releases/latest) e execute `WatchBridge.exe`. Conecte o iPhone pareado via USB e selecione-o.
3. Pareie o Watch, confirme o aviso de confiança, solicite a chave **Developer Mode** e, no Watch, abra **Ajustes → Privacidade e Segurança → Modo de Desenvolvedor**, ative-o, reinicie e confirme. Volte ao WatchBridge e clique em **Check again**.
4. Entre com seu Apple ID, selecione o IPA do HermesEnabler2 e conclua a assinatura e instalação. O WatchBridge instala primeiro o app do iPhone e depois o app do Watch. Depois, abra o **HermesEnabler2** no Watch.

Se preferir compilar o código com o Xcode: abra o [HermesEnabler2.xcodeproj](HermesEnabler2.xcodeproj), selecione seu Apple Watch, clique em **Run** e siga as etapas na tela do Watch. Mantenha o mesmo Bundle Identifier e Apple ID nas atualizações para preservar o backup.

### 3. Use o HermesEnabler2 no Watch

1. Abra o **HermesEnabler2** no Watch. A primeira tela pede para criar um backup inicial do MobileGestalt; toque em **Create Initial Backup**. Guarde esse backup em local seguro.
2. Abra **Watch Faces**, ative as opções Hermès / mostradores desejadas e confirme os avisos. Ao terminar, o app pode pedir para reiniciar o Watch ou o Carousel.
3. Se um mostrador não aparecer imediatamente, reinicie o Watch e verifique a galeria de mostradores novamente.

> Antes de excluir o app, sempre restaure seu backup do MobileGestalt pelo app HermesEnabler2. (**MG Backups**)

## Créditos

- [Gester](https://github.com/sasobhabha/Gester)
- [hotd0g](https://github.com/lostfnm/hotd0g)
- [worse_query](https://github.com/forcequitOS/worse_query)
