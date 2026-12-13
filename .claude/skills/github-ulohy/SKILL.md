---
name: github-ulohy
description: Práca s úlohami (Issues) a boardom GitHub Project tímu – zistenie stavu, výber ďalšej úlohy, vytvorenie nového Issue bez duplicít, presun karty medzi stĺpcami (Backlog, To-Do, In progress, Testing, Done), zatvorenie úlohy, Pull Request na otestovanie a test/merge PR testerom. Použi pri „čo mám robiť ďalej“, „vytvor issue“, „presuň na Done“, „aký je stav boardu“, „otvor PR“, „otestuj PR #…“.
---

# Úlohy a board v GitHube

- Repozitár: `fidlerp/Team-5---Multimedialne-systemy`
- Project: „Téma 8 – Astronómia“, owner `fidlerp`, číslo `5`
  – https://github.com/users/fidlerp/projects/5
- Pole **Status**: Backlog → To-Do → In progress → Testing → Done
- Limit: In progress najviac 3 karty, Testing najviac 5.

Pravidlá (názvy `[KÓD] …`, kódy oblastí, súhlas používateľa) sú v `CLAUDE.md`.

## 0. Predpoklady

```
gh auth status
```
Výstup musí ukazovať prihlásenie a v scopes `project` aj `repo`.
Ak nie, požiadaj používateľa, nech spustí sám `gh auth login`
(alebo `gh auth refresh -s project`). **Nikdy nepýtaj tokeny ani kódy do chatu.**
Príkazy spúšťaj z koreňa repozitára (vtedy netreba `-R`).

## 1. Zisti stav (vždy ako prvé)

```
gh project item-list 5 --owner fidlerp --limit 200 --format json
gh issue list --state all --limit 200 --json number,title,state
```

Z `item-list` zhrň používateľovi tabuľku podľa stĺpcov (pole `status`)
a upozorni na:
- prekročený limit In progress,
- karty, ktoré podľa `git log` / CHANGELOG už sú hotové, ale sú v nižšom stĺpci,
- otvorené Issues, ktoré na boarde chýbajú.

Ak `gh` nefunguje, board je verejný – stav sa dá prečítať aj v prehliadači
na odkaze vyššie.

## 2. Vytvorenie nového Issue

1. Skontroluj duplicity – hľadaj podobný názov aj medzi zatvorenými:
   `gh issue list --state all --search "denník"`.
2. Zisti ďalšie voľné číslo kódu v oblasti (napr. existuje D01–D03 → nové je D04).
3. Navrhni používateľovi názov a popis, vytvor až po súhlase:
   ```
   gh issue create --title "[D04] Názov úlohy" --body "Cieľ: …

   Hotové, keď:
   - [ ] …
   - [ ] …

   Súvisí s: #74"
   ```
   Pri dlhšom popise zapíš text do súboru a použi `--body-file subor.md`
   (bezpečné pre diakritiku).
4. Workflow ho pridá na board do Backlogu sám – pre nové Issue
   **nevolaj `gh project item-add`** (skončí chybou „Content already exists“).
   Over o chvíľu cez `item-list`, že tam je.

Viac Issues naraz: najprv vypíš zoznam (suchý beh), po súhlase vytváraj
jedno po druhom a po každom over výsledok.

## 3. Presun karty medzi stĺpcami

Treba tri ID – projektu, poľa Status a možnosti (stĺpca). Zisti ich (menia sa len
pri zmene boardu, ale nepredpokladaj ich, vždy si ich načítaj):

```
gh project view 5 --owner fidlerp --format json --jq .id
gh project field-list 5 --owner fidlerp --format json
```
V `field-list` nájdi pole s `"name": "Status"` → jeho `id` a v `options`
`id` požadovaného stĺpca (napr. „Testing“).

ID karty (nie číslo Issue!) nájdi v `item-list` – položka, kde `content.number`
je číslo Issue, má vlastné `id` (začína `PVTI_`).

```
gh project item-edit --id <PVTI_…> --project-id <PVT_…> --field-id <PVTSSF_…> --single-select-option-id <id stĺpca>
```

Pred presunom povedz používateľovi, ktorú kartu kam presúvaš.
Ak by presun prekročil limit In progress (3), upozorni ho.

**Karta na boarde chýba** (Issue nemá položku v `item-list`, napr. vzniklo
pred zapnutím workflow): najprv ju pridaj – po súhlase – a z výstupu vezmi `id`:
```
gh project item-add 5 --owner fidlerp --url https://github.com/fidlerp/Team-5---Multimedialne-systemy/issues/<číslo> --format json
```
Pre nové Issues to nerob, tie pridá workflow.

