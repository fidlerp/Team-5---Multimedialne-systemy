"""Vygeneruje podrobnejšie 3D modely rakety a astronauta do visuals/.
    python3 tools/make_models.py            # oba modely
    python3 tools/make_models.py rocket     # len raketa

POZOR: prepíše visuals/rocket.tscn a visuals/astronaut.tscn. Ak si ich medzitým
upravil(a) v Godote, urob si najprv kópiu (alebo commit).

Pravidlá, ktoré hra očakáva (pozri GRAFIKA.md):
  raketa     – špic nahor (+Y), spodok v Y = -0,47, plameň je uzol "Flame"
  astronaut  – nohy v Y = 0, pozerá smerom -Z; "LegL", "LegR", "ArmL", "ArmR"
               sú kĺby, ktorými hra pri chôdzi hýbe
  časti s menom "Tint..." hra prefarbí na farbu rakety, ktorú si vybral hráč
"""
import os, sys, math
import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "visuals")


def basis(rot):
    rx, ry, rz = [math.radians(a) for a in rot]
    X = np.array([[1, 0, 0], [0, math.cos(rx), -math.sin(rx)], [0, math.sin(rx), math.cos(rx)]])
    Y = np.array([[math.cos(ry), 0, math.sin(ry)], [0, 1, 0], [-math.sin(ry), 0, math.cos(ry)]])
    Z = np.array([[math.cos(rz), -math.sin(rz), 0], [math.sin(rz), math.cos(rz), 0], [0, 0, 1]])
    return Y @ X @ Z          # Godot: poradie YXZ


def f(x):
    s = ("%.5f" % x).rstrip("0").rstrip(".")
    return "0" if s in ("-0", "") else s


def mesh_lines(kind, p):
    if kind == "cyl":
        return "CylinderMesh", ["top_radius = %s" % f(p[0]), "bottom_radius = %s" % f(p[1]), "height = %s" % f(p[2]), "radial_segments = 32", "rings = 1"]
    if kind == "sphere":
        return "SphereMesh", ["radius = %s" % f(p[0]), "height = %s" % f(p[0] * 2), "radial_segments = 32", "rings = 16"]
    if kind == "box":
        return "BoxMesh", ["size = Vector3(%s, %s, %s)" % tuple(f(v) for v in p)]
    if kind == "capsule":
        return "CapsuleMesh", ["radius = %s" % f(p[0]), "height = %s" % f(p[1]), "radial_segments = 24", "rings = 6"]
    if kind == "torus":
        return "TorusMesh", ["inner_radius = %s" % f(p[0]), "outer_radius = %s" % f(p[1]), "rings = 32", "ring_segments = 12"]
    if kind == "prism":     # trojuholníkový hranol; p = (šírka, výška, hrúbka, poloha vrcholu 0..1)
        return "PrismMesh", ["left_to_right = %s" % f(p[3]), "size = Vector3(%s, %s, %s)" % tuple(f(v) for v in p[:3])]
    raise ValueError(kind)


def M(color, rough=0.45, metal=0.0, unshaded=False, alpha=1.0, glow=0.0):
    """Materiál: farba, drsnosť, kovovosť, bez tieňovania, priehľadnosť, vlastné svetlo."""
    return (tuple(color), rough, metal, unshaded, alpha, glow)


