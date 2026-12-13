# Tím: kto čo robí a ako to ukázať

## Rozdelenie projektu

Projekt je rozdelený tak, aby si programátor a grafik nezasahovali do súborov.

| Rola | Vlastní priečinky | Typická práca |
|---|---|---|
| **Programátor** | `scripts/`, `main.tscn`, `project.godot`, `tools/` | stavy hry, ovládanie, ukladanie, nové mechaniky |
| **Grafik** | `visuals/`, `assets/art/`, vzhľadové časti `data/bodies.json`, farby v `scripts/ui.gd` | 3D modely, textúry, ilustrácie, odznaky, farby |
| **Obsah** (môže byť ktokoľvek) | `data/*.json` | texty, otázky, overenie faktov |

Most medzi nimi sú dva malé skripty: `scripts/models.gd` (hra si „objedná“
model, grafik určuje, ako vyzerá) a `scripts/art.gd` (hra hľadá obrázok podľa
mena). Grafik preto mení vzhľad bez zásahu do logiky a programátor mení
logiku bez toho, aby rozbil grafiku.

## Git: aby bolo vidno, kto čo spravil

1. Každý commituje **pod vlastným menom** zo svojho počítača:

       git config user.name "Meno Priezvisko"
       git config user.email "meno@skola.sk"

2. Správy commitov začínajte značkou roly:

       [KOD]  raketa spomalí pri planéte
       [GFX]  nový model rakety s oknami
       [DATA] opravená otázka o Venuši
       [DOC]  doplnený návod pre grafika

3. Jeden commit = jedna vec jednej roly. Nemiešajte v jednom commite
   `scripts/` a `visuals/`.
4. Prvý commit nech je východiskový stav projektu so správou napr.
   `Východiskový projekt (základ vygenerovaný s pomocou AI)`. Všetko po ňom je
   viditeľne vaša práca.
5. Prehľad pre učiteľa:

       git shortlog -sn                       # počet commitov podľa autora
       git log --author="Meno" --oneline      # čo robil konkrétny človek
       git log --oneline -- visuals assets/art   # história grafiky
       git log --oneline -- scripts              # história kódu

Do repozitára patria aj súbory `*.import` (Godot ich potrebuje), nepatrí tam
priečinok `.godot/` – je v `.gitignore`.

## Ďalšie dôkazy práce

- **Obrazovka Autori v hre** – mená a úlohy z `data/credits.json` a počítadlo
  dodanej grafiky.
- **`python3 tools/check_art.py`** – zoznam všetkých 85 miest pre grafiku
  s označením, čo je hotové. Výpis pred a po je dobrý do dokumentácie.
- **Snímky „pred a po“** – núdzová grafika z kódu vs. vlastná.
- **Denník práce** – tabuľka nižšie.

| Dátum | Kto | Rola | Čo som urobil(a) | Súbory |
|---|---|---|---|---|
| | | | | |

## Poctivo o AI

Základ kódu a textov vznikol s pomocou AI asistenta. Je to uvedené na
obrazovke Autori (`data/credits.json`, časť `tools`). Zistite si, čo k tomu
vyžaduje vaša škola, a v dokumentácii jasne oddeľte východiskový stav od
vlastných úprav – práve na to slúži prvý commit.

## Námety na vlastnú prácu

**Programátor** (od ľahších po ťažšie):
1. Zmeniť rýchlosť rakety a dosah mapy – `SHIP_SPEED`, `MAP_LIMIT` v `solar_system.gd`.
2. Zmeniť veľkosť gule a rýchlosť chôdze – `RADIUS`, `WALK_SPEED` v `surface.gd`.
3. Počítadlo krokov alebo prejdenej vzdialenosti na povrchu.
4. Zbieranie vzoriek hornín na povrchu (Could-have: rover na Marse).
5. Eliptické obežné dráhy v `_place()` v `solar_system.gd` (Should-have).
6. Nový pokus podľa vzoru `phases.gd` (napr. chvost kométy).

**Grafik:** postup je v `GRAFIKA.md`.
