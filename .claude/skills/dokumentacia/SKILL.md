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
   - herný priebeh, ovládanie, súlad so ŠPÚ, MoSCoW, body a hodnosti:
     `game/README.md`
   - obrazovky a navigácia: `docs/game_design/navrh-obrazoviek.md`
     + wireframy v `docs/game_design/wireframes/` (do GDD/ADD ako obrázky)
   - priebeh vývoja a dátumy: `docs/vyvoj/dennik-vyvoja.md`, `game/CHANGELOG.md`,
     `git log`, snímky v `docs/vyvoj/obrazky/`
   - technika: `game/project.godot` – Godot **4.3 alebo novší (overené v 4.5)**,
     renderer GL Compatibility (kvôli WebGL), 1280×720; zoznam skriptov
     v `CLAUDE.md` a `game/README.md`
   - tím, role a priečinky: `game/TIM.md`; grafika a jej postup: `game/GRAFIKA.md`,
     `python3 tools/check_art.py` (prehľad dodanej grafiky)
   - obsah: `game/data/*.json` – planéty (`bodies.json`), Slovenský kútik
     (`slovakia.json`), odznaky (`badges.json`), súhvezdia, rakety, autori
     (`credits.json`, vrátane poznámky o použití AI)
   - pokusy podľa ŠPÚ (6): deň a noc (`daynight.gd`), fázy Mesiaca (`phases.gd`),
     fázy Venuše (`venus_phases.gd`), elipsa a kométa (`orbits.gd`),
     pohyb planét (`planet_motion.gd`), Rømer a rýchlosť svetla (`romer.gd`)
   - fonty: `game/assets/fonts/` (Inter), zvuky: `game/assets/sfx/`
3. Čo v repozitári nie je (mená členov tímu a ich pozície, odpracované hodiny,
   termíny, použité nástroje na grafiku/zvuk/video), **vypýtaj si od používateľa**.
   Do dokumentu daj viditeľné `[DOPLNIŤ: …]`, nevymýšľaj.
4. Zásady hry musia byť v GDD výslovne uvedené: bez záverečného testu a známok,
   priebežné kvízy s nápovedou a vysvetlením, chyba neberie body; body
   a hodnosti len za vlastný postup ako hravá motivácia, žiadny spoločný rebríček.
5. Hotové dokumenty ukladaj do `docs/odovzdanie/` ako `GDD_Maly_astronom.docx` atď.

## Ďalšie podklady na odovzdanie

- **Prezentácia** (~20 snímok): čo, pre koho, v akom predmete; cieľ; tím a pozície;
  výber nástrojov; implementácia; sprity a prostredie; ukážky z hry; ďalší vývoj.
- **Trailer** 2,5–3 min: z videa musí byť jasné, o čom hra je a pre koho –
  priprav scenár po záberoch (čas, čo vidno, text/titulok).
- **Splash screen** 1920×1080.
- Celá hra: export **WebGL** a/alebo **Windows .exe**; zdrojáky vo verejnom repe.
