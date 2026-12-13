"""Prehľad práce grafika: ktoré miesta v hre už majú vlastný obrázok/model.
    python3 tools/check_art.py
"""
import json, os
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ART = os.path.join(ROOT, "assets", "art")
IMG = (".png", ".jpg", ".jpeg", ".webp", ".svg")
MODEL = (".glb", ".gltf", ".tscn")

def load(n):
    return json.load(open(os.path.join(ROOT, "data", n), encoding="utf-8"))

def has(slot, exts):
    return any(os.path.exists(os.path.join(ART, slot + e)) for e in exts)

slots = [("ui/logo", "Logo hry", IMG), ("ui/astro", "Robot Astro", IMG)]
for b in load("bodies.json"):
    i = b["id"]
    slots.append(("planets/" + i, "Textúra: " + b["name"], IMG))
    if "surface" in b:
        slots.append(("surfaces/" + i, "Pôda: " + b["surface"]["name"], IMG))
    if "probe" in b:
        slots.append(("cards/probe_" + i, "Sonda: " + b["probe"]["name"], IMG))
    for n, f in enumerate(b.get("facts", []), 1):
        slots.append(("cards/fact_%s_%d" % (i, n), "Objav: " + f["title"], IMG))
for c in load("slovakia.json"):
    slots.append(("cards/sk_" + c["id"], "Slovenský kútik: " + c["title"], IMG))
for b in load("badges.json"):
    slots.append(("badges/" + b["id"], "Odznak: " + b["name"], IMG))
for r in load("rockets.json"):
    slots.append(("rockets/" + r["id"], "Raketa " + r["name"], IMG))
for m in ("rocket", "astronaut", "astro"):
    slots.append(("models/" + m, "3D model z Blenderu: " + m, MODEL))

done = 0
for slot, label, exts in slots:
    ok = has(slot, exts)
    done += ok
    print(("[x] " if ok else "[ ] ") + "assets/art/%-28s %s" % (slot, label))
print("\nHotovo: %d z %d miest." % (done, len(slots)))
