# Malý astronóm

Edukačná 3D hra o Slnečnej sústave pre žiakov ZŠ (cieľový ročník treba ešte
zjednotiť – pozri časť Súlad s výkonovým štandardom ŠPÚ). Hráč riadi raketu
po mape Slnečnej sústavy, s robotom Astro pristáva na planétach a mesiacoch,
chodí po ich povrchu, hľadá sondy, robí pokusy a zbiera odznaky.

Projekt je pre **Godot 4.3 alebo novší** (overený v 4.5). Spustenie: v Godote
**Import** → `project.godot` → **F5**.

Ďalšie dokumenty: **TIM.md** (kto čo robí, Git), **GRAFIKA.md** (zadanie pre grafika).

## Ovládanie

| Kde | Ako |
|---|---|
| Mapa | **Klikni a drž** – raketa letí za kurzorom. Pri planéte alebo sonde sa objaví tlačidlo **Preskúmať** (alebo Enter). Klik na meno planéty = raketa tam doletí sama. **Koliesko myši** alebo tlačidlá + a − mapu priblížia. |
| Obežná dráha planéty | Panel s úlohami vpravo, **Pristáť**, vľavo hore **Odletieť na mapu** (kedykoľvek). |
| Povrch | **W / šípka hore** dopredu, **S** dozadu, **A, D** otáčanie, **medzerník** skok. Klik na objav v paneli = astronaut tam dôjde sám. Vľavo hore **Späť na obežnú dráhu**. |

## Ako to do seba zapadá

    úvod → MAPA (riadenie rakety) → priblíženie k planéte + Preskúmať
         → OBEŽNÁ DRÁHA (úlohy, sonda, pokusy, kvíz) → Pristáť
         → POVRCH (chôdza po guli, majáky s objavmi) → späť na dráhu → späť na mapu

- **Odlet a návrat:** každý objav, sonda, pokus a kvíz sa ukladá hneď po
  splnení (`user://maly_astronom_save.json`). Ukladá sa aj to, pri ktorej
  otázke hráč prerušil kvíz (tlačidlo *Neskôr*) a pri ktorej planéte nechal
  raketu. Po návrate vidí v paneli presne to, čo mu ešte chýba.
- **Povrch je guľa:** gravitácia ťahá do stredu, „hore“ je vždy od stredu.
  Kto ide stále rovno, obíde svet a vráti sa k rakete; na odvrátenej strane
  je noc. Výška skoku závisí od skutočnej gravitácie telesa.
- **Plynné obry nemajú povrch**, preto sa pri nich pristáva na mesiaci
  (Jupiter → Európa, Saturn → Titan, Urán → Titania, Neptún → Triton).
  Pri Zemi sa pristáva na Mesiaci. Na Slnku sa nepristáva.

## Súlad s výkonovým štandardom ŠPÚ (verzia 0.3)

Verzia 0.3 dopĺňa obsah podľa výťahu výkonového štandardu ŠPÚ (8 oblastí).

| Oblasť ŠPÚ | Čo hra pridáva | Kde |
|---|---|---|
| Pohyb planét | pokus Pohyb planét: konjunkcia, opozícia, elongácia, retrográdny pohyb Marsu | Mars, `scripts/planet_motion.gd` |
| Pozorovanie planét | objavy a otázky: prečo Merkúr a Venušu nevidno o polnoci | Merkúr, Venuša (objav 4) |
| Fázy Venuše | pokus Fázy Venuše (fáza, veľkosť, najväčšia elongácia) | Venuša, `scripts/venus_phases.gd` |
| Obežné dráhy | mapa kreslí skutočné elipsy (`ecc`, `peri` v `bodies.json`) a pohyb podľa 2. Keplerovho zákona; pokus Elipsa a kométa (ohniská, veľká poloos, perihélium, afélium) | mapa, Slnko, `scripts/orbits.gd` |
| Jupiter a mesiace | objav a pokus Rømer a rýchlosť svetla | Jupiter, `scripts/romer.gd` |
| Kométy | kométa obieha na mape, chvost mieri od Slnka; v pokuse Elipsa a kométa sa mení rýchlosť a dĺžka chvosta | mapa, Slnko |
| Malé telesá | objavy a otázky: meteor a meteorit, planétka a planéta | Zem, Mars (objav 4) |
| Samostatné poznávanie | zatiaľ len podklady v denníku (projektový list nie je) | – |

Nové pokusy stavajú na spoločnom základe `scripts/experiment.gd`; texty sú
v `data/texts.json` (kľúče `vp_`, `orb_`, `mot_`, `rom_`). Výstrednosti dráh
sú skutočné, takže okrem Merkúra je rozdiel od kružnice na mape malý.

## Body, hodnosti a vzorky

- **Body** sa pripisujú za všetko, čo hráč splní: objav 50, sonda 80, pokus 100,
  kvíz 150, súhvezdie 60, vzorka horniny 20, cesta na opačnú stranu gule 100,
  záverečná misia 300. Tabuľka je v `scripts/game.gd` (`POINTS`).
- **Hodnosti** (Nováčik → Kadet → Pilot → Prieskumník → Kapitán → Hviezdny
  astronóm) sa získavajú podľa podielu z najvyššieho možného počtu bodov
  (`RANK_STEPS`). Mená sú v `data/texts.json` (`rank_0` až `rank_5`).
- Body sa počítajú z uloženého postupu, takže fungujú aj so starším uložením.
- **Vzorky hornín:** na každom povrchu je 6 svietiacich kryštálov. Stačí k nim
  dôjsť. Farbu určuje `"sample_color"` v časti `surface` v `data/bodies.json`.