def scene(root, nodes):
    res, body, mats, n = [], [], {}, 0
    for nd in nodes:
        kind = nd.get("kind")
        pos = nd.get("pos", (0, 0, 0)); rot = nd.get("rot", (0, 0, 0)); sc = nd.get("scale", (1, 1, 1))
        B = basis(rot) @ np.diag(sc)
        lines = ['[node name="%s" type="%s" parent="%s"]' % (nd["name"], "MeshInstance3D" if kind else "Node3D", nd.get("parent", "."))]
        if any(abs(v) > 1e-9 for v in list(pos) + list(rot)) or any(abs(v - 1) > 1e-9 for v in sc):
            lines.append("transform = Transform3D(%s)" % ", ".join(f(v) for v in list(B.flatten()) + list(pos)))
        if nd.get("visible") is False:
            lines.append("visible = false")
        if kind:
            key = nd["mat"]
            if key not in mats:
                mid = "mat_%d" % (len(mats) + 1)
                mats[key] = mid
                col, rough, metal, unshaded, alpha, glow = key
                m = ['[sub_resource type="StandardMaterial3D" id="%s"]' % mid]
                if alpha < 1.0:
                    m.append("transparency = 1")
                if unshaded:
                    m.append("shading_mode = 0")
                m.append("albedo_color = Color(%s, %s, %s, %s)" % (f(col[0]), f(col[1]), f(col[2]), f(alpha)))
                if metal > 0:
                    m.append("metallic = %s" % f(metal))
                m.append("roughness = %s" % f(rough))
                if glow > 0:
                    m += ["emission_enabled = true", "emission = Color(%s, %s, %s, 1)" % tuple(f(v) for v in col), "emission_energy_multiplier = %s" % f(glow)]
                res.append("\n".join(m))
            n += 1
            gid = "mesh_%d" % n
            tname, props = mesh_lines(kind, nd["p"])
            res.append("\n".join(['[sub_resource type="%s" id="%s"]' % (tname, gid), 'material = SubResource("%s")' % mats[key]] + props))
            lines.append('mesh = SubResource("%s")' % gid)
        body.append("\n".join(lines))
    head = "[gd_scene load_steps=%d format=3]" % (len(res) + 1)
    return head + "\n\n" + "\n\n".join(res) + '\n\n[node name="%s" type="Node3D"]\n\n' % root + "\n\n".join(body) + "\n"


# --- materiály -------------------------------------------------------------------
WHITE = M((0.96, 0.97, 1.0), 0.32, 0.05)
SUIT = M((0.95, 0.96, 0.99), 0.55)
TINT = M((0.9, 0.22, 0.27), 0.4)                 # hra prefarbí (uzly Tint...)
STEEL = M((0.55, 0.6, 0.68), 0.3, 0.7)
DARK = M((0.16, 0.18, 0.24), 0.45, 0.5)
GOLD = M((0.95, 0.75, 0.3), 0.3, 0.8)
GLASS = M((0.35, 0.85, 1.0), 0.1, 0.0, False, 1.0, 1.4)
VISOR = M((0.07, 0.1, 0.2), 0.08, 0.85)
SHINE = M((1.0, 1.0, 1.0), 0.5, 0.0, True, 0.75)
GREY = M((0.72, 0.76, 0.84), 0.5, 0.1)
RUBBER = M((0.2, 0.22, 0.28), 0.8)
FLAME_OUT = M((1.0, 0.5, 0.08), 0.5, 0.0, True, 0.85)
FLAME_IN = M((1.0, 0.92, 0.55), 0.5, 0.0, True, 1.0)


def led(color):
    return M(color, 0.5, 0.0, True)


