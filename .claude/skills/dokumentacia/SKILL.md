---
name: dokumentacia
description: Tvorba odovzdávanej dokumentácie a podkladov – GDD, ADD, TDD podľa šablón predmetu, prezentácia (~20 snímok), scenár traileru a splash screen. Použi pri „napíš GDD“, „dopln TDD“, „priprav prezentáciu“.
---

# Dokumentácia na odovzdanie

Šablóny od vyučujúceho sú v `docs/odovzdanie/sablony/`:

| Dokument | Šablóna | Obsah |
|---|---|---|
| **GDD** – Game Design Document | `GDD template.docx` | prehľad (názov, predmet, kompetencie, cieľová skupina, žáner, platformy, zdôvodnenie), vývojársky tím a pozície, časový rozsah, herné mechaniky, príbeh, úrovne/misie |
| **ADD** – Art Design Document | `ADD template.docx` | charakteristika hry, vizuálne spracovanie a inšpirácia, UI a HUD, návrh postáv (robot, astronaut, raketa), logo, fonty |
| **TDD** – Technical Design Document | `TDD_template.docx` | platforma, ovládanie, natívne rozlíšenie, HW požiadavky, nástroje (Godot, grafika, komunikácia, plánovanie, verzovanie, zvuk, video), plán vývoja s dátumami |

## Postup

1. Drž sa **štruktúry a nadpisov šablóny** – vyučujúci ju bude porovnávať.
   Šablónu otvor (docx) a vyplň ju, nevymýšľaj inú štruktúru.
2. Fakty ber z repozitára, nie z hlavy:
   - koncept a pravidlá: `CLAUDE.md`, `README.md`
   - obrazovky a navigácia: `docs/game_design/navrh-obrazoviek.md` + wireframy
   - priebeh vývoja a dátumy: `docs/vyvoj/dennik-vyvoja.md`, `git log`
   - technika: `game/project.godot` (Godot 4.5, GL Compatibility, 1280×720), `game/README.md`
   - fonty: `game/assets/fonts/` (Inter)
3. Čo v repozitári nie je (mená členov tímu a ich pozície, odpracované hodiny,
   termíny, použité nástroje na grafiku/zvuk/video), **vypýtaj si od používateľa**.
   Do dokumentu daj viditeľné `[DOPLNIŤ: …]`, nevymýšľaj.
4. Zásady hry (bez testu a známok, priebežné kvízy s vysvetlením) musia byť
   v GDD výslovne uvedené.
5. Hotové dokumenty ukladaj do `docs/odovzdanie/` ako `GDD_Maly_astronom.docx` atď.

## Ďalšie podklady na odovzdanie

- **Prezentácia** (~20 snímok): čo, pre koho, v akom predmete; cieľ; tím a pozície;
  výber nástrojov; implementácia; sprity a prostredie; ukážky z hry; ďalší vývoj.
- **Trailer** 2,5–3 min: z videa musí byť jasné, o čom hra je a pre koho –
  priprav scenár po záberoch (čas, čo vidno, text/titulok).
- **Splash screen** 1920×1080.
- Celá hra: export **WebGL** a/alebo **Windows .exe**; zdrojáky vo verejnom repe.
