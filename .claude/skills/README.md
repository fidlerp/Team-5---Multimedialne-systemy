# Tímové skills pre Claude

Skill je priečinok so súborom `SKILL.md` – návod, ako robiť jednu opakovanú vec
v našom projekte. Claude ho použije sám, keď úloha sedí na jeho popis
(`description`), alebo ho zavoláš priamo cez `/nazov-skillu`.

Všetko v `.claude/skills/` je v gite, takže po `git pull` ich má každý v tíme.

## Aktuálne skills

| Skill | Na čo | Kto ho najviac použije |
|---|---|---|
| `nova-verzia` | uzavretie verzie hry: číslo verzie, CHANGELOG, README, denník vývoja, commit | programátori |
| `obsah-hry` | texty o planétach, objavy, sondy, kvízy, slovenské osobnosti | obsah / odborná kontrola |
| `github-ulohy` | stav úloh, nové Issues bez duplicít, prepojenie commitov | scrum master, všetci |
| `dokumentacia` | GDD, ADD, TDD podľa šablón, prezentácia, trailer, splash | dokumentácia |
| `_vzor` | prázdna šablóna pre nový skill | – |

## Pridanie vlastného skillu

Každý si môže pridať skill pre svoju časť práce (grafika, zvuk, export, testovanie…).

1. Skopíruj `_vzor/` do nového priečinka, napr. `.claude/skills/grafika-sprity/`.
2. V `SKILL.md` vyplň `name` (rovnaký ako názov priečinka, malé písmená a pomlčky)
   a `description` – jedna-dve vety **kedy** sa má použiť. Podľa toho ho Claude vyberá.
3. Pod hlavičku napíš postup tak, ako by si ho vysvetlil novému členovi tímu:
   kde sú súbory, aké pravidlá platia, čo skontrolovať na konci.
4. Commit: `[Nástroje] Skill grafika-sprity`, Pull Request do `main`.

Tipy:
- Jeden skill = jedna činnosť. Radšej dva krátke ako jeden dlhý.
- Pravidlá, ktoré platia pre celý projekt, nepatria do skillu, ale do `CLAUDE.md`.
- Skill, ktorý je len pre teba (napr. tvoje osobné nastavenia), daj do
  `~/.claude/skills/` vo svojom počítači, nie do repa.