## 4. Zatvorenie úlohy

- Najlepšie commitom alebo PR s `closes #číslo` – Issue sa zatvorí po zlúčení do `main`.
- Ručne: `gh issue close <číslo> --comment "Hotové vo verzii 0.3 (commit abc1234)."`
- Kartu potom presuň do **Done** (bod 3), ak to workflow neurobil sám.

## 5. Prepojenie práce s úlohami

- Vetva `feature/kratky-popis`, Pull Request do `main`.
- Commit začína značkou roly `[KOD]`, `[GFX]`, `[DATA]` alebo `[DOC]`
  (verzia hry: `[KOD] Verzia X.Y – …`), pravidlá v `CLAUDE.md`.
- Commit: `refs #číslo` počas práce, `closes #číslo` keď je hotová.
- Pred commitom over identitu: `git config user.name` a `git config user.email`.
  Ak sú prázdne, **nenastavuj ich sám** – povedz používateľovi a opýtaj sa,
  pod akým menom commitovať (každý commituje pod vlastným menom, `game/TIM.md`).
- Komentár k Issue o postupe: `gh issue comment <číslo> --body "…"`.

## 6. Pull Request – programátor (práca hotová)

Postup a pravidlá sú v `CLAUDE.md`, časť „Testovanie a merge“.

1. Skontroluj, čo ide do PR:
   ```
   git fetch origin
   git log --oneline origin/main..HEAD
   git diff origin/main...HEAD --stat
   ```
   Upozorni na súbory, ktoré tam nepatria (`.godot/`, exporty, osobné súbory).
2. Pripomeň aktualizáciu dokumentácie – ak ide o novú verziu, skill `nova-verzia`.
3. Priprav popis podľa `.github/pull_request_template.md`: čo sa zmenilo,
   `closes #…`, **konkrétne kroky na otestovanie** (čo kliknúť, čo má nastať).
   Zapíš ho do súboru, ukáž používateľovi a po súhlase:
   ```
   git push -u origin HEAD
   gh pr create --base main --title "[KOD] …" --body-file pr-popis.md
   ```
   Názov PR začína rovnakou značkou ako commity (`[KOD]`, `[GFX]`, `[DATA]`,
   `[DOC]`); pri viacerých rolách tou hlavnou.
   Pomocný súbor `pr-popis.md` potom zmaž (necommitovať).
4. Karty uzatváraných úloh presuň do **Testing** (bod 3) a povedz používateľovi,
   nech dá testerovi vedieť (číslo PR).

## 7. Pull Request – tester

1. Prehľad otvorených PR a detail:
   ```
   gh pr list
   gh pr view <číslo>
   gh pr diff <číslo>
   ```
   Vysvetli testerovi jednoducho, čo sa zmenilo a čo má skontrolovať
   (zoznam z PR + čo môže ovplyvniť zmena v kóde).
2. Prepnutie na vetvu PR (alebo v GitHub Desktop: Current branch):
   ```
   gh pr checkout <číslo>
   ```
   Tester spustí hru v Godote (F5) a prejde zoznam. Claude hru nespustí za neho.
3. Výsledok – vždy až na výslovný pokyn testera:
   - **OK:**
     ```
     gh pr review <číslo> --approve --body "Otestované: …"
     gh pr merge <číslo> --squash --delete-branch
     ```
     Over, že sa Issues zatvorili a karty sú v **Done**; ak nie, presuň ich.
   - **Chyba:**
     ```
     gh pr review <číslo> --request-changes --body-file zistenia.md
     ```
     Zistenia: kroky, čo sa malo stať, čo sa stalo. Kartu vráť do **In progress**.
4. Po teste sa vráť na `main` a stiahni novinky: `git switch main` a `git pull`.

Autor nemerguje vlastný PR (výnimka: drobné `[DOC]` úpravy).
Ak GitHub odmietne `--approve` vlastného PR, je to správne – musí to urobiť iný člen tímu.

## PowerShell (Windows) – ak treba skript

- Nepoužívaj premennú `$matches` (koliduje so špeciálnym `$Matches`).
- Výstup `gh` čítaj ako JSON (`--format json | ConvertFrom-Json`), nie parsovaním textu.
- Súbory čítaj a zapisuj v UTF-8, aby sa nepokazila diakritika.
- Najprv suchý beh (len výpis), až potom skutočné zmeny.
