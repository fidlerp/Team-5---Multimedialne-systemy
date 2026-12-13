---
name: obsah-hry
description: Písanie a úprava vzdelávacieho obsahu hry Malý astronóm – texty o planétach, objavy, sondy, historické predstavy, kvízy s vysvetlením a slovenské osobnosti. Použi pri každej práci s game/data/*.json alebo content/.
---

# Vzdelávací obsah hry

## Pre koho píšeš

Žiak 5. ročníka (10–11 rokov). Krátke vety, bežné slová, odborný pojem vždy
hneď jednoducho vysvetli. Oslovenie „ty“, priateľský tón robota.

## Pravidlá, ktoré sa nesmú porušiť

- **Žiadne známky, body, test ani rebríček.** Kvíz = otázka + 3 odpovede +
  vysvetlenie, ktoré sa ukáže po odpovedi (správnej aj nesprávnej).
  Pri nesprávnej odpovedi povzbuď a nechaj skúsiť znova.
- **Fakty over.** Čísla (vzdialenosti, teploty, veľkosti), názvy sond, roky
  misií a mená osobností musia byť správne. Ak nemáš istotu alebo nemôžeš
  overiť, napíš do textu `TODO overiť` a povedz to používateľovi.
- **Slovenské osobnosti:** pridávaj len overené. Ivan Bella je potvrdený.
  Mená z ručných poznámok z hodiny („Zuzka“ astrobiologička, „Pavol Masaryk“,
  „Detva“) sú neoverené – nepoužívaj ich, kým ich tím nepotvrdí.
- Všetko po slovensky so správnou diakritikou (UTF-8).

## Formát

- Karta objavu: nadpis + najviac 3–4 vety.
- Poznámka robota (`astrom` v bodies.json): 1–2 vety, zaujímavosť alebo rada.
- Pri planéte pár **„Kedysi si ľudia mysleli…“ / „Sonda … zistila…“** – uveď
  sondu a rok.
- Texty UI patria do `game/data/texts.json`, údaje o telesách do
  `game/data/bodies.json`. Nové druhy obsahu (objavy, sondy, kvízy, osobnosti)
  daj do samostatných JSON v `game/data/` a zachovaj štýl kľúčov (`id`
  anglicky malými písmenami, napr. `mars`, texty po slovensky).
- Po úprave JSON over, že je platný (napr. `python -m json.tool súbor.json`).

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
daj len ako voliteľné „pre zvedavých“, ak vôbec.

## Prelet cez prstence (kľúč `ring_flight`)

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
