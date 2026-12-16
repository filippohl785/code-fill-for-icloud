<p align="center"><img src="docs/icon.png" width="128" alt="Ikona Code Fill for iCloud"></p>

<h1 align="center">Code Fill for iCloud</h1>

<p align="center"><b>Už žádné přepisování kódu Hesel na iCloudu ve Firefoxu.</b><br>
Malá soukromá aplikace do menu baru na macOS, která 6místný ověřovací kód vyplní za tebe.</p>

<p align="center">
  <a href="https://github.com/filippohl785/code-fill-for-icloud/releases/latest"><img src="docs/download-button-cs.svg" height="56" alt="Stáhnout pro macOS"></a>
</p>

<p align="center">Zdarma a open source · macOS 13 a novější · Apple Silicon i Intel<br>
<i>English: <a href="README.md">README.md</a></i></p>

<p align="center"><img src="docs/demo.webp" width="800" alt="Firefox žádá kód pro Hesla na iCloudu; Code Fill ho napíše za vás"></p>

---

**Chce po tobě Firefox kód Hesel na iCloudu pokaždé znovu?** Když ve Firefoxu poprvé v session
použiješ rozšíření **Hesla na iCloudu**, zamkne se a chce 6místný kód. macOS ho ukáže na samostatné kartičce „Enable Password AutoFill for Firefox“. Po
každém restartu prohlížeče ho přepisuješ ručně.

**Code Fill for iCloud to udělá za tebe.** Jakmile se kartička objeví, kód je během zlomku
sekundy napsaný v popupu rozšíření.

- ⚡ **Automaticky.** Kartička se objeví a kód je vyplněný. Ruční záloha: **⌃⌥⌘C**.
- 🔒 **Soukromě.** Žádné screenshoty, žádná schránka, žádné sledování. Čte jen kartičku od Applu
  a kód nikam neukládá ani nezapisuje do logu. Jediné spojení je denní kontrola aktualizací na
  GitHubu a dá se vypnout.
- 🔄 **Aktualizace jedním klikem.** Když vyjde nová verze, Code Fill ji nabídne a sám ji
  nainstaluje. Předtím ověří, že je podepsaná tímto projektem.
- 🪶 **Nenáročně.** Nic se v něm neopakuje ve smyčce, jen reaguje na systémové události. V klidu
  bere 0 % CPU a zhruba 9 MB paměti.
- 🛡️ **Bezpečně.** Čte jen procesy podepsané Applem, umí napsat jen šest číslic a jen do Firefoxu
  a hardened runtime brání vložení cizího kódu. Viz [SECURITY.md](SECURITY.md) (anglicky).
- 🌍 Rozhraní česky a anglicky. macOS 13 Ventura a novější, Apple Silicon i Intel.

## Instalace

