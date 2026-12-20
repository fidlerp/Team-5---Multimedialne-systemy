---
name: obsah-hry
description: Písanie a úprava vzdelávacieho obsahu hry Malý astronóm – texty o planétach, objavy, sondy, historické predstavy, kvízy s vysvetlením a slovenské osobnosti. Použi pri každej práci s game/data/*.json alebo content/.
---

# Vzdelávací obsah hry

## Pre koho píšeš

Žiak 5. ročníka (10–11 rokov). Krátke vety, bežné slová, odborný pojem vždy
hneď jednoducho vysvetli. Oslovenie „ty“, priateľský tón robota.

## Pravidlá, ktoré sa nesmú porušiť

- **Žiadne známky, záverečný test ani spoločný rebríček.** Body a hodnosti
  za vlastný postup sú v hre povolené ako hravá motivácia, ale v textoch ich
  nepoužívaj ako hodnotenie a nikdy nepíš o strate bodov.
  Kvíz = otázka + 3 odpovede + nápoveda + vysvetlenie, ktoré sa ukáže po
  odpovedi. Pri nesprávnej odpovedi povzbuď, daj nápovedu a nechaj skúsiť znova.
- **Fakty over.** Čísla (vzdialenosti, teploty, veľkosti), názvy sond, roky
  misií a mená osobností musia byť správne. Ak nemáš istotu alebo nemôžeš
  overiť, napíš do textu `TODO overiť` a povedz to používateľovi.
- **Slovenské osobnosti:** pridávaj len overené. Ivan Bella je potvrdený.
  Mená z ručných poznámok z hodiny („Zuzka“ astrobiologička, „Pavol Masaryk“,
  „Detva“) sú neoverené – nepoužívaj ich, kým ich tím nepotvrdí.
- Všetko po slovensky so správnou diakritikou (UTF-8).

## Formát textov

- Karta objavu: nadpis + najviac 3–4 vety.
- Slová robota **Astro** (`intro`, `surface.note`): 1–2 vety, zaujímavosť
  alebo rada, rodovo neutrálne.
- Pri planéte pár **„Kedysi si ľudia mysleli…“ / „Sonda … zistila…“** – uveď
  sondu a rok. `bodies.json` na to **zatiaľ nemá pole**; formát navrhnú úlohy
  #63 S02 a #65 S04. Dovtedy tieto páry **nepíš do `facts`** – priprav ich
  len ako podklad (napr. do `content/planets/`).
- Cieľ pre každú planétu: **4 objavy a aspoň 3 otázky** kvízu.

## Kde je čo (`game/data/`)

| Súbor | Obsah |
|---|---|
| `bodies.json` | Slnko a planéty – zoznam objektov, formát nižšie |
| `texts.json` | texty rozhrania (`Game.t("kluc")`), aj texty pokusov `mission_…`, `vp_`, `orb_`, `mot_`, `rom_` |
| `slovakia.json` | karty Slovenského kútika: `id`, `title`, `subtitle`, `text`, `question` |
| `badges.json`, `constellations.json`, `rockets.json`, `credits.json` | odznaky, súhvezdia, mená rakiet, autori |

### Formát telesa v `bodies.json`

Obsahové kľúče (vzhľad a dráhu – `radius`, `orbit`, `texture`, `atmosphere`… –
mení grafik alebo programátor, nie obsah):

```
{ "id": "mars",                      // anglicky, malými písmenami
  "name": "Mars", "kind": "Kamenná planéta", "tagline": "Červená planéta",
  "intro": "…",                      // čo povie Astro pri príchode k planéte
  "stats": [["Poradie od Slnka", "4."], ["Deň", "24,6 hodiny"]],
  "facts": [ { "title": "Prečo je červený", "text": "…" } ],   // objavy
  "probe": { "name": "Perseverance", "text": "…", "sk": false }, // sk: slovenská stopa
  "quiz": [ { "q": "…?", "options": ["…", "…", "…"],
              "correct": 1,          // poradie správnej odpovede OD NULY
              "hint": "…",           // nápoveda po chybe
              "explain": "…" } ],    // vysvetlenie po odpovedi
  "missions": ["motion"],            // pokusy; každý potrebuje "mission_<id>" v texts.json
  "sk": ["musilova", "sopky"],       // id kariet zo slovakia.json, ktoré sa tu odomknú
  "surface": { "name": "Mars", "gravity": 0.38, "note": "…",  // note = Astro po pristátí
               "sky_body": "…" },    // voliteľne: teleso na oblohe (id z bodies.json)
  "real": { "diameter": 6779, "distance": 228, "day": "24,6 hodiny",
            "year": "687 dní", "moons": "2" } }  // skutočné údaje pre Porovnanie (km, mil. km)
```

Odpovede v kvíze sa v hre premiešajú samy. Pri plynných obroch je `surface`
mesiac (Európa, Titan, Titania, Triton), pri Zemi Mesiac.

### Prelet cez prstence (kľúč `ring_flight`)

Teleso s prstencami môže mať v `bodies.json` voliteľný kľúč `"ring_flight": true`
(Saturn). Na obežnej dráhe sa potom objaví úloha **Preletieť prstencami** –
raketa preletí pomedzi kúsky ľadu a po prelete sa to zaráta ako jeden pokus.

- Teleso musí mať aj `"rings"` (vzhľad prstencov – mení grafik).
- Do `texts.json` patria dva texty, ktoré Astro povie na konci:
  `ring_end_1_<id>` a `ring_end_2_<id>` (napr. `ring_end_1_saturn`).
  Spoločné texty preletu (`ring_row`, `ring_approach`, `ring_thin`,
  `ring_inside`, `ring_after`) sú pre všetky telesá rovnaké.
- Ak v hre niečo zjednodušujeme (skutočné kúsky ľadu sú od seba ďalej),
  Astro to povie – napr. „v hre si to môžeme dovoliť“.

`python3 tools/check_content.py` overí, že teleso má `rings` aj oba texty.

## Kontrola po úprave

Z priečinka `game/` spusti:

```
python3 tools/check_content.py
```

(na Windows `python tools/check_content.py`). Nájde chyby v JSON, chýbajúce
kľúče, zlé `correct`, pokusy bez textu a neznáme karty `sk`. Musí skončiť
„V poriadku“. Nové druhy obsahu daj do samostatných JSON v `game/data/`
a zachovaj štýl kľúčov (`id` anglicky malými písmenami, texty po slovensky).

## Objav, ktorý niečo ukáže na oblohe (kľúč `show`)

Objav v `bodies.json` môže mať voliteľný kľúč `"show"` (verzia 0.4). Keď hráč
na povrchu dôjde k jeho majáku, na oblohe sa niečo ukáže a Astro na to
upozorní textom `sky_<hodnota>` z `texts.json`.

| Hodnota | Čo sa ukáže | Podmienka |
|---|---|---|
| `"moons"` | mesiace telesa z jeho poľa `"moons"`, pomaly sa posúvajú | teleso má `"moons"` a `"surface"` |

```
{ "title": "Dva malé mesiace", "text": "…", "show": "moons" }
```

Nové hodnoty pridáva programátor (`show_sky` v `scripts/surface.gd`
a `SHOW_KINDS` v `tools/check_content.py`). Po úprave spusti
`python3 tools/check_content.py` – nepovolenú hodnotu nahlási.

**Prachové víry:** v časti `surface` voliteľný kľúč `"dust_devils"` – počet
vírov na povrchu (celé číslo 0–5, Mars má 2). Patrí len tam, kde je
atmosféra a prach (Mars); kontrola overí rozsah.

## Ako vybrať učivo

Podklad je štandard ŠPÚ *Astronómia – voliteľný predmet* (kap. Slnečná sústava,
s. 7–8). Je pre celý 2. stupeň, preto vyber a zjednoduš. Zjednodušený model pre hru:

1. pozná a zoradí osem planét,
2. porovná ich hlavné vlastnosti,
3. na modeli spozná obeh okolo Slnka,
4. priradí sondu k planéte a vie, načo bola,
5. porovná starú predstavu s objavom,
6. rozlíši základné telesá (planéta, mesiac, kométa, planétka, meteor/meteorit),
7. zapíše objav do denníka.

Pokročilé pojmy (konjunkcia, opozícia, elongácia, retrográdny pohyb, ohniská elipsy)
sú v hre súčasťou **pokusov podľa ŠPÚ** (`mission_…` a texty `vp_`, `orb_`, `mot_`,
`rom_` v `texts.json`). Používaj ich **len v pokusoch a v objavoch, ktoré k nim
patria**, nie v ostatných kartách a kvízoch. Vysvetľuj ich jednoducho
a s prirovnaním z bežného života, napr. retrográdny pohyb: „Ako keď auto, v ktorom
sedíš, predbieha pomalšie auto – zdá sa, že ide dozadu, hoci ide dopredu.“
