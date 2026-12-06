# Denník vývoja – Malý astronóm

Záznam postupu na projekte: čo sme v ktorej verzii urobili, ku ktorej úlohe
z [GitHub Projectu](https://github.com/users/fidlerp/projects/5) to patrí
a čo ideme robiť ďalej. Nový záznam pridávame **navrch** (najnovší je prvý),
podľa šablóny na konci dokumentu.

## Prehľad verzií

| Verzia | Dátum | Čo pribudlo | Úlohy |
|---|---|---|---|
| 0.2 | 6. 12. 2026 | planéty na mape, robot Astrom, panel planéty | #79, #48, #49 |
| 0.1 | 29. 11. 2026 | úvodná obrazovka, 3D mapa so Slnkom, raketa | #79, #52, #53 |
| – | 29. 11. 2026 | návrh obrazoviek a navigácie (dokument) | #53 |
| – | 15. 11. 2026 | štruktúra repozitára a README projektu | – |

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
| 0.3 | objavy na planétach (karty s textom) a vesmírny denník |
| 0.4 | kvízy s vysvetlením po každej planéte |
| 0.5 | textúry planét a lepší vzhľad mapy |
| 0.6 | pristátie na povrchu a chôdza astronauta |
| 0.7 | vesmírne sondy a Slovenský kútik |
| 0.8 | pokusy (deň a noc, fázy Mesiaca a ďalšie podľa požiadaviek ŠPÚ) |
| 0.9 | odznaky, porovnanie planét, hviezdna obloha |
| 1.0 | záverečná misia, nastavenia, testovanie so žiakmi |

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
