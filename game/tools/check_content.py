"""Kontrola obsahu hry. Spusti po úprave súborov v priečinku data/:
    python3 tools/check_content.py
Nájde preklepy v JSON, chýbajúce texty a chyby v otázkach."""
import json, os, re, sys, glob

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SHOW_KINDS = ["moons"]      # hodnoty kľúča "show" pri objave (surface.gd, show_sky)
errors = []

def load(name):
    path = os.path.join(ROOT, "data", name)
    try:
        with open(path, encoding="utf-8") as f:
            return json.load(f)
    except Exception as e:
        errors.append(f"{name}: {e}")
        return None

texts = load("texts.json") or {}
bodies = load("bodies.json") or []
sk = load("slovakia.json") or []
cons = load("constellations.json") or []
badges = load("badges.json") or []
rockets = load("rockets.json") or []

sk_ids = {c["id"] for c in sk}
body_ids = set()
for b in bodies:
    bid = b.get("id", "?")
    if bid in body_ids:
        errors.append(f"bodies.json: id '{bid}' je tam dvakrát")
    body_ids.add(bid)
    for key in ("name", "radius", "texture", "facts", "quiz"):
        if key not in b:
            errors.append(f"bodies.json/{bid}: chýba '{key}'")
    for i, q in enumerate(b.get("quiz", [])):
        opts = q.get("options", [])
        if len(opts) < 2:
            errors.append(f"bodies.json/{bid}: otázka {i + 1} má málo odpovedí")
        if not (0 <= int(q.get("correct", -1)) < len(opts)):
            errors.append(f"bodies.json/{bid}: otázka {i + 1} má zlé číslo správnej odpovede (počíta sa od 0)")
        for key in ("q", "hint", "explain"):
            if not q.get(key):
                errors.append(f"bodies.json/{bid}: otázka {i + 1} nemá '{key}'")
    # voliteľný kľúč objavu "show" – čo sa po nájdení ukáže na oblohe povrchu
    for i, f in enumerate(b.get("facts", [])):
        show = f.get("show")
        if show is None:
            continue
        if show not in SHOW_KINDS:
            errors.append(f"bodies.json/{bid}: objav {i + 1} má neznáme 'show': '{show}' (povolené: {', '.join(SHOW_KINDS)})")
        elif show == "moons" and not b.get("moons"):
            errors.append(f"bodies.json/{bid}: objav {i + 1} má 'show': 'moons', ale teleso nemá pole 'moons'")
        elif "sky_" + show not in texts:
            errors.append(f"bodies.json/{bid}: objav {i + 1} – chýba text 'sky_{show}' v texts.json")
        if "surface" not in b:
            errors.append(f"bodies.json/{bid}: objav {i + 1} má 'show', ale na telese sa nedá pristáť")
    for m in b.get("missions", []):
        if "mission_" + m not in texts:
            errors.append(f"bodies.json/{bid}: pokus '{m}' nemá text 'mission_{m}' v texts.json")
    dd = b.get("surface", {}).get("dust_devils")
    if dd is not None and (not isinstance(dd, int) or isinstance(dd, bool) or not 0 <= dd <= 5):
        errors.append(f"bodies.json/{bid}: surface.dust_devils má byť celé číslo 0–5 (je {dd!r})")
    sb = b.get("surface", {}).get("sky_body")
    if sb and sb not in [x.get("id") for x in bodies]:
        errors.append(f"bodies.json/{bid}: surface.sky_body '{sb}' nie je známe teleso")
    for c in b.get("sk", []):
        if c not in sk_ids:
            errors.append(f"bodies.json/{bid}: karta '{c}' nie je v slovakia.json")
    # prelet cez prstence (verzia 0.4): len teleso s "rings"; záverečné slová Astra
    if b.get("ring_flight"):
        if b.get("ring_flight") is not True:
            errors.append(f"bodies.json/{bid}: 'ring_flight' má byť true (alebo chýbať)")
        if not b.get("rings"):
            errors.append(f"bodies.json/{bid}: 'ring_flight' bez 'rings' – teleso nemá prstence")
        for n in (1, 2):
            if f"ring_end_{n}_{bid}" not in texts:
                errors.append(f"bodies.json/{bid}: chýba text 'ring_end_{n}_{bid}' v texts.json")

for c in cons:
    n = len(c.get("stars", []))
    if c.get("name") not in c.get("options", []):
        errors.append(f"constellations.json/{c.get('id')}: správny názov nie je medzi možnosťami")
    for pair in c.get("extra", []):
        if max(pair) >= n:
            errors.append(f"constellations.json/{c.get('id')}: čiara {pair} ukazuje na neexistujúcu hviezdu")

counts = {"con:": len(cons), "probe:": sum(1 for b in bodies if "probe" in b), "sk:": len(sk)}
for b in badges:
    r = b.get("rule", {})
    if r.get("type") == "body" and r.get("id") not in body_ids:
        errors.append(f"badges.json/{b.get('id')}: neznáme teleso '{r.get('id')}'")
    if r.get("type") == "count" and r.get("prefix") in counts and int(r.get("n", 0)) > counts[r["prefix"]]:
        errors.append(f"badges.json/{b.get('id')}: žiada {r.get('n')}, ale v hre je len {counts[r['prefix']]} – odznak by sa nedal získať")

used = set()
for path in glob.glob(os.path.join(ROOT, "scripts", "*.gd")):
    src = open(path, encoding="utf-8").read()
    used |= set(re.findall(r'Game\.t\("([a-z_0-9]+)"[,)]', src))
    used |= set(re.findall(r'"key": "([a-z_0-9]+)"', src))
    used |= set(re.findall(r'"(ph_[a-z_]+)"', src))
    used |= set(re.findall(r'"(cmp_col_[a-z_]+)"', src))
used |= {f"ring_end_{n}_{b.get('id')}" for b in bodies if b.get("ring_flight") for n in (1, 2)}
used |= {"cmp_tab_" + t for t in ("size", "distance", "table")} | {"cmp_note_" + t for t in ("size", "distance", "table")}
used |= {"dn_task_night", "dn_task_day", "settings_sound_muted", "settings_sound_no_files"} | {"journal_tab_" + t for t in ("bodies", "probes", "sk", "badges")}
used |= {"sky_" + k for k in SHOW_KINDS}      # Game.t("sky_" + kind) v main.gd
for k in sorted(used):
    if k not in texts:
        errors.append(f"texts.json: chýba text '{k}'")
unused = sorted(set(texts) - used - {k for k in texts if k.startswith("mission_")})

if errors:
    print("NÁJDENÉ CHYBY:")
    for e in errors:
        print("  -", e)
    sys.exit(1)
print(f"V poriadku: {len(bodies)} telies, {sum(len(b.get('facts', [])) for b in bodies)} objavov, "
      f"{sum(len(b.get('quiz', [])) for b in bodies)} otázok, {len(cons)} súhvezdí, {len(sk)} slovenských kariet, "
      f"{len(badges)} odznakov, {len(texts)} textov.")
if unused:
    print("Nepoužité texty (neprekážajú):", ", ".join(unused))