# --- raketa ----------------------------------------------------------------------
rocket = [
    dict(name="Body", kind="cyl", p=(0.17, 0.17, 0.6), mat=WHITE),
    dict(name="Shoulder", kind="cyl", p=(0.125, 0.17, 0.14), mat=WHITE, pos=(0, 0.37, 0)),
    dict(name="TintNose", kind="sphere", p=(0.125,), mat=TINT, pos=(0, 0.44, 0), scale=(1, 2.45, 1)),
    dict(name="NoseTip", kind="sphere", p=(0.022,), mat=GOLD, pos=(0, 0.75, 0)),
    dict(name="Antenna", kind="cyl", p=(0.004, 0.008, 0.07), mat=STEEL, pos=(0, 0.775, 0)),
    dict(name="TintBandTop", kind="cyl", p=(0.174, 0.174, 0.045), mat=TINT, pos=(0, 0.27, 0)),
    dict(name="RingTop", kind="cyl", p=(0.176, 0.176, 0.012), mat=GOLD, pos=(0, 0.302, 0)),
    dict(name="TintBandLow", kind="cyl", p=(0.174, 0.174, 0.05), mat=TINT, pos=(0, -0.2, 0)),
    dict(name="Skirt", kind="cyl", p=(0.17, 0.125, 0.08), mat=DARK, pos=(0, -0.34, 0)),
    dict(name="Nozzle", kind="cyl", p=(0.07, 0.115, 0.09), mat=STEEL, pos=(0, -0.425, 0)),
    dict(name="NozzleGlow", kind="cyl", p=(0.1, 0.1, 0.006), mat=M((1.0, 0.55, 0.15), 0.5, 0, True), pos=(0, -0.468, 0)),
    dict(name="Flame", pos=(0, -0.47, 0), visible=False),
    dict(name="FlameOuter", parent="Flame", kind="cyl", p=(0.1, 0.0, 0.5), mat=FLAME_OUT, pos=(0, -0.25, 0)),
    dict(name="FlameInner", parent="Flame", kind="cyl", p=(0.055, 0.0, 0.3), mat=FLAME_IN, pos=(0, -0.15, 0)),
]
for i in range(3):
    fin = "Fin%d" % (i + 1)
    rocket += [
        dict(name=fin, rot=(0, 120 * i, 0)),
        dict(name="Tint" + fin, parent=fin, kind="prism", p=(0.24, 0.36, 0.035, 0.0), mat=TINT, pos=(0.275, -0.29, 0)),
        dict(name="Foot", parent=fin, kind="capsule", p=(0.028, 0.12), mat=DARK, pos=(0.375, -0.41, 0)),
    ]
    win = "Window%d" % (i + 1)
    rocket += [
        dict(name=win, rot=(0, 120 * i + 60, 0)),
        dict(name="Frame", parent=win, kind="torus", p=(0.045, 0.07), mat=GOLD, pos=(0.163, 0.08, 0), rot=(0, 0, 90), scale=(1, 0.6, 1)),
        dict(name="Glass", parent=win, kind="sphere", p=(0.05,), mat=GLASS, pos=(0.158, 0.08, 0), scale=(0.45, 1, 1)),
        dict(name="Rivet", parent=win, kind="sphere", p=(0.012,), mat=STEEL, pos=(0.17, -0.08, 0)),
    ]

# --- astronaut -------------------------------------------------------------------
astronaut = []
for side, tag in ((-1.0, "L"), (1.0, "R")):
    leg, arm = "Leg" + tag, "Arm" + tag
    astronaut += [
        dict(name=leg, pos=(0.17 * side, 0.72, 0)),
        dict(name="Thigh", parent=leg, kind="capsule", p=(0.145, 0.62), mat=SUIT, pos=(0, -0.3, 0)),
        dict(name="Knee", parent=leg, kind="cyl", p=(0.15, 0.15, 0.07), mat=GREY, pos=(0, -0.3, 0)),
        dict(name="TintBoot", parent=leg, kind="capsule", p=(0.15, 0.44), mat=TINT, pos=(0, -0.58, -0.06), rot=(90, 0, 0), scale=(1, 1, 0.8)),
        dict(name="Sole", parent=leg, kind="box", p=(0.27, 0.06, 0.4), mat=RUBBER, pos=(0, -0.69, -0.06)),
        dict(name=arm, pos=(0.41 * side, 1.4, 0), rot=(0, 0, 9 * side)),
        dict(name="TintShoulder", parent=arm, kind="sphere", p=(0.14,), mat=TINT),
        dict(name="Sleeve", parent=arm, kind="capsule", p=(0.1, 0.6), mat=SUIT, pos=(0, -0.28, 0)),
        dict(name="Cuff", parent=arm, kind="cyl", p=(0.108, 0.108, 0.06), mat=GREY, pos=(0, -0.49, 0)),
        dict(name="TintGlove", parent=arm, kind="sphere", p=(0.118,), mat=TINT, pos=(0, -0.6, 0)),
        dict(name="TintEar" + tag, kind="cyl", p=(0.08, 0.08, 0.07), mat=TINT, pos=(0.325 * side, 1.8, 0.02), rot=(0, 0, 90)),
        dict(name="Tank" + tag, kind="capsule", p=(0.085, 0.52), mat=STEEL, pos=(0.13 * side, 1.2, 0.47)),
    ]
