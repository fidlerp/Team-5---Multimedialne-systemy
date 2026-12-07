---
name: nova-verzia
description: Dokončenie novej verzie hry Malý astronóm – zvýši číslo verzie, doplní CHANGELOG, game/README.md, denník vývoja a pripraví commit. Použi, keď je hotová časť hry (napr. „uzavri verziu 0.3“, „zapíš, čo sme spravili“).
---

# Nová verzia hry

Postup, keď je hotová nová verzia (0.3, 0.4 …). Plán verzií je na konci
`docs/vyvoj/dennik-vyvoja.md`.

## 1. Zisti, čo sa zmenilo

- `git log` a `git diff` od posledného commitu s verziou (`[Hra] Verzia …`).
- Zisti čísla úloh z GitHub Projectu, ku ktorým zmeny patria. Ak ich nevieš,
  opýtaj sa – nevymýšľaj čísla.

## 2. Zvýš číslo verzie (na všetkých miestach)

- `game/project.godot` → `config/version="X.Y"` a `config/description`
- `game/data/texts.json` → `"version": "verzia X.Y"`
- hlavičkové komentáre skriptov, ktoré sa v tejto verzii zmenili

## 3. Doplň záznamy

1. **`game/CHANGELOG.md`** – nová sekcia navrch: `## X.Y – krátky názov`,
   odrážky s číslami úloh `(#79)`.
2. **`game/README.md`** – sekciu „Verzia …“ prepíš na novú verziu: tabuľka úloh,
   ovládanie, čo pripravujeme. Tabuľku súborov doplň o nové skripty a dáta.
3. **`docs/vyvoj/dennik-vyvoja.md`** – nový záznam navrch podľa šablóny na konci
   dokumentu + riadok do tabuľky „Prehľad verzií“. Dátum vo formáte `D. M. RRRR`.
   Ak sa zmenil plán ďalších verzií, uprav aj tabuľku plánu.
4. **Snímky obrazovky** – patria do `docs/vyvoj/obrazky/vX.Y-popis.png`.
   Claude ich sám neodfotí; vypíš, aké snímky má človek urobiť, a do denníka
   daj odkazy na tieto názvy.

## 4. Commit

```
[Hra] Verzia X.Y – krátky popis (refs #a #b)
```

Dokumentáciu (denník) môžeš dať do samostatného commitu `[DOC] Denník vývoja – verzia X.Y`.
Commit a push rob len keď to používateľ chce. Na `main` necommituj priamo,
ak tím pracuje cez vetvy a Pull Requesty.

## 5. Na záver povedz používateľovi

- ktoré úlohy v GitHub Projecte môže presunúť do **Testing** / **Done**,
- aké snímky obrazovky treba dorobiť,
- čo je ďalší krok podľa plánu verzií.
