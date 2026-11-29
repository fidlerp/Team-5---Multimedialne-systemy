# Malý astronóm

Edukačná hra o Slnečnej sústave pre žiakov základnej školy (Godot 4.3 alebo
novší, overené v 4.5). Spustenie: v Godote **Import** → `project.godot` → **F5**.

## Verzia 0.1 – základ mapy

Prvý návrh mapy Slnečnej sústavy: úvodná obrazovka a 3D mapa so Slnkom,
hviezdnym pozadím a raketou.

| Úloha | Čo je hotové |
|---|---|
| #79 Implementovať mapu Slnečnej sústavy | 3D scéna so Slnkom v strede a hviezdnym pozadím, kamera nad sústavou, priblíženie kolieskom myši |
| #52 Navrhnúť robota a vesmírnu loď | 3D model rakety (`visuals/rocket.tscn`) s plameňom pri lete, robot Astrom na úvodnej obrazovke |
| #53 Navrhnúť obrazovky a navigáciu | úvodná obrazovka s tlačidlami Hrať a Koniec |

Ovládanie: na mape klikni a drž – raketa letí za kurzorom. Koliesko myši mapu
priblíži.

Pripravujeme: planéty a ich dráhy, rozhovory s robotom, navigáciu na mape,
preskúmavanie planét.

## Štruktúra projektu

| Súbor | Úloha |
|---|---|
| `main.tscn`, `scripts/main.gd` | úvodná obrazovka a prechod na mapu |
| `scripts/solar_system.gd` | 3D mapa a riadenie rakety |
| `scripts/game.gd` | autoload `Game`: načíta texty a telesá z `data/` |
| `scripts/models.gd`, `visuals/` | 3D modely rakety a robota (upravuje grafik) |
| `scripts/astrom.gd` | robot Astrom nakreslený kódom |
| `scripts/ui.gd` | farby, tlačidlá a panely rozhrania |
| `data/texts.json` | texty v hre |
| `data/bodies.json` | telesá na mape (zatiaľ len Slnko) |

## Autori

Tím 5 – Multimediálne systémy. Základ kódu vznikol s pomocou AI asistenta
Claude a tím ho ďalej upravuje. Písmo Inter: SIL Open Font License
(`assets/fonts/LICENSE-Inter.txt`).
