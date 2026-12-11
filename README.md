# CodeFill

Malá aplikace pro macOS, která za tebe vyplní ověřovací kód rozšíření
**iCloud Passwords** (Hesla na iCloudu) ve Firefoxu.

Když se ve Firefoxu poprvé v session přihlašuješ, rozšíření chce 6místný kód.
Ten ukazuje nativní kartička „Enable Password AutoFill for Firefox“. CodeFill
kód z kartičky přečte a napíše ho do popupu rozšíření.

- **Bez screenshotů a OCR.** Text se čte přes Accessibility API, stejným
  rozhraním, jakým čte VoiceOver.
- **Jediné oprávnění:** Zpřístupnění, a to pro aplikaci, která neumí nic
  jiného.
- **Bez pollingu.** Reaguje jen na systémové události. V klidu nic nedělá.
- **Všechno běží lokálně.** Žádná síť.

## Jak se spouští

- **Automaticky:** CodeFill sleduje okna procesu, který kartičku ukazuje
  (`AXObserver`). Když se kartička objeví, přečte kód a napíše ho.
- **Ručně:** zkratka ⌃⌥⌘C. Slouží i jako záloha.

Proces kartičky se aplikace naučí při **prvním** použití ⌃⌥⌘C a zapamatuje si
ho. Od té doby funguje sama.

## Instalace

```
./build.sh --install
```

Příkaz aplikaci sestaví, zkopíruje do `~/Applications/CodeFill.app`, přidá do
přihlašovacích položek a spustí. Potom:

1. Nastavení systému → Soukromí a zabezpečení → **Zpřístupnění** → zapni
   **CodeFill**.
2. Jednou vyzkoušej ⌃⌥⌘C. Klikni ve Firefoxu do přihlašovacího pole, počkej
   na popup a kartičku a zmáčkni zkratku.

Po každém novém sestavení je potřeba oprávnění povolit znovu. Aplikace je
podepsaná jen lokálně (ad-hoc) a macOS váže oprávnění na podpis. Kdyby
přepínač u CodeFill v Zpřístupnění byl zapnutý, ale nefungoval, odeber
položku tlačítkem − a přidej ji znovu.

## Pojistky

- Píše jen tehdy, když je vepředu Firefox. Před každou číslicí to kontroluje
  znovu.
- Automaticky píše jen tehdy, když je nejpřednější okno Firefoxu malé
  (popup), ne hlavní okno s webem. Stejný kód nepíše dvakrát do 2 minut.
- Kartička se pozná podle textu: zmiňuje Firefox a slovo jako AutoFill,
  password, hesla nebo kód. Zároveň má nejvýš 60 textů, takže chat, e-mail
  ani web se stejnými slovy kartičku nenahradí.
- Procesy Firefoxu se neprohledávají a jeho zpřístupnění se tím nezapíná.
- Kód se najde jako `123456`, `123 456` i `1 2 3 4 5 6`, i když je rozložený
  do šesti políček.
- Číslice se píšou klávesami numerické klávesnice, takže to funguje
  s jakýmkoliv rozložením klávesnice, i českým.
- Psaní začne až po puštění ⌃, ⌥ a ⌘.

## Ladění

Log (bez kódů): `~/Library/Logs/CodeFill.log`

```
B=~/Applications/CodeFill.app/Contents/MacOS/CodeFill
$B --find      # najde kartičku: kód + proces (Terminál potřebuje Zpřístupnění)
$B --dump      # texty všech oken na obrazovce podle procesů
printf 'Enable Password AutoFill for Firefox\n482 917\n' | $B --match
```

## Odinstalace

```
~/Applications/CodeFill.app/Contents/MacOS/CodeFill --unregister-login
pkill -x CodeFill
rm -rf ~/Applications/CodeFill.app
```

Pak odeber CodeFill ze Zpřístupnění.

## Struktura

```
src/main.swift   celá aplikace
Info.plist       bundle bez ikony v Docku (LSUIElement)
build.sh         sestavení, ad-hoc podpis, instalace
```
