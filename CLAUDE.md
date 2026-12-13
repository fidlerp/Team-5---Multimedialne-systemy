# Malý astronóm – pokyny pre Claude

Tento súbor Claude načíta automaticky pri každom spustení v tomto repozitári.
Platí pre celý tím. Osobné poznámky si každý píše do `CLAUDE.local.md`
(je v `.gitignore`, necommituje sa).

## Projekt v skratke

- **Čo:** edukačná dobrodružná hra o Slnečnej sústave – *Malý astronóm – Vesmírna expedícia*.
- **Pre koho:** žiaci 5. ročníka ZŠ (10–11 rokov), hra má zaujať aj štvrtákov.
- **Kde:** predmet Multimediálne systémy, Tím 5, UCM Trnava (FPV).
- **Jazyk:** všetko po slovensky – texty v hre, UI, dokumentácia, commity, komentáre v kóde.
- **Úlohy:** GitHub Project „Téma 8 – Astronómia“ – https://github.com/users/fidlerp/projects/5
  (stavy: Backlog → To-Do → In progress → Testing → Done).

## Záväzné rozhodnutia tímu (nemeniť bez súhlasu tímu)

1. **Žiadny záverečný test, žiadne známky, body ani rebríčky.** Povolené sú len
   priebežné krátke kvízy, ktoré po odpovedi vysvetlia, prečo je to tak.
   Nesprávna odpoveď sa netrestá – hráč dostane nápovedu a skúsi znova.
   Toto platí aj pre „záverečnú misiu“ – je to príbeh, kde hráč použije, čo sa naučil, nie test.
2. **Sprievodca je robot**, rodovo neutrálny; hráč je mladý astronaut.
3. Pri planétach porovnávame **„čo si ľudia mysleli pred sondami“ vs. „čo zistili sondy“**
   (ktoré sondy, kedy, čo objavili).
4. Po splnení vybraných úloh sa odomkne krátka informácia o **slovenskej osobnosti**
   spojenej s vesmírom. Mená a zásluhy **vždy overiť** – nevymýšľať.
   Potvrdený je zatiaľ Ivan Bella; ostatné mená z poznámok z hodiny sú neoverené.
5. Odmeny sú odznaky, denník objavov a odomykaný obsah – nie hodnotenie žiaka.
6. Vzdelávací obsah vychádza zo štandardu ŠPÚ *Astronómia – voliteľný predmet,
   nižšie stredné vzdelávanie* (kap. Slnečná sústava, s. 7–8). Štandard je pre celý
   2. stupeň, preto obsah **zjednodušujeme pre 5. ročník**.

### Otvorené otázky

- **Meno robota:** v pôvodných dokumentoch je *Astro*, v hre a kóde *Astrom*
  („Som Astrom“). Kým tím nerozhodne, nemeň ho v hre a v nových textoch použi to,
  čo je v `game/data/texts.json`.

## Štruktúra repozitára

```
game/            Godot projekt (Godot 4.5, renderer GL Compatibility kvôli WebGL)
  main.tscn        hlavná scéna
  scripts/         GDScript (popis súborov v game/README.md)
  data/            texts.json (texty UI), bodies.json (Slnko a planéty)
  visuals/         3D modely rakety a robota
  assets/          fonty (Inter), neskôr obrázky a zvuky
  CHANGELOG.md     zmeny po verziách
content/         podklady k obsahu (planéty, sondy, osobnosti, kvízy)
docs/
  game_design/     návrh obrazoviek a wireframy
  vyvoj/           denník vývoja + snímky obrazovky
  odovzdanie/      GDD/ADD/TDD, šablóny, prezentácia, trailer, splash
  requirements/ moodboard/ storyboard/
prototypes/ tools/
Assets/          starý priečinok, zatiaľ nepresúvať
.claude/skills/  tímové skills pre Claude (pozri .claude/skills/README.md)
```

## Ako je hra napísaná (dodržiavaj)