1. Stáhni **Code-Fill-for-iCloud-….dmg** z
   [nejnovějšího vydání](https://github.com/filippohl785/code-fill-for-icloud/releases/latest).
2. Otevři ho. V okně, které se objeví, přetáhni **Code Fill for iCloud** na složku **Aplikace**
   vedle něj.
3. Vysuň disk (tlačítko ⏏ vedle něj v postranním panelu Finderu).
4. *(Volitelně)* ověř stažený soubor podle [SECURITY.md](SECURITY.md#verifying-a-download).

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
3. Jakmile je kód přijatý, ikona mraku v menu baru dostane **fajfku**: Hesla na iCloudu jsou
   odemčená, dokud Firefox neukončíš.

Kdyby se to někdy nestalo (třeba popup ještě nebyl aktivní), zmáčkni při otevřeném popupu
**⌃⌥⌘C** (Control + Option + Command + C).

## Menu

Klikni na ikonu mraku v menu baru:

| Položka | Co dělá |
|---|---|
| Stav | *Odemčeno v tomto spuštění Firefoxu* (kód byl přijatý), *Připraveno — sleduji pomocníka Hesel* (Firefox běží), *Připraveno — čekám na Firefox*, *Automatické vyplňování pozastaveno* nebo *Chybí oprávnění Zpřístupnění* |
| Naposledy: … | Výsledek posledního pokusu, např. *Kód vyplněn (10:42)* |
| Povolit Zpřístupnění… | Jen když oprávnění chybí. Požádá o něj a otevře Nastavení systému. |
| Vyplňovat kód automaticky | Zapne nebo vypne automatiku. Zkratka funguje dál. |
| Ruční vyplnění: ⌃⌥⌘C | Připomínka zkratky |
| Aktualizovat na verzi …… | Jen když je dostupná novější verze. Nainstaluje ji. |
| Spouštět po přihlášení | Spouštění po přihlášení (ve výchozím stavu zapnuto) |
| Zkontrolovat aktualizace… | Hned zkontroluje na GitHubu, jestli je novější verze |
| Kontrolovat aktualizace automaticky | Kontrola jednou denně (ve výchozím stavu zapnuto) |
| Jak to funguje… | Znovu otevře uvítací okno |
| Zobrazit log | Otevře log (nikdy neobsahuje kódy) |
| Projekt na GitHubu | Otevře tuto stránku |
| Ukončit | Ukončí aplikaci |

Varovný trojúhelník místo mraku znamená, že chybí oprávnění Zpřístupnění. Ztlumený mrak znamená,
že je automatické vyplňování pozastavené.

## Aktualizace

Code Fill jednou denně zkontroluje GitHub. Když vyjde nová verze, zeptá se:

- **Aktualizovat** stáhne novou verzi, ověří, že je podepsaná tímto projektem a není poškozená,
  nahradí aplikaci a znovu ji spustí. Nic dalšího nemusíš dělat: žádné otevírání stažených
  souborů, žádné **Přesto otevřít** a oprávnění Zpřístupnění zůstane zapnuté.
- **Později** ti ji připomene v menu: **Aktualizovat na verzi …**.
- **Co je nového** otevře poznámky k vydání.

Kdykoliv můžeš v menu zvolit **Zkontrolovat aktualizace…**, nebo denní kontrolu vypnout. Každé
vydání je podepsané stejným certifikátem projektu, takže macOS **oprávnění Zpřístupnění při
aktualizaci zachová**.

> Verze 1.0.0 aktualizace ještě neumí. Z ní na novější verzi přejdeš tak, že Code Fill ukončíš,
> nainstaluješ novou verzi z DMG jako výše (nahradíš starou aplikaci) a otevřeš ji.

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

**Proč Firefox chce kód Hesel na iCloudu pokaždé?**
Tak funguje rozšíření Hesla na iCloudu od Applu: každá nová session Firefoxu se musí s macOS znovu
spárovat a párování se potvrzuje jednorázovým 6místným kódem. Když tedy rozšíření Hesla na iCloudu
po každém restartu Firefoxu znovu chce ověřovací kód, nic není rozbité. Code Fill na tom nic
nemění, jen kód napíše za tebe.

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
Nic o tobě. Jediné spojení je kontrola aktualizací: jednou denně se zeptá GitHubu na nejnovější
vydání. Je to běžný webový požadavek bez účtu, cookies a osobních údajů. Novou verzi stáhne, jen
když klikneš na **Aktualizovat**. Když vypneš **Kontrolovat aktualizace automaticky**, nespojuje se
nikam. Můžeš si to ověřit sám: zhruba 1 400 řádků ve Swiftu ve složce [`src/`](src).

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
| „Nejdřív přesuň Code Fill for iCloud do složky Aplikace“ | Otevřel jsi ho přímo z disku DMG nebo ze Stažených souborů. Přetáhni ho do Aplikací a otevři odtud. |
| V menu baru není ikona mraku | Aplikace neběží (otevři ji ze složky Aplikace), nebo je menu bar plný. Zkus skrýt jiné ikony. |

Nevíš si rady? [Založ issue](https://github.com/filippohl785/code-fill-for-icloud/issues/new/choose)
a přilož řádky z logu.

## Soukromí a bezpečnost

- **Čte:** jen okna procesů podepsaných Applem a z nich jen ověřovací kartičku.
- **Píše:** nejvýš šest číslic, a jen když je vepředu Firefox.
- **Ukládá:** pár nastavení a log bez kódů.
- **Připojuje se:** jen ke GitHubu kvůli aktualizacím (jednou denně, dá se vypnout).
- **Nikdy:** screenshoty, schránka, hesla, sledování.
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

## Podpora

Code Fill for iCloud je zdarma a dělám ho ve volném čase. Pokud ti šetří psaní:

- ⭐ **Dej repozitáři hvězdičku**, ať ho najde víc lidí.
- **Řekni o něm kamarádům**, kteří používají Hesla na iCloudu ve Firefoxu.
- **Nahlas chybu nebo nápad** v [Issues](https://github.com/filippohl785/code-fill-for-icloud/issues).

<!-- sponsor link -->

## Podobné projekty

Používáš místo Firefoxu Chrome nebo jiný prohlížeč na Chromiu? Podívej se na
[CodeFiller](https://github.com/EthanPany/codefiller). Je to samostatný projekt, který dělá totéž
pro prohlížeče na Chromiu pomocí snímání obrazovky a OCR.

## Licence

[MIT](LICENSE). Code Fill for iCloud je nezávislý projekt, není spojený s Apple Inc. ani s Mozillou
a nemá jejich podporu. iCloud je ochranná známka společnosti Apple Inc. registrovaná v USA a dalších
zemích. Firefox je ochranná známka Mozilla Foundation.
