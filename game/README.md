# Malý astronóm

Edukačná hra o Slnečnej sústave pre žiakov základnej školy (Godot 4.3 alebo
novší, overené v 4.5). Spustenie: v Godote **Import** → `project.godot` → **F5**.

## Verzia 0.2 – planéty a prvé preskúmanie

Na mape pribudlo osem planét na svojich dráhach, robot Astro hráča privíta
a vedie a pri každej planéte sa dá otvoriť jej panel.

|Úloha|Čo je hotové|
|-|-|
|#79 Implementovať mapu Slnečnej sústavy|Slnko a 8 planét na kruhových dráhach (jednofarebné gule, Saturn s prstencom), štítky s menami|
|#48 Navrhnúť príbeh vesmírnej expedície|úvodný rozhovor s robotom Astrom a rady na mape|
|#49 Navrhnúť planetárne misie a postup hráča|tlačidlo Preskúmať pri planéte a panel planéty (typ, meno, krátky popis, poznámka robota)|

Ovládanie: na mape klikni a drž – raketa letí za kurzorom. Koliesko myši mapu
priblíži. Pri planéte klikni na **Preskúmať**, späť na mapu cez **Odletieť na mapu**.

Pripravujeme: objavy na planétach, sondy, kvízy, vesmírny denník, pristátie
na povrchu.

## Štruktúra projektu

|Súbor|Úloha|
|-|-|
|`main.tscn`, `scripts/main.gd`|úvodná obrazovka, mapa a panel planéty|
|`scripts/solar\_system.gd`|3D mapa a riadenie rakety|
|`scripts/surface.gd`|pristátie na povrchu planéty: vlastná kamera a hmla, otázniky, štít lode|
|`scripts/game.gd`|autoload `Game`: načíta texty a telesá z `data/`|
|`scripts/models.gd`, `visuals/`|3D modely rakety a robota (upravuje grafik)|
|`scripts/astro.gd`, `scripts/speech.gd`|robot Astro nakreslený kódom a jeho bublina s textom|
|`scripts/ui.gd`|farby, tlačidlá a panely rozhrania|
|`data/texts.json`|texty v hre|
|`data/bodies.json`|Slnko a planéty: veľkosť, dráha, farba, popis a poznámka robota|
|`data/planets/<id>.json`|podrobný obsah planéty: fakty, predstavy kedysi × dnes, sondy, kvíz, vety robota a pristátie na povrchu (`landing`, vzhľad povrchu v `landing.look`; zatiaľ `venus.json`, `mercury.json` a `mars.json`)|

## Autori

Tím 5 – Multimediálne systémy. 

