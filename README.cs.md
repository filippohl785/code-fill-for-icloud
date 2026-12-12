<p align="center"><img src="docs/icon.png" width="128" alt="Ikona Code Fill for iCloud"></p>

<h1 align="center">Code Fill for iCloud</h1>

<p align="center"><b>Už žádné přepisování kódu Hesel na iCloudu ve Firefoxu.</b><br>
Malá soukromá aplikace do menu baru na macOS, která 6místný ověřovací kód vyplní za tebe.</p>

<p align="center"><i>English: <a href="README.md">README.md</a></i></p>

---

Když ve Firefoxu poprvé v session použiješ rozšíření **Hesla na iCloudu**, zamkne se a chce
6místný kód. macOS ho ukáže na samostatné kartičce „Enable Password AutoFill for Firefox“. Po
každém restartu prohlížeče ho přepisuješ ručně.

**Code Fill for iCloud to udělá za tebe.** Jakmile se kartička objeví, kód je během zlomku
sekundy napsaný v popupu rozšíření.

- ⚡ **Automaticky.** Kartička se objeví a kód je vyplněný. Ruční záloha: **⌃⌥⌘C**.
- 🔒 **Soukromě.** Žádná síť, žádné screenshoty, žádná schránka. Čte jen kartičku od Applu a kód
  nikam neukládá ani nezapisuje do logu.
- 🪶 **Nenáročně.** Nic se v něm neopakuje ve smyčce, jen reaguje na systémové události. V klidu
  bere 0 % CPU a zhruba 9 MB paměti.
- 🛡️ **Bezpečně.** Čte jen procesy podepsané Applem, umí napsat jen šest číslic a jen do Firefoxu
  a hardened runtime brání vložení cizího kódu. Viz [SECURITY.md](SECURITY.md) (anglicky).
- 🌍 Rozhraní česky a anglicky. macOS 13 Ventura a novější, Apple Silicon i Intel.

## Instalace

