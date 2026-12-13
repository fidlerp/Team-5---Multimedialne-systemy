"""Vygeneruje východiskové 3D scény do priečinka visuals/ (raketa, astronaut,
Astro, sonda). Spúšťa sa len raz na začiatku – potom už scény upravuje
grafik priamo v editore Godot. POZOR: opätovné spustenie prepíše jeho prácu!
    python3 tools/make_visuals.py --force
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
    s = "%.5f" % x
    s = s.rstrip("0").rstrip(".")
    return "0" if s in ("-0", "") else s

def mesh_lines(kind, p):
    if kind == "cyl":
        return "CylinderMesh", ["top_radius = %s" % f(p[0]), "bottom_radius = %s" % f(p[1]), "height = %s" % f(p[2])]
    if kind == "sphere":
        return "SphereMesh", ["radius = %s" % f(p[0]), "height = %s" % f(p[0] * 2)]
    if kind == "box":
        return "BoxMesh", ["size = Vector3(%s, %s, %s)" % tuple(f(v) for v in p)]
    if kind == "capsule":
        return "CapsuleMesh", ["radius = %s" % f(p[0]), "height = %s" % f(p[1])]
    raise ValueError(kind)

def scene(root, nodes):
    """nodes: dict(name, parent='.', kind=None, p=(), color=(r,g,b), pos, rot, unshaded, visible)"""
    res, body = [], []
    mats = {}
    n = 0
    for nd in nodes:
        kind = nd.get("kind")
        pos = nd.get("pos", (0, 0, 0)); rot = nd.get("rot", (0, 0, 0))
        M = basis(rot)
        tr = ", ".join(f(v) for v in list(M.flatten()) + list(pos))
        lines = ['[node name="%s" type="%s" parent="%s"]' % (nd["name"], "MeshInstance3D" if kind else "Node3D", nd.get("parent", "."))]
        if any(abs(v) > 1e-9 for v in pos) or any(abs(v) > 1e-9 for v in rot):
            lines.append("transform = Transform3D(%s)" % tr)
        if nd.get("visible") is False:
            lines.append("visible = false")
        if kind:
            key = (tuple(nd["color"]), bool(nd.get("unshaded")))
            if key not in mats:
                mid = "mat_%d" % (len(mats) + 1)
                mats[key] = mid
                m = ['[sub_resource type="StandardMaterial3D" id="%s"]' % mid]
                if key[1]:
                    m.append("shading_mode = 0")
                m.append("albedo_color = Color(%s, %s, %s, 1)" % tuple(f(v) for v in key[0]))
                m.append("roughness = 0.6")
                res.append("\n".join(m))
            n += 1
            gid = "mesh_%d" % n
            tname, props = mesh_lines(kind, nd["p"])
            res.append("\n".join(['[sub_resource type="%s" id="%s"]' % (tname, gid), 'material = SubResource("%s")' % mats[key]] + props))
            lines.append('mesh = SubResource("%s")' % gid)
        body.append("\n".join(lines))
    head = "[gd_scene load_steps=%d format=3]" % (len(res) + 1)
    return head + "\n\n" + "\n\n".join(res) + '\n\n[node name="%s" type="Node3D"]\n\n' % root + "\n\n".join(body) + "\n"

WHITE = (0.95, 0.96, 1.0); RED = (0.9, 0.22, 0.27); GLOW = (0.298, 0.788, 0.941)
LIGHT = (0.86, 0.9, 1.0); DARK = (0.62, 0.68, 0.86)

rocket = [
    dict(name="Body", kind="cyl", p=(0.16, 0.16, 0.8), color=WHITE),
    dict(name="TintNose", kind="cyl", p=(0.0, 0.16, 0.36), color=RED, pos=(0, 0.58, 0)),
    dict(name="Window", kind="sphere", p=(0.07,), color=GLOW, pos=(0.13, 0.15, 0), unshaded=True),
    dict(name="Flame", kind="cyl", p=(0.11, 0.0, 0.45), color=(1.0, 0.65, 0.1), pos=(0, -0.62, 0), unshaded=True, visible=False),
]
for i in range(3):
    a = math.radians(120 * i)
    rocket.append(dict(name="TintFin%d" % (i + 1), kind="box", p=(0.03, 0.3, 0.26), color=RED,
                       pos=(0.2 * math.sin(a), -0.3, 0.2 * math.cos(a)), rot=(0, 120 * i, 0)))

astronaut = []
for side, tag in ((-1.0, "L"), (1.0, "R")):
    astronaut += [
        dict(name="Leg" + tag, pos=(0.17 * side, 0.72, 0)),
        dict(name="Thigh", parent="Leg" + tag, kind="cyl", p=(0.13, 0.13, 0.7), color=WHITE, pos=(0, -0.35, 0)),
        dict(name="TintBoot", parent="Leg" + tag, kind="box", p=(0.26, 0.12, 0.36), color=RED, pos=(0, -0.68, -0.04)),
        dict(name="Arm" + tag, kind="cyl", p=(0.09, 0.09, 0.6), color=WHITE, pos=(0.42 * side, 1.12, 0)),
        dict(name="TintGlove" + tag, kind="sphere", p=(0.1,), color=RED, pos=(0.42 * side, 0.8, 0)),
    ]
astronaut += [
    dict(name="Torso", kind="capsule", p=(0.32, 0.95), color=WHITE, pos=(0, 1.12, 0)),
    dict(name="Backpack", kind="box", p=(0.46, 0.6, 0.22), color=(0.75, 0.78, 0.86), pos=(0, 1.18, 0.32)),
    dict(name="TintBadge", kind="box", p=(0.3, 0.12, 0.05), color=RED, pos=(0, 1.22, -0.3)),
    dict(name="Helmet", kind="sphere", p=(0.31,), color=WHITE, pos=(0, 1.74, 0)),
    dict(name="Visor", kind="sphere", p=(0.23,), color=(0.12, 0.14, 0.22), pos=(0, 1.75, -0.13)),
]

astro = [
    dict(name="Head", kind="box", p=(0.62, 0.46, 0.44), color=LIGHT),
    dict(name="Screen", kind="box", p=(0.5, 0.3, 0.04), color=(0.06, 0.09, 0.2), pos=(0, 0, -0.22)),
    dict(name="EyeL", kind="sphere", p=(0.055,), color=GLOW, pos=(-0.12, 0.03, -0.25), unshaded=True),
    dict(name="EyeR", kind="sphere", p=(0.055,), color=GLOW, pos=(0.12, 0.03, -0.25), unshaded=True),
    dict(name="Antenna", kind="cyl", p=(0.015, 0.015, 0.18), color=DARK, pos=(0, 0.32, 0)),
    dict(name="AntennaTip", kind="sphere", p=(0.05,), color=(1.0, 0.82, 0.4), pos=(0, 0.43, 0), unshaded=True),
    dict(name="EarL", kind="sphere", p=(0.07,), color=DARK, pos=(-0.34, 0, 0)),
    dict(name="EarR", kind="sphere", p=(0.07,), color=DARK, pos=(0.34, 0, 0)),
    dict(name="Body", kind="box", p=(0.36, 0.2, 0.28), color=DARK, pos=(0, -0.36, 0)),
    dict(name="Jet", kind="cyl", p=(0.1, 0.0, 0.16), color=GLOW, pos=(0, -0.56, 0), unshaded=True),
]

probe = [
    dict(name="Core", kind="box", p=(0.14, 0.14, 0.14), color=(0.9, 0.75, 0.3)),
    dict(name="PanelL", kind="box", p=(0.34, 0.012, 0.13), color=(0.2, 0.35, 0.85), pos=(-0.26, 0, 0)),
    dict(name="PanelR", kind="box", p=(0.34, 0.012, 0.13), color=(0.2, 0.35, 0.85), pos=(0.26, 0, 0)),
    dict(name="Dish", kind="cyl", p=(0.1, 0.02, 0.06), color=(0.95, 0.95, 0.95), pos=(0, 0.1, 0)),
]

if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    for fname, root, nodes in (("rocket", "Rocket", rocket), ("astronaut", "Astronaut", astronaut), ("astro", "Astro", astro), ("probe", "Probe", probe)):
        path = os.path.join(OUT, fname + ".tscn")
        if os.path.exists(path) and "--force" not in sys.argv:
            print("preskakujem (už existuje):", fname + ".tscn")
            continue
        open(path, "w", encoding="utf-8").write(scene(root, nodes))
        print("vytvorené:", fname + ".tscn")