- Godot **4.5**, GDScript s typmi (`var x: int`, `-> void`), odsadenie **tabulátorom**.
- **UI sa skladá v kóde**, nie v editore scén: pomocné funkcie sú v `scripts/ui.gd`
  (farby, tlačidlá, panely). Nové obrazovky rob rovnako.
- **Texty nikdy natvrdo v kóde.** Patria do `game/data/texts.json` a v kóde sa
  čítajú cez `Game.t("kluc", {"name": ...})`.
- **Údaje o telesách** patria do `game/data/bodies.json` (veľkosť, dráha, farba,
  popis, poznámka robota). Nový obsah (objavy, sondy, kvízy) daj tiež do JSON
  v `game/data/`, nie do skriptov.
- Autoload `Game` (`scripts/game.gd`) drží spoločné dáta – postup hráča
  a denník sem patria tiež.
- Každý skript začína hlavičkovým komentárom: čo robí a v ktorej verzii.
- Rozlíšenie okna 1280×720, stretch `canvas_items` / `expand`.
- Hra sa musí dať exportovať do **WebGL (HTML5)** aj ako **Windows .exe** –
  nepoužívaj nič, čo vo webe nefunguje (C#, vlákna, prístup k súborom mimo `user://`).
- Väčšie zmeny over spustením v Godote. Ak Godot nie je dostupný, povedz to
  a napíš, čo treba ručne skontrolovať.
- **Testy v Godote vždy s voľbou `--test-save`** (za `--`, napr.
  `godot --headless --path game -s test.gd -- --test-save`). Postup sa potom
  ukladá do `user://test_save.json`. **Skutočné uloženie hráča**
  (`user://maly_astronom_save.json`) sa pri testoch nikdy nemení ani neobnovuje
  zo zálohy. Testovací skript má najprv overiť `Game.save_path` a bez
  testovacieho uloženia nič nezapisovať.

## Texty pre deti

- Krátke vety, najviac 3–4 vety na jednu kartu objavu.
- Vecne správne – čísla, dátumy a názvy sond over. Ak si nie si istý, označ to
  `TODO overiť` a povedz to, nevymýšľaj.
- Priateľský tón, oslovenie „ty“. Žiadne „zlé / nesprávne, máš 0 bodov“ –
  namiesto toho vysvetlenie a povzbudenie.

## Git a úlohy

- Hlavná vetva `main` musí byť **vždy hrateľná**. Priamo do nej necommituj –
  nová práca ide na vetvu `feature/kratky-popis` a do `main` cez Pull Request
  (postup nižšie v časti „Testovanie a merge“).
- Formát commitov (podľa doterajšej histórie):
  - `[Hra] Verzia 0.3 – objavy a denník (refs #12 #34)` – zmeny v hre
  - `[DOC] Návrh obrazoviek – úprava (#53)` – dokumentácia
  - `[Obsah] …`, `[Grafika] …`, `[Nástroje] …` podľa potreby
- Číslo úlohy z GitHub Projectu pridaj do commitu (`refs #číslo`, pri dokončení `closes #číslo`).
- V gite sú súbory s koncami riadkov LF (Windows si ich lokálne prevádza na CRLF) – nepreformátuj celé súbory.
- Necommituj `.godot/`, exporty (`export/`, `build/`) ani súbory s heslami a tokenmi.

## GitHub Project (board úloh)

- Board: **„Téma 8 – Astronómia“**, owner `fidlerp`, číslo projektu `5`
  – https://github.com/users/fidlerp/projects/5 (verejný, čítať ho vie ktokoľvek).
- Stĺpce (pole **Status**): **Backlog → To-Do → In progress → Testing → Done**.
  Limit rozrobenej práce: **In progress najviac 3**, Testing najviac 5.
- Každá karta je Issue v repozitári s názvom `[KÓD] Názov úlohy`, napr.
  `[D01] Vytvoriť vesmírny denník objavov`. Kódy oblastí: A analýza, G game design,
  U grafika a UI, P planéty, S sondy a história, H slovenské osobnosti,
  Q herné úlohy, D denník a odmeny, T technický vývoj, V testovanie.
  Nové Issue dostane ďalšie voľné číslo v oblasti.
- Nové Issues pridáva do boardu **automaticky workflow** (do Backlogu).
  `gh project item-add` nevolaj – skončí chybou „Content already exists“.
- **Pred vytváraním alebo úpravou Issues vždy najprv zisti aktuálny stav**
  (`gh issue list --state all`) – v minulosti vznikali duplicity.
- Vytvorenie Issue, presun karty alebo zatvorenie úlohy najprv ukáž
  používateľovi a urob to až po jeho súhlase.
- Na začiatku práce sa pozri, čo je v **To-Do** a **In progress**. Po dokončení
  ide karta do **Testing**, do **Done** až po teste a merge (pozri nižšie).
- Na všetko toto (príkazy `gh`) použi skill **github-ulohy**.
  Potrebuješ prihlásené GitHub CLI so scope `project`: `gh auth login`,
  prípadne `gh auth refresh -s project`. Prihlasuje sa človek sám –
  nikdy si nepýtaj tokeny ani kódy.

## Testovanie a merge (Pull Request)

Kód sa do `main` dostane až po tom, čo ho **iný člen tímu (tester)** spustil a overil.

1. **Programátor** dokončí prácu na vetve `feature/…`, pushne ju a otvorí
   Pull Request do `main`. Popis podľa šablóny `.github/pull_request_template.md`:
   čo sa zmenilo, `closes #číslo` pre každú dokončenú úlohu a **zoznam vecí na
   otestovanie** (konkrétne kroky v hre, ktoré má tester prejsť).
   Kartu presunie do **Testing**.
2. **Tester** si v GitHub Desktop prepne na vetvu PR, spustí hru v Godote (F5)
   a prejde zoznam. Skontroluje aj texty (slovenčina, primeranosť veku, žiadne
   známky ani body) a že sa nič staré nepokazilo.
3. **Funguje:** tester dá v PR **Approve** a urobí **Merge** (Squash alebo
   Merge commit). Issues s `closes #` sa zatvoria samé, karta ide do **Done**.
   Vetvu po merge zmaže.
4. **Nefunguje:** tester napíše do PR, čo presne nejde (kroky, čo čakal, čo sa
   stalo, ideálne snímka). Karta sa vráti do **In progress**, programátor
   opraví chybu v tej istej vetve a znovu presunie kartu do Testing.
5. Autor svoj vlastný PR nemerguje. Výnimka: drobné úpravy dokumentácie
   (`[DOC]`) – tie môže zlúčiť autor sám.

Ako má pomáhať Claude:
- **Programátorovi:** pred otvorením PR skontroluje `git diff` proti `main`,
  vypíše, ktoré úlohy zmena uzatvára, a pripraví popis PR so zoznamom na
  otestovanie. PR vytvorí cez `gh pr create` až po súhlase.
- **Testerovi:** podľa PR (`gh pr view <číslo>`, `gh pr diff <číslo>`) vysvetlí,
  čo sa zmenilo a čo skontrolovať, prepne vetvu (`gh pr checkout <číslo>`)
  a pomôže napísať zistenia. Approve a merge robí tester sám alebo Claude
  (`gh pr review --approve`, `gh pr merge`) až na jeho výslovný pokyn.
- Podrobné príkazy sú v skille **github-ulohy**.

## Po každej verzii hry

Použi skill **nova-verzia** – aktualizuje číslo verzie, CHANGELOG, `game/README.md`
a denník vývoja. Plán verzií je v `docs/vyvoj/dennik-vyvoja.md`.

## Odovzdanie (požiadavky vyučujúceho)

Najneskôr 48 h pred termínom: hra (.exe alebo WebGL), zdrojové kódy (verejný repozitár),
dokumentácia **GDD, ADD, TDD** (šablóny v `docs/odovzdanie/sablony/`), trailer 2,5–3 min,
splash screen 1920×1080, prezentácia ~20 snímok (cieľ, tím a pozície, nástroje,
implementácia, sprity, prostredie). Pri dokumentácii použi skill **dokumentacia**.