1. Stáhni **Code-Fill-for-iCloud-….zip** z
   [nejnovějšího vydání](https://github.com/filippohl785/code-fill-for-icloud/releases/latest).
2. Otevři ZIP a přetáhni **Code Fill for iCloud.app** do složky **Aplikace**.
3. *(Volitelně)* ověř stažený soubor podle [SECURITY.md](SECURITY.md#verifying-a-download).

## První spuštění

macOS chrání před aplikacemi, které Apple neověřil (nenotarizoval). Code Fill je zdarma
a open source, bez placeného certifikátu od Applu, takže ho **jednou** potvrdíš:

1. Dvakrát klikni na **Code Fill for iCloud**. macOS napíše, že aplikaci nemůže ověřit. Klikni na
   **Hotovo**.
2. Otevři **Nastavení systému → Soukromí a zabezpečení**, sjeď dolů k části *Zabezpečení*
   a u Code Fill for iCloud klikni na **Přesto otevřít**. Potvrď heslem nebo Touch ID.
3. Otevře se **uvítací okno**. Klikni na **Otevřít nastavení Zpřístupnění** a zapni
   **Code Fill for iCloud**.
4. Okno napíše *Oprávnění uděleno* a samo se zavře. Hotovo!

Aplikace pak běží v menu baru jako malá ikona **mraku** a spouští se sama po přihlášení.

> **Proč Zpřístupnění?** Jinak aplikace nemůže přečíst kód z kartičky Applu a napsat ho do jiné
> aplikace. Code Fill ho používá jen k tomu. Viz [Soukromí a bezpečnost](#soukromí-a-bezpečnost).

## Každodenní použití

Nemusíš nic dělat:

1. Ve Firefoxu klikni do přihlašovacího pole. Popup Hesel na iCloudu chce kód a macOS ukáže
   kartičku s kódem.
2. Code Fill kód do popupu napíše sám.

Kdyby se to někdy nestalo (třeba popup ještě nebyl aktivní), zmáčkni při otevřeném popupu
**⌃⌥⌘C** (Control + Option + Command + C).

## Menu

Klikni na ikonu mraku v menu baru:

| Položka | Co dělá |
|---|---|
| Stav | *Připraveno — sleduji pomocníka Hesel* (Firefox běží), *Připraveno — čekám na Firefox*, *Automatické vyplňování pozastaveno* nebo *Chybí oprávnění Zpřístupnění* |
| Naposledy: … | Výsledek posledního pokusu, např. *Kód vyplněn (10:42)* |
| Povolit Zpřístupnění… | Jen když oprávnění chybí. Požádá o něj a otevře Nastavení systému. |
| Vyplňovat kód automaticky | Zapne nebo vypne automatiku. Zkratka funguje dál. |
| Ruční vyplnění: ⌃⌥⌘C | Připomínka zkratky |
| Spouštět po přihlášení | Spouštění po přihlášení (ve výchozím stavu zapnuto) |
| Jak to funguje… | Znovu otevře uvítací okno |
| Zobrazit log | Otevře log (nikdy neobsahuje kódy) |
| Projekt na GitHubu | Otevře tuto stránku |
| Ukončit | Ukončí aplikaci |

Varovný trojúhelník místo mraku znamená, že chybí oprávnění Zpřístupnění. Ztlumený mrak znamená,
že je automatické vyplňování pozastavené.

## Aktualizace

1. Ikona v menu baru → **Ukončit Code Fill for iCloud**.
2. Nahraď aplikaci ve složce Aplikace novou verzí a otevři ji. Když se macOS zeptá, znovu potvrď
   **Přesto otevřít**.

To je vše. Každé vydání je podepsané stejným certifikátem projektu, takže macOS **oprávnění
Zpřístupnění při aktualizaci zachová**.

Kdyby se podpis někdy změnil (třeba když přejdeš mezi staženým vydáním a aplikací, kterou si
sestavíš sám), Code Fill starou neplatnou položku oprávnění sám odstraní a zeptá se znovu. V Nastavení
systému ji pak stačí jen **zapnout**.

## Odinstalace

1. Ikona v menu baru → **Ukončit Code Fill for iCloud** a aplikaci smaž.
2. Nastavení systému → Soukromí a zabezpečení → **Zpřístupnění**: odeber položku (−).
3. Nastavení systému → Obecné → **Přihlašovací položky**: pokud tam aplikace zůstala, odeber ji.
4. *(Volitelně)* smaž `~/Library/Logs/CodeFill.log` a spusť
   `defaults delete io.github.filippohl785.CodeFillForICloud`.

## Časté otázky

**Je to od Applu?**
Ne. Je to nezávislý open-source projekt, který funguje *s* Hesly na iCloudu. Není spojený s Applem
ani s Mozillou.

**Funguje to s Chromem, Edgem, Brave nebo Safari?**
Je to pro Firefox (včetně Developer Edition a Nightly). Safari to nepotřebuje. Pro prohlížeče na
Chromiu viz [Podobné projekty](#podobné-projekty).

**Vidí moje hesla?**
Ne. Nikdy nečte Firefox ani rozšíření. Čte jen text ověřovací kartičky od Applu a použije z ní jen
6místné číslo.

**Posílá něco někam?**
Ne. Aplikace nemá žádný síťový kód. Můžeš si to ověřit sám: zhruba 1 000 řádků ve Swiftu ve složce
[`src/`](src).

**Proč macOS píše, že nemůže ověřit vývojáře?**
Notarizace vyžaduje placené členství v Apple Developer Programu. Aplikace je zdarma, proto je
podepsaná vlastním certifikátem projektu, ne certifikátem od Applu.
Každé vydání se ale veřejně sestavuje přes GitHub Actions, takže stažený soubor můžeš
[ověřit](SECURITY.md#verifying-a-download) nebo si aplikaci
[sestavit sám](#sestavení-ze-zdrojového-kódu).

## Řešení potíží

| Problém | Řešení |
|---|---|
| Zpřístupnění je zapnuté, ale aplikace hlásí, že chybí | Položka patří k jinak podepsané kopii aplikace. Odeber ji tlačítkem **−**, pak v menu Code Fill zvol **Povolit Zpřístupnění…** (nebo v jeho okně **Otevřít nastavení Zpřístupnění**) a novou položku zapni. |
| Kód se nevyplnil automaticky | Zmáčkni **⌃⌥⌘C**. Pak se podívej do **Zobrazit log**: řádek `auto: card visible but not filled — …` říká proč. |
| Zkratka jen pípne | Důvod je v logu: Firefox nebyl vepředu, nebo na obrazovce nebyla kartička s kódem. |
| „Nejdřív přesuň Code Fill for iCloud do složky Aplikace“ | Otevřel jsi ho ze Stažených souborů nebo přímo ze ZIPu. Přesuň aplikaci do Aplikací a otevři ji odtud. |
| V menu baru není ikona mraku | Aplikace neběží (otevři ji ze složky Aplikace), nebo je menu bar plný. Zkus skrýt jiné ikony. |

Nevíš si rady? [Založ issue](https://github.com/filippohl785/code-fill-for-icloud/issues/new/choose)
a přilož řádky z logu.

## Soukromí a bezpečnost

- **Čte:** jen okna procesů podepsaných Applem a z nich jen ověřovací kartičku.
- **Píše:** nejvýš šest číslic, a jen když je vepředu Firefox.
- **Ukládá:** pár nastavení a log bez kódů.
- **Nikdy:** síť, screenshoty, schránka, hesla.
- **Chrání:** falešné kartičky z aplikací, které nepodepsal Apple, odmítne a hardened runtime brání
  vložení cizího kódu.

Podrobnosti a soukromé nahlášení zranitelnosti: **[SECURITY.md](SECURITY.md)** (anglicky).

## Sestavení ze zdrojového kódu

Potřebuješ macOS 13+ a Xcode Command Line Tools (`xcode-select --install`). Placený účet není
potřeba.

```
git clone https://github.com/filippohl785/code-fill-for-icloud.git
cd code-fill-for-icloud
./build.sh && scripts/test.sh   # sestavit a spustit testy
./build.sh --install            # sestavit, zkopírovat do ~/Applications a spustit
```

Aplikaci, kterou si sestavíš sám, macOS neblokuje, takže krok **Přesto otevřít** odpadá. Je ale
podepsaná ad-hoc (bez certifikátu projektu), takže se macOS po každém sestavení znovu zeptá na
oprávnění Zpřístupnění.

## Podobné projekty

Používáš místo Firefoxu Chrome nebo jiný prohlížeč na Chromiu? Podívej se na
[CodeFiller](https://github.com/EthanPany/codefiller). Je to samostatný projekt, který dělá totéž
pro prohlížeče na Chromiu pomocí snímání obrazovky a OCR.

## Licence

[MIT](LICENSE). Code Fill for iCloud je nezávislý projekt, není spojený s Apple Inc. ani s Mozillou
a nemá jejich podporu. iCloud je ochranná známka společnosti Apple Inc. registrovaná v USA a dalších
zemích. Firefox je ochranná známka Mozilla Foundation.
