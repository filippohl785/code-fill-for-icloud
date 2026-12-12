<p align="center"><img src="docs/icon.png" width="128" alt="Ikona CodeFill"></p>

# CodeFill

**Už žádné přepisování kódu Hesel na iCloudu ve Firefoxu.**

Když ve Firefoxu poprvé v session použiješ rozšíření
Hesla na iCloudu, chce 6místný
ověřovací kód. macOS ho ukáže na samostatné kartičce „Enable Password AutoFill for Firefox“.
CodeFill kód z kartičky přečte a sám ho napíše do popupu rozšíření.

*English: [README.md](README.md)*

- **Automaticky.** Kartička se objeví a kód je vyplněný. Ruční záloha: **⌃⌥⌘C**.
- **Soukromě.** Všechno zůstává na tvém Macu: žádná síť, žádné screenshoty, žádné OCR. Nečte nic
  jiného než kartičku a do logu kódy nezapisuje.
- **Nenáročně.** Nic se v něm neopakuje ve smyčce, jen reaguje na systémové události. V klidu
  bere 0 % CPU a zhruba 9 MB paměti.
- **Jedno oprávnění.** Potřebuje jen Zpřístupnění, aby mohl přečíst kartičku a napsat číslice.
- Rozhraní česky a anglicky. macOS 13 a novější, Apple Silicon i Intel.

## Instalace

1. Z [Releases](https://github.com/filippohl785/firefox_password_filler/releases/latest) stáhni
   nejnovější **CodeFill-….zip** a otevři ho.
2. Přesuň **CodeFill.app** do složky **Aplikace**.
3. Otevři CodeFill. macOS napíše, že nemůže ověřit vývojáře. Je to proto, že CodeFill je
   zdarma, bez placeného certifikátu od Applu. Klikni na **Hotovo**.
4. Otevři **Nastavení systému → Soukromí a zabezpečení**, sjeď dolů a u CodeFill klikni na
   **Přesto otevřít**. Pak to potvrď.
5. V okně CodeFill klikni na **Otevřít nastavení Zpřístupnění** a zapni **CodeFill**.

CodeFill pak najdeš v menu baru (ikona mraku) a spouští se po přihlášení. To můžeš v jeho menu
vypnout.

> **Aktualizace:** ukonči CodeFill z menu, nahraď aplikaci a znovu ji otevři. macOS bere každé
> sestavení jako novou aplikaci, takže je potřeba znovu povolit Zpřístupnění: odeber CodeFill
> tlačítkem **−** a přidej ho přes **+**.

## Použití

Klikni ve Firefoxu do přihlašovacího pole. Když se objeví popup rozšíření a kartička s kódem,
CodeFill během zlomku sekundy napíše kód do popupu. Kdyby to někdy nezabralo, zmáčkni **⌃⌥⌘C**.

Ikona v menu baru ukazuje stav a poslední výsledek. Z menu můžeš automatiku pozastavit, zapnout
nebo vypnout spouštění po přihlášení a otevřít log.

## Sestavení ze zdrojového kódu

Potřebuješ Xcode Command Line Tools (`xcode-select --install`). Placený účet není potřeba.

```
git clone https://github.com/filippohl785/firefox_password_filler.git
cd firefox_password_filler
./build.sh --install
```

Aplikaci, kterou si sestavíš sám, macOS neblokuje, takže krok „Přesto otevřít“ odpadá.

## Řešení potíží

- **Log** otevřeš z menu přes **Zobrazit log**, nebo ho najdeš v `~/Library/Logs/CodeFill.log`.
- **Zpřístupnění je zapnuté, ale CodeFill hlásí, že chybí:** položka patří ke starší verzi.
  Odeber ji tlačítkem **−** a přidej CodeFill znovu.
- Diagnostiku (`--find`, `--dump`) a podrobnosti o fungování najdeš v anglickém
  [README](README.md).

## Licence

[MIT](LICENSE). CodeFill je nezávislý projekt, není spojený s Applem ani Mozillou. iCloud
a Firefox jsou ochranné známky svých vlastníků.