astronaut += [
    dict(name="Hips", kind="sphere", p=(0.3,), mat=SUIT, pos=(0, 0.8, 0), scale=(1, 0.62, 0.95)),
    dict(name="TintBelt", kind="cyl", p=(0.315, 0.315, 0.07), mat=TINT, pos=(0, 0.9, 0)),
    dict(name="Buckle", kind="box", p=(0.1, 0.08, 0.04), mat=GOLD, pos=(0, 0.9, -0.31)),
    dict(name="Torso", kind="capsule", p=(0.33, 0.9), mat=SUIT, pos=(0, 1.15, 0)),
    dict(name="ChestPanel", kind="box", p=(0.32, 0.2, 0.06), mat=GREY, pos=(0, 1.2, -0.31)),
    dict(name="LedRed", kind="sphere", p=(0.028,), mat=led((1.0, 0.3, 0.3)), pos=(-0.09, 1.22, -0.345)),
    dict(name="LedYellow", kind="sphere", p=(0.028,), mat=led((1.0, 0.85, 0.3)), pos=(0, 1.22, -0.345)),
    dict(name="LedGreen", kind="sphere", p=(0.028,), mat=led((0.4, 0.95, 0.5)), pos=(0.09, 1.22, -0.345)),
    dict(name="Display", kind="box", p=(0.2, 0.035, 0.02), mat=led((0.3, 0.8, 0.95)), pos=(0, 1.155, -0.34)),
    dict(name="TintBadge", kind="box", p=(0.34, 0.05, 0.05), mat=TINT, pos=(0, 1.37, -0.285)),
    dict(name="Backpack", kind="box", p=(0.5, 0.62, 0.24), mat=GREY, pos=(0, 1.2, 0.33)),
    dict(name="PackTop", kind="cyl", p=(0.12, 0.12, 0.5), mat=GREY, pos=(0, 1.51, 0.33), rot=(0, 0, 90)),
    dict(name="AntennaRod", kind="cyl", p=(0.01, 0.014, 0.42), mat=STEEL, pos=(0.2, 1.78, 0.36)),
    dict(name="AntennaLight", kind="sphere", p=(0.04,), mat=led((1.0, 0.35, 0.3)), pos=(0.2, 2.0, 0.36)),
    dict(name="Collar", kind="cyl", p=(0.23, 0.26, 0.09), mat=STEEL, pos=(0, 1.56, 0)),
    dict(name="Helmet", kind="sphere", p=(0.34,), mat=WHITE, pos=(0, 1.8, 0)),
    dict(name="Visor", kind="sphere", p=(0.26,), mat=VISOR, pos=(0, 1.8, -0.135), scale=(1.02, 0.86, 1)),
    dict(name="VisorShine", kind="sphere", p=(0.05,), mat=SHINE, pos=(-0.1, 1.885, -0.36), scale=(1.3, 0.7, 0.3)),
    dict(name="VisorShine2", kind="sphere", p=(0.022,), mat=SHINE, pos=(-0.015, 1.835, -0.388), scale=(1, 1, 0.3)),
    dict(name="HelmetLight", kind="box", p=(0.1, 0.04, 0.05), mat=led((1.0, 0.95, 0.75)), pos=(0, 2.1, -0.12)),
]

JOBS = {"rocket": ("Rocket", rocket), "astronaut": ("Astronaut", astronaut)}

if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    for name in (sys.argv[1:] or list(JOBS)):
        root, nodes = JOBS[name]
        open(os.path.join(OUT, name + ".tscn"), "w", encoding="utf-8").write(scene(root, nodes))
        print("vytvorené: visuals/%s.tscn (%d častí)" % (name, len(nodes)))
