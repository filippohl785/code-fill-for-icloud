<p align="center"><img src="docs/icon.png" width="128" alt="Ikona Code Fill for iCloud"></p>

# Code Fill for iCloud

**Už žádné přepisování kódu Hesel na iCloudu ve Firefoxu.**

Když ve Firefoxu poprvé v session použiješ rozšíření
Hesla na iCloudu, chce 6místný
ověřovací kód. macOS ho ukáže na samostatné kartičce „Enable Password AutoFill for Firefox“.
Code Fill kód z kartičky přečte a sám ho napíše do popupu rozšíření.

*English: [README.md](README.md)*

- **Automaticky.** Kartička se objeví a kód je vyplněný. Ruční záloha: **⌃⌥⌘C**.
- **Soukromě.** Všechno zůstává na tvém Macu: žádná síť, žádné screenshoty, žádné OCR. Nečte nic
  jiného než kartičku a do logu kódy nezapisuje.
- **Nenáročně.** Nic se v něm neopakuje ve smyčce, jen reaguje na systémové události. V klidu
  bere 0 % CPU a zhruba 9 MB paměti.
- **Jedno oprávnění.** Potřebuje jen Zpřístupnění, aby mohl přečíst kartičku a napsat číslice.
- Rozhraní česky a anglicky. macOS 13 a novější, Apple Silicon i Intel.

## Instalace

1. Z [Releases](https://github.com/filippohl785/code-fill-for-icloud/releases/latest) stáhni
   nejnovější **Code-Fill-for-iCloud-….zip** a otevři ho.
2. Přesuň **Code Fill for iCloud.app** do složky **Aplikace**.
3. Otevři Code Fill. macOS napíše, že nemůže ověřit vývojáře. Je to proto, že Code Fill je
   zdarma, bez placeného certifikátu od Applu. Klikni na **Hotovo**.
4. Otevři **Nastavení systému → Soukromí a zabezpečení**, sjeď dolů a u Code Fill klikni na
   **Přesto otevřít**. Pak to potvrď.
5. V okně Code Fill klikni na **Otevřít nastavení Zpřístupnění** a zapni **Code Fill for iCloud**.

Code Fill pak najdeš v menu baru (ikona mraku) a spouští se po přihlášení. To můžeš v jeho menu
vypnout.

> **Aktualizace:** ukonči Code Fill z menu, nahraď aplikaci a znovu ji otevři. macOS bere každé
> sestavení jako novou aplikaci, takže je potřeba znovu povolit Zpřístupnění: odeber Code Fill
> tlačítkem **−** a přidej ho přes **+**.

## Použití

Klikni ve Firefoxu do přihlašovacího pole. Když se objeví popup rozšíření a kartička s kódem,
Code Fill během zlomku sekundy napíše kód do popupu. Kdyby to někdy nezabralo, zmáčkni **⌃⌥⌘C**.

Ikona v menu baru ukazuje stav a poslední výsledek. Z menu můžeš automatiku pozastavit, zapnout
nebo vypnout spouštění po přihlášení a otevřít log.

## Sestavení ze zdrojového kódu

Potřebuješ Xcode Command Line Tools (`xcode-select --install`). Placený účet není potřeba.

```
git clone https://github.com/filippohl785/code-fill-for-icloud.git
cd code-fill-for-icloud
./build.sh --install
```

Aplikaci, kterou si sestavíš sám, macOS neblokuje, takže krok „Přesto otevřít“ odpadá.

## Řešení potíží

- **Log** otevřeš z menu přes **Zobrazit log**, nebo ho najdeš v `~/Library/Logs/CodeFill.log`.
- **Zpřístupnění je zapnuté, ale Code Fill hlásí, že chybí:** položka patří ke starší verzi.
  Odeber ji tlačítkem **−** a přidej Code Fill znovu.
- Diagnostiku (`--find`, `--dump`) a podrobnosti o fungování najdeš v anglickém
  [README](README.md).

## Podobné projekty

Používáš místo Firefoxu Chrome nebo jiný prohlížeč na Chromiu? Podívej se na
[CodeFiller](https://github.com/EthanPany/codefiller). Je to samostatný projekt, který dělá totéž
pro prohlížeče na Chromiu pomocí snímání obrazovky a OCR.

## Licence

[MIT](LICENSE). Code Fill je nezávislý projekt, není spojený s Applem ani Mozillou. iCloud
a Firefox jsou ochranné známky svých vlastníků.
