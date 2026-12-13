# Zadanie pre grafika / grafičku

Hra si všetko vie nakresliť sama, ale len jednoducho. Tvoja práca je nahradiť
túto „núdzovú“ grafiku vlastnou. **Nemusíš programovať** – stačí uložiť súbor
na správne miesto alebo upraviť scénu v Godote. Hra ho použije sama.

Všetko, čo dodáš, sa spočíta na obrazovke **Autori** v hre a vo výpise
`python3 tools/check_art.py`.

## 1. 3D modely – priečinok `visuals/`

Otvor scénu v Godote dvojklikom a upravuj ju priamo v 3D editore: tvary,
materiály, farby, nové časti.

| Scéna | Čo to je | Pravidlá |
|---|---|---|
| `visuals/rocket.tscn` | raketa | špic nahor (+Y), výška asi 1,2; plameň sa musí volať `Flame` |
| `visuals/astronaut.tscn` | postava na povrchu | nohy v Y = 0, pozerá smerom −Z, výška asi 2; nohy `LegL`, `LegR` a ruky `ArmL`, `ArmR` sa pri chôdzi hýbu |
| `visuals/astro.tscn` | robot Astro v 3D | stred v strede hlavy, pozerá smerom −Z |
| `visuals/probe.tscn` | sonda | veľkosť asi 0,7 |

- Časti s menom začínajúcim na **`Tint`** (napr. `TintNose`) hra prefarbí na
  farbu rakety, ktorú si vybral hráč. Ostatné farby určuješ ty.
- Podrobnejšiu raketu a astronauta vygeneroval skript `python3 tools/make_models.py`.
  Môžeš ich ďalej upravovať v Godote; skript už potom nespúšťaj, prepísal by tvoju prácu.
- Model z Blenderu: exportuj ako `.glb` a ulož do `assets/art/models/` pod
  menom `rocket.glb`, `astronaut.glb` alebo `astro.glb` – má prednosť pred scénou.

## 2. Obrázky – priečinok `assets/art/`

Formát PNG (alebo JPG, WebP, SVG). `<id>` je meno telesa: `sun, mercury, venus,
earth, mars, jupiter, saturn, uranus, neptune`. Šablóny so správnou veľkosťou
sú v `assets/art_templates/`.

| Súbor | Čo to je | Veľkosť |
|---|---|---|
| `planets/<id>.png` | textúra planéty (mapa rozvinutá do obdĺžnika) | 1024 × 512 |
| `surfaces/<id>.png` | pôda na povrchu (bezšvová) | 512 × 512 |
| `cards/fact_<id>_1.png` … `_3.png` | ilustrácia objavu | 640 × 360 |
| `cards/probe_<id>.png` | ilustrácia sondy | 640 × 360 |
| `cards/sk_<id karty>.png` | Slovenský kútik (`bella, cernan, musilova, sopky, stefanik, lomnicak, pajdusakova, poloniny`) | 640 × 360 |
| `badges/<id odznaku>.png` | odznak, priehľadné pozadie (id sú v `data/badges.json`) | 256 × 256 |
| `rockets/<id>.png` | obrázok rakety pri výbere (`psotka, demjan, hamor`) | 480 × 260 |
| `ui/astro.png` | portrét Astra v bubline | 448 × 512 |
| `ui/logo.png` | logo na úvodnej obrazovke | 1040 × 300 |

Nepovinné doplnky (hra ich použije, ak existujú):

| Súbor | Čo to je | Veľkosť |
|---|---|---|
| `ui/space.png` | hviezdne pozadie s Mliečnou cestou (mapa rozvinutá do obdĺžnika) | 2048 × 1024 |
| `planets/<id>_rings.png` | prstence ako pásik: zľava vnútorný okraj, sprava vonkajší, priehľadné medzery | 512 × 8 |
| `planets/<id>_clouds.png` | oblaky nad planétou, priehľadné pozadie | 1024 × 512 |
| `surfaces/<id>_n.png` | mapa nerovností (normal map) k pôde | 512 × 512 |

Textúry planét, prstencov, oblakov, pôdy a pozadia v tomto priečinku
vygeneroval skript `python3 tools/make_textures.py` (dá sa spustiť aj len pre
jednu vec, napr. `python3 tools/make_textures.py mars`). Môžeš ich nahradiť
vlastnými kresbami, upraviť farby v skripte, alebo súbor zmazať – hra sa vtedy
vráti k jednoduchej grafike z kódu. Žiara okolo planéty sa nastavuje
v `data/bodies.json` (`"atmosphere"` = farba, `"atmosphere_strength"` = sila).

Pri `surfaces/earth.png` ide o povrch **Mesiaca**, pri `jupiter` o Európu,
`saturn` Titan, `uranus` Titaniu, `neptune` Triton.

Pozor na cudzie obrázky: používaj vlastné kresby alebo zdroje, ktoré to
dovoľujú (napr. fotografie NASA sú voľne použiteľné), a zdroj zapíš do
`data/credits.json`.

## 3. Farby a vzhľad bez kreslenia – `data/bodies.json`

Pri každom telese:

- `"texture"` – farby generovanej textúry (`colors`), typ `noise` (škvrny)
  alebo `bands` (pásy)
- `"rings"` – prstence: `inner`, `outer` (násobky polomeru), `color`, `alpha`
- `"surface"` – povrch: `ground` (farby pôdy), `sky` (farba oblohy), `fog`
  (hmla), `light` (sila svetla), `sun_size`, `sky_body` + `sky_size` (čo visí
  na oblohe), `rocks` (počet kameňov), `craters` a `hills` (počet kráterov
  a kopcov), `sky_top` a `sky_horizon` (farba oblohy v zenite a pri obzore),
  `sun_glow` (farba žiary okolo Slnka – na Marse je modrastá)

Farby rozhrania (tlačidlá, panely) sú konštanty na začiatku `scripts/ui.gd`.

## 4. Odporúčaný postup

1. Raketa a astronaut (`visuals/`) – vidno ich najčastejšie.
2. Logo a portrét Astra.
3. Textúry planét, potom pôdy.
4. Odznaky (16) a ilustrácie kariet.

Po každom kroku spusti hru a pozri sa na obrazovku Autori – počítadlo rastie.