- **Radar** vpravo dole na povrchu ukazuje objavy, vzorky a raketu.
- Väčšie kamene sa už nedajú prejsť – treba ich obísť alebo preskočiť.

## Stav podľa MoSCoW

| Požiadavka | Stav |
|---|---|
| **Must:** interaktívna mapa so Slnkom a 8 planétami | hotovo |
| **Must:** výber planéty a cestovanie loďou | hotovo (riadenie rakety) |
| **Must:** základné informácie o planétach | hotovo (27 objavov, štatistiky) |
| **Must:** robot ako sprievodca a zdroj nápovedy | hotovo (v hre sa volá Astro) |
| **Must:** vesmírny denník | hotovo |
| **Must:** skutočné sondy a ich misie | hotovo (9, na mape aj pri planétach) |
| **Must:** interaktívne úlohy a priebežné kvízy s vysvetlením | hotovo |
| **Must:** rotujúci elipsoid, nie plochá doska | hotovo (chôdza po guli, deň/noc, sploštenie Jupitera a Saturna) |
| **Must:** porovnanie planét podľa veľkosti, vzdialenosti, vlastností | hotovo (tlačidlo Porovnanie) |
| Should: porovnanie prstencov Saturna a Uránu | čiastočne (objavy + 3D) |
| Should: slovenskí vedci a kozmonauti po splnení úloh | hotovo (Slovenský kútik) |
| Should: prvé prelety a pristátia | čiastočne (karty sond) |
| Should: mesiace Jupitera a Galileo | čiastočne (objav + pristátie na Európe) |
| Should: eliptické dráhy, historické predstavy, skutočné fotografie | eliptické dráhy hotovo (0.3), ostatné nie je |
| Could: rakety podľa slovenských horolezcov | hotovo |
| Could: odznaky, zvukové efekty | hotovo (hovorený komentár nie) |
| Could: rover na Marse, kométa, meteory, časová os | kométa a meteory hotovo (0.3), vzorky hornín (0.3), ostatné nie je |
| Won't: záverečný test a známkovanie, multiplayer, fyzikálna simulácia | zámerne nie je |

## Kde sa čo upravuje

| Chcem zmeniť… | Súbor | Kto |
|---|---|---|
| texty, objavy, otázky kvízov, sondy | `data/bodies.json`, `data/texts.json` | obsah |
| karty Slovenského kútika, súhvezdia, odznaky, rakety | `data/*.json` | obsah |
| mená autorov na obrazovke Autori | `data/credits.json` | všetci |
| 3D modely rakety, astronauta, Astra, sondy | `visuals/*.tscn` | grafik |
| textúry, ilustrácie, odznaky, logo | `assets/art/` | grafik |
| farby planét, povrchov a oblohy, prstence | `data/bodies.json` (`texture`, `rings`, `surface`) | grafik |
| farby rozhrania | `scripts/ui.gd` (konštanty hore) | grafik |
| správanie hry | `scripts/*.gd` | programátor |

Po úprave dát spusti `python3 tools/check_content.py` (nájde preklepy
a chýbajúce texty). Prehľad dodanej grafiky: `python3 tools/check_art.py`.

### Príklad: nová otázka do kvízu (`data/bodies.json`)

    { "q": "Koľko mesiacov má Mars?",
      "options": ["Žiadny", "Dva", "Desať"],
      "correct": 1,
      "hint": "Volajú sa Phobos a Deimos.",
      "explain": "Mars má dva malé mesiace." }

`correct` je poradie správnej odpovede od nuly. Odpovede sa samy premiešajú.

## Skripty

| Súbor | Úloha |
|---|---|
| `scripts/game.gd` | autoload `Game`: dáta, postup, ukladanie, odznaky, zvuk |
| `scripts/main.gd` | stavy hry a prechody, mapa, panel planéty, okná |
| `scripts/solar_system.gd` | 3D mapa, kamera, riadenie rakety (`steering`, `autopilot`, signál `near_changed`) |
| `scripts/surface.gd` | chôdza po guľovom povrchu, majáky (signály `landed`, `fact_reached`) |
| `scripts/models.gd`, `scripts/art.gd` | most medzi logikou a grafikou |
| `scripts/experiment.gd`, `venus_phases.gd`, `orbits.gd`, `planet_motion.gd`, `romer.gd` | 2D pokusy podľa výkonového štandardu ŠPÚ |
| `scripts/scorebar.gd`, `scripts/radar.gd` | ukazovateľ bodov a hodnosti, radar na povrchu |
| `scripts/fx.gd` | efekty: žiara atmosféry a Slnka, oblaky, prstence, hviezdne pozadie |
| `scripts/quiz.gd`, `card.gd`, `journal.gd`, `compare.gd`, `credits.gd`, `title.gd`, `settings.gd`, `finale.gd` | okná |
| `scripts/daynight.gd`, `phases.gd`, `sky.gd` | pokusy a súhvezdia |
| `scripts/ui.gd`, `astro.gd`, `speech.gd`, `badge_icon.gd` | vzhľad rozhrania |

## Dobré vedieť

- Veľkosti a vzdialenosti na mape nie sú v mierke; skutočné pomery ukazuje
  obrazovka Porovnanie.
- Povrchy sú malé gule (polomer 16 jednotiek), aby bolo zakrivenie vidno.
  Majú krátery a kopce (`ground_h()` v `surface.gd`), okolie rakety je rovné.
- Nastavenia (zvuk, celá obrazovka, vymazanie postupu) sú na úvodnej obrazovke. F11 prepína celú obrazovku.
- Písmo Inter: SIL Open Font License (`assets/fonts/LICENSE-Inter.txt`).
