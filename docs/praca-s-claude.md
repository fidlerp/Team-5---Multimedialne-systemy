# Práca s Claude v tíme

Claude (Claude Code) vie čítať a upravovať súbory v repozitári, spúšťať príkazy
a robiť commity. Aby každý z tímu pracoval s rovnakými pravidlami, sú v repe:

- **`CLAUDE.md`** – kontext projektu a pravidlá (Claude ho načíta vždy sám),
- **`.claude/skills/`** – tímové postupy (nová verzia, obsah, úlohy, dokumentácia).

## Prvé spustenie

1. Stiahni si najnovší stav: v GitHub Desktop **Fetch origin → Pull origin**
   (alebo `git pull`).
2. Nainštaluj Claude Code – návod: https://docs.claude.com/en/docs/claude-code/overview
   (potrebuješ účet Claude). Dá sa používať aj v desktopovej aplikácii Claude
   alebo vo VS Code.
3. Spusti ho v **koreňovom priečinku repozitára** (tam, kde je `CLAUDE.md`):
   ```
   cd Dokumenty\GitHub\Team-5---Multimedialne-systemy
   claude
   ```
4. Pre GitHub úlohy maj prihlásené GitHub CLI: `gh auth login`
   (prihlasuješ sa sám v prehliadači – tokeny nikomu neposielaj, ani Claudovi).

## Ako zadávať prácu

Píš po slovensky a konkrétne, ideálne s číslom úlohy z GitHub Projectu:

- „Pozri úlohu #12 a naprogramuj vesmírny denník podľa wireframu 08-dennik.png.“
- „Dopln do bodies.json pre Mars objavy: staršia predstava vs. čo zistili sondy.“
- „Uzavri verziu 0.3.“ → použije skill `nova-verzia`
- „Vyplň TDD podľa šablóny.“ → použije skill `dokumentacia`
- „Čo je v Projecte v stave To-Do?“ → použije skill `github-ulohy`
- „Vytvor issue na zvuky pri lete rakety.“ → skontroluje duplicity, navrhne názov, po súhlase vytvorí
- „Presuň #74 do Testing.“ → presunie kartu na boarde
- „Mám hotovo, priprav pull request.“ → skontroluje zmeny, napíše popis so zoznamom na otestovanie
- (tester) „Čo treba otestovať v PR #5?“ → vysvetlí zmeny a prepne vetvu; po teste „schváľ a zmerguj“

Pred commitom si pozri, čo Claude zmenil (GitHub Desktop ukáže rozdiely).
Hru po zmene vždy spusti v Godote (F5) a skontroluj.

## Pravidlá v tíme

- Pracuj na vlastnej vetve `feature/…`, do `main` cez Pull Request.
- Pull Request merguje **tester** po tom, čo hru vyskúšal – nie autor
  (postup v `CLAUDE.md`, časť „Testovanie a merge“).
- Na začiatku práce `git pull`, aby si nepracoval na starom stave.
- Keď Claude niečo urobí zle opakovane, oprav pravidlo v `CLAUDE.md` alebo
  v skille – pomôže to celému tímu.
- Osobné poznámky (čo práve robíš, tvoje preferencie) daj do `CLAUDE.local.md`
  – necommituje sa.
- Vlastný skill pre tvoju časť práce: návod v `.claude/skills/README.md`.
