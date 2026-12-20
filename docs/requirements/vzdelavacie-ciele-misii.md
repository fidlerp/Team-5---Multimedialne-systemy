# Vzdelávacie ciele misií – Malý astronóm

Úloha: **[A04] Definovať vzdelávacie ciele jednotlivých misií** (#47)
Stav hry: verzia 0.3 a rozpracovaná 0.4 v `main` (Mars, prelet prstencami Saturna)
Zdroj: výťah výkonového štandardu ŠPÚ *Astronómia – voliteľný predmet, nižšie
stredné vzdelávanie* (kap. Slnečná sústava) z úlohy [A01] (#45).

Štandard platí pre celý 2. stupeň. Ciele nižšie sú **zjednodušené pre 5. ročník**
(10–11 rokov). Kde cieľ ide nad rámec štandardu, je označený ako *rozšírenie*.

Hra nemá záverečný test ani známky. Či žiak cieľ dosiahol, ukazuje to, že misiu
dokončí (pokus, kvíz s vysvetlením, objav v denníku) – nie hodnotenie.

## Ciele podľa misií

| Misia | Kde v hre | Vzdelávací cieľ – žiak po misii vie… | Oblasť ŠPÚ | Ako sa to v hre prejaví |
|---|---|---|---|---|
| Pokus: Elipsa a kométa (`orbits`) | Slnko | že planéty a kométy obiehajú Slnko po elipsách a Slnko je v ohnisku; ukázať perihélium, afélium a veľkú poloos; že kométa je pri Slnku najrýchlejšia a jej chvost mieri od Slnka | Obežné dráhy, Kométy | posúva teleso po dráhe a mení natiahnutie elipsy, sleduje rýchlosť a chvost |
| Pokus: Fázy Venuše (`venusphases`) | Venuša | prečo vidíme Venušu vo fázach a prečo mení veľkosť; čo je elongácia a konjunkcia; prečo Venušu nevidno o polnoci | Fázy Venuše, Pozorovanie planét | nájde najväčšiu elongáciu, hornú konjunkciu a polohu pri Zemi |
| Pokus: Deň a noc (`daynight`) | Zem | že deň a noc vznikajú otáčaním Zeme okolo osi a jedna otočka trvá 24 hodín | *rozšírenie* (základné učivo) | otáča Zemou, kým nie je na Slovensku noc a potom deň |
| Pokus: Fázy Mesiaca (`phases`) | Zem | že Mesiac sám nesvieti; pomenovať nov, spln a prvú štvrť; rozoznať dorastajúci a cúvajúci Mesiac | *rozšírenie* | posúva Mesiac po dráhe a hľadá zadané fázy |
| Pokus: Pohyb planét (`motion`) | Mars | prečo sa Mars na oblohe občas zdanlivo vracia (retrográdny pohyb); čo je opozícia a konjunkcia | Pohyb planét | posúva čas a sleduje Mars na oblohe zo Slovenska aj zhora |
| Pokus: Rømer a rýchlosť svetla (`romer`) | Jupiter | že svetlo potrebuje na cestu čas a že Rømer to zistil z pozorovania mesiacov Jupitera | Jupiter a jeho mesiace | prejde pokus s mesiacom Io pri rôznej vzdialenosti Zeme a Jupitera |
| Preletieť prstencami (`ring_flight`) | Saturn | že prstence tvoria miliardy kúskov ľadu a kameňa a sú veľmi tenké | *rozšírenie* | preletí rovinou prstencov a cez prstenec |
| Hviezdna obloha (súhvezdia) | Slnečná sústava, tlačidlo Hviezdna obloha | spoznať vybrané súhvezdia a že hviezdy v nich len zdanlivo tvoria obrazec | *rozšírenie* | spája hviezdy v poradí a háda súhvezdie podľa hádanky |
| Pristátie a objavy na povrchu | každé teleso | že telesá majú rôznu gravitáciu a povrch; spoznať hlavné fakty o telese (3–4 objavy, Mars 7) a jednu sondu | Pozorovanie planét, Malé telesá (objavy na Zemi a Marse), Samostatné poznávanie | chodí po povrchu, nájde majáky s objavmi a vzorky hornín; objavy sa uložia do denníka |
| Priebežný kvíz | každé teleso | overiť si, či pochopil objavy telesa; z vysvetlenia sa dozvedieť, prečo je odpoveď správna | všetky oblasti (spätná väzba) | odpovedá na 2 až 7 otázok (podľa telesa); pri chybe dostane nápovedu a skúsi znova, body nestráca |
| Porovnanie planét | Slnečná sústava, tlačidlo Porovnanie | aké veľké sú planéty a ako ďaleko sú od Slnka v skutočnom pomere; čo je deň a rok planéty | *rozšírenie* | prepína karty Veľkosť, Vzdialenosť od Slnka, Tabuľka |
| Slovenský kútik a osobnosti | odomyká sa postupom | spoznať slovenské osobnosti spojené s vesmírom a ich prínos | Samostatné poznávanie (čiastočne) | po splnení úloh sa odomkne karta osobnosti |
| Záverečná misia – Zoraď planéty | koniec hry | poradie planét od Slnka | zhrnutie celej hry | klikne na planéty v poradí; pri chybe dostane nápovedu, dostane diplom |

## Čo zo štandardu ŠPÚ ešte nie je pokryté

| Oblasť ŠPÚ | Stav | Návrh |
|---|---|---|
| Samostatné poznávanie – pripraviť a prezentovať projekt o telese, sonde alebo astronómovi | čiastočne: denník objavov a karty osobností slúžia ako podklady, projektový list v hre nie je | doplniť do denníka „projektový list“ na tlač (Could) |

Ostatné oblasti z výťahu ŠPÚ (pohyb planét, pozorovanie, fázy Venuše, obežné
dráhy, Jupiter a mesiace, kométy, malé telesá) hra pokrýva – prehľad je aj
v `game/README.md`, časť *Súlad s výkonovým štandardom ŠPÚ*.

## Nadväznosť: cieľ → funkcia hry → herná úloha → úloha na boarde

| Vzdelávací cieľ | Funkcia hry | Herná úloha | Úloha (kód) |
|---|---|---|---|
| obežné dráhy, kométy | 2D pokus `orbits.gd` | Elipsa a kométa | – (Slnko nemá vlastnú P-úlohu) |
| fázy Venuše, pozorovanie | 2D pokus `venus_phases.gd` | Fázy Venuše | P02 |
| deň a noc, fázy Mesiaca | pokusy `daynight.gd`, `phases.gd` | Deň a noc, Fázy Mesiaca | P03 |
| pohyb planét | 2D pokus `planet_motion.gd` | Pohyb planét | P04 |
| Jupiter a mesiace | 2D pokus `romer.gd` | Rømer a rýchlosť svetla | P05 |
| prstence | prelet `ring_flight.gd` | Preletieť prstencami | P06, R06 |
| fakty o telesách, sondy | povrch `surface.gd`, `bodies.json` | objavy na povrchu, sonda | P01–P08, S01 |
| pochopenie učiva | kvíz `quiz.gd` | priebežné kvízy | Q-úlohy, G04 |
| slovenské osobnosti | `slovakia.json` | Slovenský kútik | H01, H02, H03 |
| poradie planét | `finale.gd` | Záverečná misia – Zoraď planéty | G03 |

## Ako cieľ udržiavať

- Pri novej misii alebo pokuse doplň riadok do tabuľky *Ciele podľa misií*.
- Cieľ píš z pohľadu žiaka („žiak vie…“), jednou-dvoma vetami.
- Ak cieľ nie je v štandarde ŠPÚ, označ ho *rozšírenie*.
- Text pre GDD (#96) môže túto tabuľku prevziať.
