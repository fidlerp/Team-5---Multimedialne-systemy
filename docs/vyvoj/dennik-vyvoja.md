# Denník vývoja – Malý astronóm

Záznam postupu na projekte: čo sme v ktorej verzii urobili, ku ktorej úlohe
z [GitHub Projectu](https://github.com/users/fidlerp/projects/5) to patrí
a čo ideme robiť ďalej. Nový záznam pridávame **navrch** (najnovší je prvý),
podľa šablóny na konci dokumentu.

## Prehľad verzií

| Verzia | Dátum | Čo pribudlo | Úlohy |
|---|---|---|---|
| – | 20. 12. 2026 | vzdelávacie ciele misií; 4. objav a 3. otázka pri Neptúne a Uráne | #47, #60, #61, #116 |
| 0.3 | 13. 12. 2026 | prvý hrateľný prototyp: 8 planét s objavmi a kvízmi, povrch, pokusy, denník, odznaky, Slovenský kútik | #50, #51, #68–#71, #73–#76, #78, #80 |
| – | 7.–10. 12. 2026 | obsah Venuše, Merkúra a Marsa na verzii 0.2 (do 0.3 sa neprenášal) | #54, #55, #57 |
| – | 7. 12. 2026 | nastavenie práce s Claude (CLAUDE.md, skills, pravidlá PR) | – |
| 0.2 | 6. 12. 2026 | planéty na mape, robot Astrom, panel planéty | #79, #48, #49 |
| 0.1 | 29. 11. 2026 | úvodná obrazovka, 3D mapa so Slnkom, raketa | #79, #52, #53 |
| – | 29. 11. 2026 | návrh obrazoviek a navigácie (dokument) | #53 |
| – | 15. 11. 2026 | štruktúra repozitára a README projektu | – |

---

## 20. 12. 2026 – vzdelávacie ciele misií, Neptún a Urán

**Autor:** Peter Fidler

**Úlohy:** #47 A04 Definovať vzdelávacie ciele jednotlivých misií,
#61 P08 Neptún – atmosféra, vzdialenosť a výskum,
#60 P07 Urán – os rotácie, prstence a výskum,
#116 U06 Ilustrácie chýbajúcich objavov (Mars, Saturn, Neptún, Urán)

**Čo sme urobili**

- Dokument [`docs/requirements/vzdelavacie-ciele-misii.md`](../requirements/vzdelavacie-ciele-misii.md):
  vzdelávací cieľ pre každú misiu hry (13 misií), väzba na výkonový štandard ŠPÚ,
  nepokryté body štandardu (samostatný projekt žiaka) a matica nadväznosti
  cieľ → funkcia hry → herná úloha → úloha na boarde. Zlúčené v PR #113, #47 je hotová.
- Neptún: nový 4. objav „Objavený na papieri“ (objav výpočtom – Le Verrier a Galle,
  1846) a 3. kvízová otázka „Prečo je Neptún modrý?“. Opravené dve nepresnosti:
  vietor sa už neporovnáva so stíhačkou, ale s rýchlosťou zvuku; Voyager 2 je
  „ďaleko za poslednou planétou“, nie za hranicou Slnečnej sústavy. PR #114 – čaká na testera.
- Urán: nový 4. objav „Navštívila ho jediná sonda“ (Voyager 2, 1986) a 3. kvízová
  otázka o tejto sonde. Urán tak spĺňa kritérium „aspoň jedna sonda“ – v poli
  sondy je Webbov ďalekohľad, ktorý sondou nie je. PR #115 – čaká na testera.
- Ilustrácie 6 chýbajúcich kariet objavov (issue #116, PR #118 – čaká na testera):
  Mars 5–7 (od PR #103 mal Mars 7 objavov, ale len 4 karty), Saturn 4, Neptún 4
  a Urán 4. Ikony objavov sú doplnené v `make_2d.py`; `check_art.py` hlási 97 z 99 miest.

**Overenie**

- `tools/check_content.py` prešiel bez chýb.
- Headless test v Godote s `--test-save`: obe planéty majú 4 objavy a 3 otázky,
  4 majáky na povrchu (Triton, Titania), nový objav sa uloží do denníka.
  Maximum bodov sa prerátalo samo, v kóde nebolo treba nič meniť.

**Súbory:** `docs/requirements/vzdelavacie-ciele-misii.md`, `game/data/bodies.json`,
`game/tools/make_2d.py`, `game/assets/art/cards/`

**Ďalší krok:** otestovať a zlúčiť PR Neptúna a Uránu (tester); potom v dokumente
vzdelávacích cieľov zmeniť riadky o objavoch a kvíze na cieľ „4 objavy, aspoň 3
otázky“. Doplniť obsah ďalších planét podľa #54–#58 a predstavy „kedysi × dnes“ (#63, #65).

---

## 13. 12. 2026 – verzia 0.3: prvý hrateľný prototyp

**Autor:** Gabriel Vano

**Úlohy:** #50 Navrhnúť objavovanie, interakcie a priebežné kvízy bez hodnotenia,
#51 Navrhnúť odomykanie obsahu a motiváciu, #68 Zobrazovať slovenské osobnosti
po splnení misie, #69 Navrhnúť pomenovanie rakiet podľa slovenských horolezcov
a objaviteľov, #70 Vytvoriť priebežné kvízy bez známkovania, #71 Navrhnúť
interaktívne experimenty a simulácie, #73 Implementovať nápovedy robota Astro,
#74 Vytvoriť vesmírny denník objavov, #75 Navrhnúť odznaky za dokončené misie,
#76 Vytvoriť galériu planét, sond a osobností, #78 Implementovať navigáciu
medzi scénami, #80 Ukladať postup hráča a obsah denníka

**Čo sme urobili**

- Do hry sme prevzali rozpracovanú verziu tímu a ďalej vyvíjame z nej.
- Všetkých 8 planét má objavy a kvízy. Na povrchu sa dá pristáť a chodiť po ňom.
- 6 pokusov podľa štandardu ŠPÚ (napr. deň a noc, fázy Mesiaca, fázy Venuše,
  pohyb planét).
- Vesmírny denník, odznaky, body a hodnosti, galéria a Slovenský kútik.
  Postup hráča sa ukladá.

**Rozhodnutia tímu**

- Robot sa volá **Astro** (predtým Astrom).
- Body a hodnosti v hre ostávajú, deti sa však medzi sebou neporovnávajú
  (žiadne rebríčky).

**Upratanie boardu**

- Zatvorených 39 prázdnych duplikátov #6–#44 z prvého importu.
- Zatvorené úlohy hotové vo verzii 0.3 (zoznam vyššie), karty sú v Done.
- K otvoreným úlohám pribudol komentár, čo ešte chýba.
- Nové úlohy: #90–#94 R01–R05 (vylepšenia hry) a #95–#101 O01–O07
  (odovzdanie).

**Ukážky**

*TODO: doplniť snímky obrazovky verzie 0.3 – napr.
`obrazky/v0.3-povrch.png`, `obrazky/v0.3-dennik.png`, `obrazky/v0.3-kviz.png`.*

**Súbory:** `game/scripts/` (nové napr. `surface.gd`, `journal.gd`, `quiz.gd`,
`experiment.gd`, `compare.gd`), `game/data/` (nové `badges.json`,
`slovakia.json`, `constellations.json`, `rockets.json`), `game/TIM.md`,
`game/GRAFIKA.md`, `game/CHANGELOG.md`

**Ďalší krok:** doplniť obsah planét a predstavy „kedysi × dnes“ (verzia 0.4).

---

## 7.–10. 12. 2026 – obsah Venuše, Merkúra a Marsa (na verzii 0.2)

**Autor:** Peter Fidler

**Úlohy:** #54 Merkúr – vlastnosti, pozorovanie a výskum, #55 Venuša –
atmosféra, teplota a sondy, #57 Mars – povrch, voda a prieskumné sondy

**Čo sme urobili**

- Panel planéty so záložkami **Fakty / Predstavy / Sondy / Kvíz** pre Venušu,
  Merkúr a Mars.
- Pristátie na povrchu týchto planét.
- Zdroje k obsahu v `content/planets/*.md`.

**Stav:** do verzie 0.3 sa neprenášal, lebo vznikol na verzii 0.2.
Je uložený v tagoch `archiv/venusa-obsah`, `archiv/merkur-obsah`
a `archiv/mars-obsah`. Pull requesty #84–#86 sú zatvorené bez zlúčenia.

**Ďalší krok:** poslúži ako podklad pre #63 S02 (historické predstavy),
#64 S03 (časová os sond) a #65 S04 (porovnanie predstáv a objavov).

---

## 7. 12. 2026 – nastavenie práce s Claude

**Čo sme urobili**

- `CLAUDE.md` – spoločné pokyny pre Claude (projekt, záväzné rozhodnutia,
  pravidlá kódu a textov).
- Tímové skills v `.claude/skills/`: `github-ulohy`, `nova-verzia`,
  `obsah-hry`, `dokumentacia`.
- Pravidlá Pull Requestov a testovania pred zlúčením do `main`,
  šablóna `.github/pull_request_template.md`.

---

## 6. 12. 2026 – verzia 0.2: planéty a prvé preskúmanie

**Úlohy:** #79 Implementovať mapu Slnečnej sústavy, #48 Navrhnúť príbeh
vesmírnej expedície, #49 Navrhnúť planetárne misie a postup hráča

**Čo sme urobili**

- Na mapu pribudlo osem planét na kruhových dráhach so štítkami s menami.
  Planéty sú zatiaľ jednofarebné gule, Saturn má prstenec.
- Po spustení hry robot Astrom hráča privíta krátkym rozhovorom a vysvetlí
  ovládanie. Na mape dáva rady, čo robiť ďalej.
- Keď raketa priletí k planéte, objaví sa pod ňou tlačidlo **Preskúmať**.
  Otvorí panel planéty s typom, menom, krátkym popisom a poznámkou robota.
- Raketa, ktorá stojí pri planéte, sa s ňou pohybuje po dráhe.

**Ukážky**

![Mapa s planétami](obrazky/v0.2-mapa-s-planetami.png)

![Tlačidlo Preskúmať](obrazky/v0.2-preskumat.png)

![Panel planéty](obrazky/v0.2-panel-planety.png)

**Súbory:** `game/scripts/main.gd`, `game/scripts/solar_system.gd`,
`game/scripts/speech.gd`, `game/data/bodies.json`, `game/data/texts.json`

**Ďalší krok:** objavy na planétach a vesmírny denník (verzia 0.3).

---

## 29. 11. 2026 – návrh obrazoviek a navigácie

**Úloha:** #53 Navrhnúť obrazovky, ikony a navigáciu hry

**Čo sme urobili**

- Schéma navigácie medzi obrazovkami a čiernobiele náčrty ôsmich obrazoviek
  (úvodná obrazovka, mapa, pri planéte, karta objavu, kvíz, pokus, povrch
  planéty, denník).
- Spoločné pravidlá vzhľadu: farby, písmo a veľkosť tlačidiel.
- Tabuľka častí, ktoré pribudnú neskôr.

**Súbory:** [`docs/game_design/navrh-obrazoviek.md`](../game_design/navrh-obrazoviek.md)

---

## 29. 11. 2026 – verzia 0.1: základ mapy

**Úlohy:** #79 Implementovať mapu Slnečnej sústavy, #52 Navrhnúť robota
a vesmírnu loď, #53 Navrhnúť obrazovky, ikony a navigáciu hry

**Čo sme urobili**

- Projekt v Godote 4.5 v priečinku `game/`.
- Úvodná obrazovka s robotom Astromom a tlačidlami Hrať a Koniec.
- 3D mapa so Slnkom v strede a hviezdnym pozadím.
- Raketa, ktorú hráč riadi myšou (klikni a drž); pri lete jej horí plameň.
- Priblíženie mapy kolieskom myši.

**Ukážky**

![Úvodná obrazovka](obrazky/v0.1-uvodna-obrazovka.png)

![Mapa so Slnkom a raketou](obrazky/v0.1-mapa.png)

**Súbory:** celý priečinok `game/`

**Ďalší krok:** planéty na mape a rozhovor s robotom (verzia 0.2).

---

## 15. 11. 2026 – štruktúra repozitára

**Čo sme urobili:** priečinky pre hru (`game/`), dokumentáciu (`docs/`),
obsah (`content/`), prototypy a nástroje; README s popisom projektu.

---

## Plán ďalších verzií

Plán sa môže meniť podľa úloh v GitHub Projecte.

| Verzia | Plánovaný obsah |
|---|---|
| 0.4 | obsah planét: 4 objavy a aspoň 3 otázky na planétu (#54–#61), predstavy „kedysi × dnes“ (#63 S02, #65 S04), viac sond a časová os (#62 S01, #64 S03), overenie Slovenského kútika (#66 H01, #67 H02), vzdelávacie ciele misií (#47 A04) – hotové |
| 0.5 | vylepšenia hry: štart rakety z povrchu (#90 R01), slučka Marsu z povrchu Zeme (#92 R03), „mapa“ → „Slnečná sústava“ (#93 R04); ak zostane čas, mesiace na oblohe (#91 R02) a prachový vír na Marse (#94 R05) |
| 0.6 | testovanie: herné mechaniky (#81 V01), odborná správnosť (#82 V02), deti 10–11 rokov (#83 V03) |
| 1.0 | odovzdanie: export .exe a WebGL (#95 O01), GDD (#96 O02), ADD (#97 O03), TDD (#98 O04), trailer (#99 O05), splash screen (#100 O06), prezentácia (#101 O07) – **najneskôr 48 h pred termínom** |

---

## Šablóna nového záznamu

Skopírujte blok nižšie navrch dokumentu (pod Prehľad verzií), vyplňte ho
a pridajte riadok aj do tabuľky Prehľad verzií. Snímky obrazovky ukladajte do
`docs/vyvoj/obrazky/` s menom `vX.Y-popis.png`.

```markdown
## D. M. RRRR – verzia X.Y: krátky názov

**Úlohy:** #číslo Názov úlohy

**Čo sme urobili**

- …

**Ukážky**

![Popis](obrazky/vX.Y-popis.png)

**Súbory:** …

**Ďalší krok:** …
```
