"""Malý astronóm – 2D grafika: odznaky, ilustrácie kariet, logo, portrét Astra
a obrázky rakiet. Všetko sa kreslí z dát hry (farby z data/*.json, textúry
planét z assets/art/planets/, písmo Inter), takže to ladí so zvyškom hry.

    python3 tools/make_2d.py                   # všetko, čo ešte chýba
    python3 tools/make_2d.py badges logo       # len vybrané skupiny
    python3 tools/make_2d.py cards --force     # prepíše aj existujúce súbory

Skupiny: badges, cards, logo, astro, rockets
Potrebuje: pip install numpy pillow

Súbory, ktoré už existujú, skript NEPREPÍŠE (bez --force) – ručne upravené
obrázky sú teda v bezpečí. Výsledok si môžeš ďalej dokresliť v Krite / GIMPe.

Štýl sa dá meniť konštantami v časti NASTAVENIA ŠTÝLU nižšie.
"""
import os, sys, json, math, random, zlib
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ART = os.path.join(ROOT, "assets", "art")
DATA = os.path.join(ROOT, "data")
FONT_BOLD = os.path.join(ROOT, "assets", "fonts", "Inter-Bold.otf")
FONT_REG = os.path.join(ROOT, "assets", "fonts", "Inter-Regular.otf")
SS = 4                      # kreslí sa 4× väčšie a zmenší sa (hladké okraje)

# --- NASTAVENIA ŠTÝLU ---------------------------------------------------------
BG = "0B1026"               # tmavomodré pozadie hry
PANEL = "141B3E"            # farba panelov
TEXT = "F1F4FF"
YELLOW = "FFD166"           # objavy
CYAN = "4CC9F0"             # Slovenský kútik, Astro
GREEN = "7AE582"            # sondy
SK = ["FFFFFF", "0B4EA2", "EE1C25"]   # slovenská trikolóra
LOGO_STYLE = "orbita"        # vzhľad loga: planeta, orbita alebo dva_riadky
LIGHT = (-0.55, -0.45, 0.70)          # odkiaľ svieti Slnko na planéty (x vpravo, y dole, z k nám)

FORCE = "--force" in sys.argv


# =============================================================================
#  pomocné funkcie
# =============================================================================

def rgb(h, a=255):
    h = h.lstrip("#")
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), a)


def mix(c1, c2, t):
    return tuple(int(c1[i] + (c2[i] - c1[i]) * t) for i in range(len(c1)))


def seed_of(*parts):
    return zlib.crc32("|".join(str(p) for p in parts).encode("utf-8"))


def load(name):
    with open(os.path.join(DATA, name), encoding="utf-8") as f:
        return json.load(f)


def font(size, bold=True):
    return ImageFont.truetype(FONT_BOLD if bold else FONT_REG, size)


def save(img, rel):
    path = os.path.join(ART, rel)
    if os.path.exists(path) and not FORCE:
        print("  preskakujem (už existuje):", rel)
        return False
    os.makedirs(os.path.dirname(path), exist_ok=True)
    img.save(path)
    print("  uložené:", rel)
    return True


def layer(w, h):
    """Priehľadná vrstva na kreslenie vo zväčšení SS."""
    return Image.new("RGBA", (w * SS, h * SS), (0, 0, 0, 0))


def down(img, w, h):
    return img.resize((w, h), Image.LANCZOS)


def blur(img, r):
    return img.filter(ImageFilter.GaussianBlur(r))


def texture(name):
    for p in (os.path.join(ART, "planets", name + ".png"), os.path.join(ROOT, "assets", name + ".png")):
        if os.path.exists(p):
            return Image.open(p).convert("RGBA")
    return None


# =============================================================================
#  planéty z textúr
# =============================================================================

def sphere(tex, d, rot=0.0, tilt=0.0, emissive=False, atmos=None, clouds=None, light=LIGHT):
    """Vyrenderuje guľu s textúrou (mapa 2:1) ako obrázok d×d s priehľadným okolím."""
    n = d * 2
    ys, xs = np.mgrid[0:n, 0:n]
    x = (xs + 0.5) / n * 2 - 1
    y = (ys + 0.5) / n * 2 - 1
    r2 = x * x + y * y
    inside = r2 <= 1.0
    z = np.sqrt(np.clip(1 - r2, 0, 1))
    # sklon osi otáča obraz okolo osi pohľadu
    t = math.radians(tilt)
    xr = x * math.cos(t) + y * math.sin(t)
    yr = -x * math.sin(t) + y * math.cos(t)
    lat = np.arcsin(np.clip(-yr, -1, 1))
    lon = np.arctan2(xr, z) + rot
    tw, th = tex.size
    u = ((lon / (2 * np.pi) + 0.5) % 1.0 * (tw - 1)).astype(int)
    v = ((0.5 - lat / np.pi) * (th - 1)).clip(0, th - 1).astype(int)
    src = np.asarray(tex, dtype=np.float32)
    col = src[v, u, :3]
    if clouds is not None:
        cw, ch = clouds.size
        cs = np.asarray(clouds, dtype=np.float32)
        cu = ((lon / (2 * np.pi) + 0.5 + 0.03) % 1.0 * (cw - 1)).astype(int)
        cv = ((0.5 - lat / np.pi) * (ch - 1)).clip(0, ch - 1).astype(int)
        ca = cs[cv, cu, 3:4] / 255.0
        col = col * (1 - ca) + cs[cv, cu, :3] * ca
    if emissive:
        shade = (0.72 + 0.28 * z)[..., None]
        col = np.clip(col * shade * 1.08, 0, 255)
    else:
        L = np.array(light, dtype=np.float32)
        L = L / np.linalg.norm(L)
        lam = np.clip(x * L[0] + y * L[1] + z * L[2], 0, 1)
        shade = (0.16 + 0.95 * lam)[..., None]
        col = col * shade
        if atmos is not None:
            a = np.array(rgb(atmos)[:3], dtype=np.float32)
            rim = ((1 - z) ** 2.2 * (0.25 + 0.75 * lam))[..., None] * 0.9
            col = col * (1 - rim) + a * rim
    alpha = np.clip((1 - np.sqrt(r2)) * n * 0.5, 0, 1) * 255
    out = np.dstack([np.clip(col, 0, 255), np.where(inside, alpha, 0)]).astype(np.uint8)
    return Image.fromarray(out, "RGBA").resize((d, d), Image.LANCZOS)


def rings_img(body, R, incl=22.0, tilt=0.0, half="back"):
    """Prstence planéty s polomerom R (px), pohľad šikmo zhora. half: back/front."""
    specs = body.get("rings", [])
    lo = min(s["inner"] for s in specs)
    hi = max(s["outer"] for s in specs)
    strip = texture(body["id"] + "_rings")
    size = int(R * hi * 2) + 4
    n = size
    ys, xs = np.mgrid[0:n, 0:n]
    x = (xs + 0.5 - n / 2) / R
    y = (ys + 0.5 - n / 2) / R
    t = math.radians(tilt)
    xr = x * math.cos(t) + y * math.sin(t)
    yr = -x * math.sin(t) + y * math.cos(t)
    yy = yr / math.sin(math.radians(incl))
    rho = np.sqrt(xr * xr + yy * yy)
    out = np.zeros((n, n, 4), dtype=np.float32)
    if strip is not None:
        sa = np.asarray(strip, dtype=np.float32)
        sw = sa.shape[1]
        u = ((rho - lo) / (hi - lo) * (sw - 1)).clip(0, sw - 1).astype(int)
        px = sa[sa.shape[0] // 2, u]
        mask = (rho >= lo) & (rho <= hi)
        out[mask] = px[mask]
    else:
        for s in specs:
            m = (rho >= s["inner"]) & (rho <= s["outer"])
            c = rgb(s["color"])
            out[m] = (c[0], c[1], c[2], 255 * s.get("alpha", 0.7))
    keep = (yr < 0) if half == "back" else (yr >= 0)
    out[~keep] = 0
    # tieň planéty na prstencoch (za planétou)
    if half == "back":
        out[(np.sqrt(x * x + y * y) < 1.0)] = 0
    return Image.fromarray(out.clip(0, 255).astype(np.uint8), "RGBA")


def planet(body, d, rot=0.0):
    """Celá planéta s prstencami a žiarou; vráti obrázok a polohu stredu v ňom."""
    bid = body["id"]
    tilt = {"uranus": 82.0, "saturn": -18.0, "jupiter": -3.0, "neptune": -20.0,
            "earth": -23.0, "mars": -20.0}.get(bid, 0.0)
    tex = texture(bid) or texture("earth")
    atmos = {"earth": "8FC8FF", "venus": "FFE2A6", "neptune": "8FB4FF",
             "uranus": "D4FBFF", "mars": "FFB08A", "jupiter": "F3E0C4", "saturn": "F5E8C4"}.get(bid)
    clouds = texture("earth_clouds") if bid == "earth" else None
    ball = sphere(tex, d, rot=rot, tilt=tilt, emissive=(bid == "sun"), atmos=atmos, clouds=clouds)
    if not body.get("rings"):
        if bid == "sun":
            size = int(d * 1.7)
            img = Image.new("RGBA", (size, size), (0, 0, 0, 0))
            g = Image.new("RGBA", (size, size), (0, 0, 0, 0))
            dg = ImageDraw.Draw(g)
            c = size / 2
            for k, a in ((0.62, 90), (0.75, 50), (0.85, 25)):
                rr = d / 2 / 0.62 * k
                dg.ellipse([c - rr, c - rr, c + rr, c + rr], fill=(255, 170, 40, a))
            img.alpha_composite(blur(g, d * 0.08))
            img.alpha_composite(ball, (int(c - d / 2), int(c - d / 2)))
            return img, (c, c)
        return ball, (d / 2, d / 2)
    R = d / 2
    ring_tilt = tilt if bid != "uranus" else 82.0
    back = rings_img(body, R, incl=24 if bid == "saturn" else 70, tilt=ring_tilt, half="back")
    front = rings_img(body, R, incl=24 if bid == "saturn" else 70, tilt=ring_tilt, half="front")
    size = back.size[0]
    img = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    c = size / 2
    img.alpha_composite(back)
    img.alpha_composite(ball, (int(c - R), int(c - R)))
    img.alpha_composite(front)
    return img, (c, c)


def moon(d, rot=0.0):
    tex = texture("moon")                                 # assets/art/planets/moon.png
    p = os.path.join(ART, "surfaces", "earth.png")       # náhrada: pôda Mesiaca
    if tex is None and os.path.exists(p):
        tex = Image.open(p).convert("RGBA").resize((1024, 512))
    if tex is None:
        tex = Image.new("RGBA", (64, 32), (170, 170, 170, 255))
    return sphere(tex, d, rot=rot)


# =============================================================================
#  slovenská vlajka (trikolóra + zjednodušený štátny znak)
# =============================================================================

def sk_shield(h):
    """Zjednodušený slovenský znak výšky h px (už vo zväčšení): červený štít,
    biely dvojkríž, modré trojvršie, biely okraj."""
    w = h * 0.82
    W, H = int(w) + 8, int(h) + 8
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ox, oy = 4, 4
    def shield_pts(inset):
        pts = [(ox + inset, oy + inset), (ox + w - inset, oy + inset), (ox + w - inset, oy + h * 0.55)]
        for i in range(1, 16):
            t = i / 16
            a = t * math.pi / 2
            pts.append((ox + w / 2 + (w / 2 - inset) * math.cos(a), oy + h * 0.55 + (h * 0.45 - inset) * math.sin(a)))
        pts += [(ox + w / 2, oy + h - inset)]
        for i in range(15, 0, -1):
            t = i / 16
            a = t * math.pi / 2
            pts.append((ox + w / 2 - (w / 2 - inset) * math.cos(a), oy + h * 0.55 + (h * 0.45 - inset) * math.sin(a)))
        pts.append((ox + inset, oy + h * 0.55))
        return pts
    d = ImageDraw.Draw(img)
    d.polygon(shield_pts(0), fill=rgb(SK[0]))
    inner = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    di = ImageDraw.Draw(inner)
    di.rectangle([0, 0, W, H], fill=rgb(SK[2]))
    bw = h * 0.075
    cxs = ox + w / 2
    # trojvršie
    for (dx, dy, rr) in ((-0.27, 0.86, 0.22), (0.27, 0.86, 0.22), (0.0, 0.78, 0.24)):
        di.ellipse([cxs + dx * w - rr * w, oy + dy * h - rr * w, cxs + dx * w + rr * w, oy + dy * h + rr * w + h], fill=rgb(SK[1]))
    # dvojkríž
    di.rectangle([cxs - bw / 2, oy + h * 0.12, cxs + bw / 2, oy + h * 0.7], fill=rgb(SK[0]))
    di.rectangle([cxs - w * 0.2, oy + h * 0.24 - bw / 2, cxs + w * 0.2, oy + h * 0.24 + bw / 2], fill=rgb(SK[0]))
    di.rectangle([cxs - w * 0.29, oy + h * 0.42 - bw / 2, cxs + w * 0.29, oy + h * 0.42 + bw / 2], fill=rgb(SK[0]))
    mask = Image.new("L", (W, H), 0)
    ImageDraw.Draw(mask).polygon(shield_pts(max(2, h * 0.045)), fill=255)
    img.paste(inner, (0, 0), mask)
    return img


def sk_flag(img, x0, y0, w, h, border=None):
    """Slovenská vlajka do obrázka img (súradnice v px obrázka)."""
    d = ImageDraw.Draw(img)
    for k, c in enumerate(SK):
        d.rectangle([x0, y0 + k * h / 3, x0 + w, y0 + (k + 1) * h / 3], fill=rgb(c))
    sh = sk_shield(h * 0.62)
    img.alpha_composite(sh, (int(x0 + w * 0.3 - sh.size[0] / 2), int(y0 + h / 2 - sh.size[1] / 2)))
    if border:
        d.rectangle([x0, y0, x0 + w, y0 + h], outline=border, width=max(1, int(h * 0.03)))


# =============================================================================
#  ikony (biele čiarové obrázky, stred cx, cy, polomer s; všetko vo zväčšení SS)
# =============================================================================

def _w(s, k=0.085):
    return max(2, int(s * k))


def _poly_star(cx, cy, ro, ri, n=5, rot=-90):
    pts = []
    for i in range(n * 2):
        r = ro if i % 2 == 0 else ri
        a = math.radians(rot + 180.0 / n * i)
        pts.append((cx + r * math.cos(a), cy + r * math.sin(a)))
    return pts


def _arrow_head(d, x, y, ang, size, col):
    a = math.radians(ang)
    p1 = (x + size * math.cos(a), y + size * math.sin(a))
    p2 = (x + size * 0.6 * math.cos(a + 2.4), y + size * 0.6 * math.sin(a + 2.4))
    p3 = (x + size * 0.6 * math.cos(a - 2.4), y + size * 0.6 * math.sin(a - 2.4))
    d.polygon([p1, p2, p3], fill=col)


def _blob(cx, cy, r, seed, k=8, jit=0.25):
    rnd = random.Random(seed)
    return [(cx + r * (1 + rnd.uniform(-jit, jit)) * math.cos(2 * math.pi * i / k),
             cy + r * (1 + rnd.uniform(-jit, jit)) * math.sin(2 * math.pi * i / k)) for i in range(k)]


def icon(d, name, cx, cy, s, col=(255, 255, 255, 255)):
    w = _w(s)
    E = lambda x, y, r: [x - r, y - r, x + r, y + r]
    soft = (col[0], col[1], col[2], 110)

    if name == "star":
        d.polygon(_poly_star(cx, cy, s * 0.85, s * 0.36), fill=col)
    elif name == "sizes":
        d.ellipse(E(cx - s * 0.32, cy + s * 0.05, s * 0.55), outline=col, width=w)
        d.ellipse(E(cx + s * 0.42, cy + s * 0.38, s * 0.22), fill=col)
        d.ellipse(E(cx + s * 0.78, cy + s * 0.52, s * 0.08), fill=col)
    elif name in ("clock", "stopwatch"):
        d.ellipse(E(cx, cy + s * 0.08, s * 0.7), outline=col, width=w)
        d.line([(cx, cy + s * 0.08), (cx, cy - s * 0.38)], fill=col, width=w)
        d.line([(cx, cy + s * 0.08), (cx + s * 0.32, cy + s * 0.25)], fill=col, width=w)
        if name == "stopwatch":
            d.rounded_rectangle([cx - s * 0.14, cy - s * 0.92, cx + s * 0.14, cy - s * 0.7], radius=s * 0.05, fill=col)
            d.line([(cx + s * 0.5, cy - s * 0.5), (cx + s * 0.65, cy - s * 0.65)], fill=col, width=w)
    elif name == "ellipse":
        d.ellipse([cx - s * 0.92, cy - s * 0.5, cx + s * 0.92, cy + s * 0.5], outline=col, width=w)
        d.ellipse(E(cx - s * 0.38, cy, s * 0.2), fill=(255, 209, 102, 255))
        d.ellipse(E(cx + s * 0.92, cy, s * 0.11), fill=col)
    elif name == "thermometer":
        d.rounded_rectangle([cx - s * 0.17, cy - s * 0.85, cx + s * 0.17, cy + s * 0.35], radius=s * 0.17, outline=col, width=w)
        d.ellipse(E(cx, cy + s * 0.5, s * 0.32), fill=col)
        d.line([(cx, cy + s * 0.4), (cx, cy - s * 0.4)], fill=col, width=int(w * 1.6))
        for k in range(3):
            yy = cy - s * 0.55 + k * s * 0.3
            d.line([(cx + s * 0.3, yy), (cx + s * 0.5, yy)], fill=col, width=w)
    elif name == "crater":
        d.ellipse(E(cx, cy, s * 0.85), outline=col, width=w)
        for (ox, oy, rr) in ((-0.3, -0.25, 0.22), (0.3, 0.15, 0.3), (-0.2, 0.42, 0.13), (0.38, -0.42, 0.1)):
            d.ellipse(E(cx + ox * s, cy + oy * s, rr * s), outline=col, width=max(2, w * 2 // 3))
    elif name == "telescope":
        a = math.radians(-28)
        def P(u, v):
            return (cx + u * math.cos(a) - v * math.sin(a), cy + u * math.sin(a) + v * math.cos(a))
        d.polygon([P(-s * 0.75, -s * 0.13), P(s * 0.55, -s * 0.2), P(s * 0.55, s * 0.2), P(-s * 0.75, s * 0.13)], fill=col)
        d.polygon([P(s * 0.55, -s * 0.26), P(s * 0.8, -s * 0.26), P(s * 0.8, s * 0.26), P(s * 0.55, s * 0.26)], fill=col)
        base = (cx, cy + s * 0.1)
        for dx in (-0.55, 0.0, 0.55):
            d.line([base, (cx + dx * s, cy + s * 0.9)], fill=col, width=w)
    elif name == "flame":
        for k, (sc, c2) in enumerate(((1.0, col), (0.55, (255, 170, 60, 255)))):
            pts = [(cx + s * 0.1 * sc, cy - s * 0.95 * sc + s * 0.25 * (1 - sc))]
            for i in range(25):
                a = math.radians(-40 + 260 * i / 24)
                pts.append((cx + s * 0.55 * sc * math.cos(a), cy + s * 0.3 + s * 0.55 * sc * math.sin(a) - s * 0.25 * (1 - sc)))
            pts.append((cx - s * 0.45 * sc, cy - s * 0.25 * sc))
            pts.append((cx - s * 0.2 * sc, cy - s * 0.05 * sc))
            d.polygon(pts, fill=c2)
    elif name in ("rotate", "rotate_back"):
        d.arc(E(cx, cy, s * 0.72), 30, 330, fill=col, width=w)
        if name == "rotate":
            _arrow_head(d, cx + s * 0.62, cy - s * 0.36, 120, s * 0.35, col)
        else:
            _arrow_head(d, cx + s * 0.62, cy + s * 0.36, -120, s * 0.35, col)
        d.ellipse(E(cx, cy, s * 0.14), fill=col)
    elif name == "sunrise":
        hy = cy + s * 0.35
        d.pieslice(E(cx, hy, s * 0.5), 180, 360, fill=col)
        for k in range(5):
            a = math.radians(200 + k * 35)
            d.line([(cx + s * 0.62 * math.cos(a), hy + s * 0.62 * math.sin(a)),
                    (cx + s * 0.85 * math.cos(a), hy + s * 0.85 * math.sin(a))], fill=col, width=w)
        d.line([(cx - s * 0.95, hy), (cx + s * 0.95, hy)], fill=col, width=w)
        d.polygon(_poly_star(cx + s * 0.7, cy - s * 0.65, s * 0.2, s * 0.08), fill=col)
    elif name == "tilt":
        d.ellipse(E(cx, cy, s * 0.6), outline=col, width=w)
        a = math.radians(-23 - 90)
        d.line([(cx - s * 0.95 * math.cos(a), cy - s * 0.95 * math.sin(a)),
                (cx + s * 0.95 * math.cos(a), cy + s * 0.95 * math.sin(a))], fill=col, width=w)
        for k in range(-4, 5, 2):
            d.line([(cx, cy + k * s * 0.22), (cx, cy + (k + 1) * s * 0.22)], fill=soft, width=max(2, w // 2))
        d.line([(cx - s * 0.6, cy), (cx + s * 0.6, cy)], fill=soft, width=max(2, w // 2))
    elif name == "drop":
        pts = [(cx, cy - s * 0.9)]
        for i in range(25):
            a = math.radians(-30 + 240 * i / 24)
            pts.append((cx + s * 0.55 * math.cos(a), cy + s * 0.25 + s * 0.55 * math.sin(a)))
        d.polygon(pts, fill=col)
    elif name == "calendar":
        d.rounded_rectangle([cx - s * 0.75, cy - s * 0.6, cx + s * 0.75, cy + s * 0.75], radius=s * 0.12, outline=col, width=w)
        d.rectangle([cx - s * 0.75, cy - s * 0.6, cx + s * 0.75, cy - s * 0.3], fill=col)
        for k in (-0.4, 0.4):
            d.line([(cx + k * s, cy - s * 0.85), (cx + k * s, cy - s * 0.5)], fill=col, width=w)
        for i in range(3):
            for j in range(4):
                d.ellipse(E(cx - s * 0.5 + j * s * 0.33, cy - s * 0.05 + i * s * 0.27, s * 0.06), fill=col)
    elif name == "meteor":
        hx, hy = cx + s * 0.45, cy + s * 0.45
        for k, off in enumerate((-0.18, 0.0, 0.18)):
            d.line([(hx + off * s, hy - off * s), (hx - s * (0.9 - abs(off)) + off * s, hy - s * (0.9 - abs(off)) - off * s)],
                   fill=(col[0], col[1], col[2], 220 - 50 * abs(k - 1)), width=w)
        d.polygon(_blob(hx, hy, s * 0.24, 3), fill=col)
    elif name == "rock":
        d.polygon(_blob(cx, cy, s * 0.75, 7, 9, 0.2), fill=col)
        d.ellipse(E(cx - s * 0.2, cy - s * 0.15, s * 0.14), fill=(0, 0, 0, 70))
        d.ellipse(E(cx + s * 0.25, cy + s * 0.2, s * 0.1), fill=(0, 0, 0, 70))
    elif name == "volcano":
        d.polygon([(cx - s * 0.95, cy + s * 0.75), (cx - s * 0.25, cy - s * 0.2), (cx + s * 0.25, cy - s * 0.2), (cx + s * 0.95, cy + s * 0.75)], fill=col)
        for k, (ox, oy, rr) in enumerate(((0, -0.42, 0.18), (0.2, -0.65, 0.14), (0.42, -0.82, 0.1))):
            d.ellipse(E(cx + ox * s, cy + oy * s, rr * s), outline=col, width=max(2, w * 2 // 3))
    elif name == "moons":
        d.ellipse(E(cx - s * 0.2, cy + s * 0.1, s * 0.5), outline=col, width=w)
        d.arc([cx - s * 0.95, cy - s * 0.45, cx + s * 0.55, cy + s * 0.65], 200, 340, fill=soft, width=max(2, w // 2))
        d.ellipse(E(cx + s * 0.55, cy - s * 0.35, s * 0.16), fill=col)
        d.ellipse(E(cx + s * 0.75, cy + s * 0.25, s * 0.1), fill=col)
    elif name == "asteroids":
        d.arc([cx - s * 1.4, cy - s * 0.5, cx + s * 1.4, cy + s * 1.6], 200, 340, fill=soft, width=max(2, w // 2))
        for k, (ox, oy, rr) in enumerate(((-0.6, 0.2, 0.18), (-0.15, -0.1, 0.26), (0.35, 0.0, 0.14), (0.7, 0.3, 0.2), (0.1, 0.45, 0.11))):
            d.polygon(_blob(cx + ox * s, cy + oy * s, rr * s, 11 + k, 7, 0.3), fill=col)
    elif name == "storm":
        r = s * 0.85
        a0 = 0
        while r > s * 0.1:
            d.arc(E(cx, cy, r), a0, a0 + 250, fill=col, width=w)
            r *= 0.7
            a0 += 70
    elif name == "rings":
        d.ellipse(E(cx, cy, s * 0.45), fill=col)
        d.arc([cx - s * 0.95, cy - s * 0.3, cx + s * 0.95, cy + s * 0.3], 0, 180, fill=col, width=w)
        d.arc([cx - s * 0.95, cy - s * 0.3, cx + s * 0.95, cy + s * 0.3], 180, 360, fill=soft, width=w)
    elif name == "thin":
        d.line([(cx - s * 0.95, cy), (cx + s * 0.95, cy)], fill=col, width=max(2, w // 2))
        d.line([(cx - s * 0.95, cy - s * 0.35), (cx - s * 0.95, cy + s * 0.35)], fill=col, width=w)
        d.line([(cx + s * 0.95, cy - s * 0.35), (cx + s * 0.95, cy + s * 0.35)], fill=col, width=w)
        d.text((cx, cy - s * 0.35), "↔", fill=col, anchor="mm", font=font(int(s * 0.7)))
    elif name == "wave":
        d.ellipse(E(cx, cy - s * 0.2, s * 0.42), fill=col)
        for k in range(2):
            yy = cy + s * 0.35 + k * s * 0.32
            pts = [(cx - s + i * s / 20, yy + math.sin(i / 20 * 4 * math.pi) * s * 0.08) for i in range(41)]
            d.line(pts, fill=col, width=w, joint="curve")
    elif name == "wind":
        for k, (yo, ln) in enumerate(((-0.45, 0.9), (0.0, 1.3), (0.45, 0.8))):
            y0 = cy + yo * s
            d.line([(cx - s * 0.9, y0), (cx - s * 0.9 + ln * s, y0)], fill=col, width=w)
            x1 = cx - s * 0.9 + ln * s
            d.arc([x1 - s * 0.18, y0 - s * 0.36, x1 + s * 0.18, y0], 270, 180 + 360, fill=col, width=w)
    elif name == "lightbeam":
        d.ellipse(E(cx - s * 0.65, cy, s * 0.28), fill=(255, 209, 102, 255))
        for k in range(6):
            x0 = cx - s * 0.28 + k * s * 0.17
            d.line([(x0, cy), (x0 + s * 0.09, cy)], fill=col, width=w)
        _arrow_head(d, cx + s * 0.75, cy, 0, s * 0.25, col)
        d.ellipse(E(cx + s * 0.55, cy - s * 0.55, s * 0.13), fill=col)
    elif name == "rocket":
        a = math.radians(45)
        def P(u, v):
            return (cx + u * math.cos(a) - v * math.sin(a), cy + u * math.sin(a) + v * math.cos(a))
        d.polygon([P(0, -s * 0.95), P(s * 0.25, -s * 0.45), P(s * 0.25, s * 0.45), P(-s * 0.25, s * 0.45), P(-s * 0.25, -s * 0.45)], fill=col)
        d.polygon([P(-s * 0.25, s * 0.1), P(-s * 0.5, s * 0.6), P(-s * 0.25, s * 0.45)], fill=col)
        d.polygon([P(s * 0.25, s * 0.1), P(s * 0.5, s * 0.6), P(s * 0.25, s * 0.45)], fill=col)
        d.ellipse(E(*P(0, -s * 0.2), s * 0.11), fill=(0, 0, 0, 120))
        d.polygon([P(-s * 0.15, s * 0.5), P(0, s * 0.95), P(s * 0.15, s * 0.5)], fill=(255, 160, 60, 255))
    elif name == "footprint":
        d.rounded_rectangle([cx - s * 0.32, cy - s * 0.85, cx + s * 0.32, cy + s * 0.15], radius=s * 0.3, fill=col)
        d.ellipse([cx - s * 0.28, cy + s * 0.28, cx + s * 0.28, cy + s * 0.85], fill=col)
        for k in range(4):
            yy = cy - s * 0.6 + k * s * 0.18
            d.line([(cx - s * 0.22, yy), (cx + s * 0.22, yy)], fill=(0, 0, 0, 90), width=max(2, w // 2))
    elif name == "dome":
        d.pieslice(E(cx, cy + s * 0.35, s * 0.75), 180, 360, fill=col)
        d.rectangle([cx - s * 0.95, cy + s * 0.35, cx + s * 0.95, cy + s * 0.5], fill=col)
        d.rounded_rectangle([cx - s * 0.12, cy + s * 0.0, cx + s * 0.12, cy + s * 0.35], radius=s * 0.06, fill=(0, 0, 0, 120))
        for k in (-0.45, 0.45):
            d.ellipse(E(cx + k * s, cy + s * 0.05, s * 0.08), fill=(0, 0, 0, 120))
    elif name in ("mountain", "observatory"):
        d.polygon([(cx - s * 0.95, cy + s * 0.7), (cx - s * 0.3, cy - s * 0.35), (cx + s * 0.1, cy + s * 0.2), (cx + s * 0.4, cy - s * 0.1), (cx + s * 0.95, cy + s * 0.7)], fill=col)
        d.polygon([(cx - s * 0.45, cy - s * 0.1), (cx - s * 0.3, cy - s * 0.35), (cx - s * 0.15, cy - s * 0.1)], fill=(0, 0, 0, 60))
        if name == "observatory":
            d.pieslice(E(cx - s * 0.3, cy - s * 0.38, s * 0.2), 180, 360, fill=col)
            d.line([(cx - s * 0.3, cy - s * 0.55), (cx - s * 0.1, cy - s * 0.8)], fill=col, width=w)
    elif name == "comet":
        hx, hy = cx + s * 0.5, cy - s * 0.45
        tail = [(hx - s * 0.1, hy - s * 0.18), (cx - s * 0.95, cy + s * 0.85), (hx + s * 0.18, hy + s * 0.1)]
        d.polygon(tail, fill=soft)
        d.ellipse(E(hx, hy, s * 0.22), fill=col)
    elif name == "milkyway":
        rnd = random.Random(5)
        for i in range(70):
            t = rnd.random()
            x = cx - s + 2 * s * t
            y = cy + s * 0.6 - 1.2 * s * t + rnd.gauss(0, s * 0.12)
            rr = rnd.uniform(0.02, 0.06) * s
            d.ellipse(E(x, y, rr), fill=col)
    elif name == "satellite":
        d.rounded_rectangle([cx - s * 0.2, cy - s * 0.22, cx + s * 0.2, cy + s * 0.22], radius=s * 0.05, fill=col)
        for side in (-1, 1):
            x0 = cx + side * s * 0.28
            x1 = cx + side * s * 0.95
            d.rectangle([min(x0, x1), cy - s * 0.18, max(x0, x1), cy + s * 0.18], outline=col, width=max(2, w * 2 // 3))
            for k in (1, 2):
                xx = x0 + (x1 - x0) * k / 3
                d.line([(xx, cy - s * 0.18), (xx, cy + s * 0.18)], fill=col, width=max(2, w // 2))
        d.chord([cx - s * 0.28, cy - s * 0.75, cx + s * 0.28, cy - s * 0.3], 0, 180, fill=col)
        d.line([(cx, cy - s * 0.52), (cx, cy - s * 0.85)], fill=col, width=max(2, w // 2))
    elif name == "cube":
        d.polygon([(cx, cy - s * 0.8), (cx + s * 0.7, cy - s * 0.4), (cx, cy), (cx - s * 0.7, cy - s * 0.4)], fill=col)
        d.polygon([(cx - s * 0.7, cy - s * 0.4), (cx, cy), (cx, cy + s * 0.8), (cx - s * 0.7, cy + s * 0.4)], fill=(col[0], col[1], col[2], 200))
        d.polygon([(cx + s * 0.7, cy - s * 0.4), (cx, cy), (cx, cy + s * 0.8), (cx + s * 0.7, cy + s * 0.4)], fill=(col[0], col[1], col[2], 150))
        d.line([(cx + s * 0.35, cy - s * 0.6), (cx + s * 0.6, cy - s * 0.95)], fill=col, width=max(2, w // 2))
    elif name == "eclipse":
        for k, a in ((1.0, 60), (0.85, 120)):
            d.ellipse(E(cx, cy, s * 0.8 * k), fill=(col[0], col[1], col[2], a))
        d.ellipse(E(cx, cy, s * 0.55), fill=(11, 16, 38, 255))
    elif name == "globe":
        d.ellipse(E(cx, cy, s * 0.8), outline=col, width=w)
        d.ellipse([cx - s * 0.35, cy - s * 0.8, cx + s * 0.35, cy + s * 0.8], outline=col, width=max(2, w * 2 // 3))
        d.line([(cx - s * 0.8, cy), (cx + s * 0.8, cy)], fill=col, width=max(2, w * 2 // 3))
        d.line([(cx, cy - s * 0.8), (cx, cy + s * 0.8)], fill=col, width=max(2, w * 2 // 3))
    elif name == "phases":
        dark = (30, 40, 80, 255)
        for k in range(3):
            x = cx - s * 0.62 + k * s * 0.62
            r = s * 0.26
            d.ellipse(E(x, cy, r), fill=col)
            if k == 0:
                d.ellipse(E(x - r * 0.45, cy, r * 0.95), fill=dark)
            elif k == 1:
                d.pieslice(E(x, cy, r), 90, 270, fill=dark)
            d.ellipse(E(x, cy, r), outline=col, width=max(2, w // 2))
    elif name == "crescent":
        d.ellipse(E(cx, cy, s * 0.75), fill=col)
        d.ellipse(E(cx - s * 0.35, cy - s * 0.1, s * 0.68), fill=(30, 40, 80, 255))
    elif name == "halfcircle":
        d.ellipse(E(cx, cy, s * 0.75), outline=col, width=w)
        d.pieslice(E(cx, cy, s * 0.75), 90, 270, fill=col)
        for k in range(5):
            a = math.radians(90 + 45 * k)
            d.line([(cx + s * 0.88 * math.cos(a), cy + s * 0.88 * math.sin(a)),
                    (cx + s * 1.0 * math.cos(a), cy + s * 1.0 * math.sin(a))], fill=col, width=w)
    elif name == "loop":
        pts = []
        for i in range(120):
            t = -1.6 + 3.2 * i / 119
            x = t * 0.62 - 0.35 * math.sin(t * 2.0)
            y = -0.3 * math.cos(t * 2.0) + 0.12 * t
            pts.append((cx + x * s, cy + y * s))
        d.line(pts, fill=col, width=w, joint="curve")
        _arrow_head(d, pts[-1][0], pts[-1][1], -10, s * 0.25, col)
        for p in (pts[10], pts[60], pts[105]):
            d.ellipse(E(p[0], p[1], s * 0.07), fill=col)
    elif name == "constellation":
        pts = [(-0.8, 0.3), (-0.35, -0.1), (0.05, 0.2), (0.45, -0.35), (0.85, -0.05), (0.5, 0.5)]
        P = [(cx + x * s, cy + y * s) for x, y in pts]
        d.line(P[:5], fill=soft, width=max(2, w // 2))
        d.line([P[3], P[5]], fill=soft, width=max(2, w // 2))
        for p in P:
            d.polygon(_poly_star(p[0], p[1], s * 0.15, s * 0.06), fill=col)
    elif name == "trophy":
        d.chord([cx - s * 0.55, cy - s * 1.1, cx + s * 0.55, cy + s * 0.15], 0, 180, fill=col)
        d.rectangle([cx - s * 0.55, cy - s * 0.65, cx + s * 0.55, cy - s * 0.48], fill=col)
        for side in (-1, 1):
            d.arc([cx + side * s * 0.55 - s * 0.22, cy - s * 0.6, cx + side * s * 0.55 + s * 0.22, cy - s * 0.1],
                  270 if side > 0 else 90, 90 if side > 0 else 270, fill=col, width=w)
        d.rectangle([cx - s * 0.08, cy + s * 0.1, cx + s * 0.08, cy + s * 0.45], fill=col)
        d.rounded_rectangle([cx - s * 0.38, cy + s * 0.45, cx + s * 0.38, cy + s * 0.65], radius=s * 0.05, fill=col)
        d.polygon(_poly_star(cx, cy - s * 0.32, s * 0.2, s * 0.08), fill=(0, 0, 0, 90))
    elif name == "tricolor":
        sk_flag(d._image, cx - s * 0.9, cy - s * 0.6, s * 1.8, s * 1.2, border=col)
    else:
        d.polygon(_poly_star(cx, cy, s * 0.8, s * 0.34), fill=col)


# =============================================================================
#  ODZNAKY  (256 × 256, priehľadné pozadie)
# =============================================================================

BADGE_ICON = {"daynight": "halfcircle", "phases": "phases", "venusphases": "crescent",
              "orbits": "ellipse", "motion": "loop", "romer": "stopwatch", "stars": "constellation",
              "probes": "satellite", "slovakia": "tricolor", "antipode": "globe", "final": "trophy"}


def make_badge(b, bodies_by_id):
    S = 256
    img = layer(S, S)
    d = ImageDraw.Draw(img)
    c = S * SS / 2
    col = rgb(b.get("color", "ffd166"))
    dark = mix(col, (0, 0, 0, 255), 0.55)
    # lúče okolo medaily
    for k in range(16):
        a = 2 * math.pi * k / 16
        r1, r2 = c * 0.82, c * 0.98
        w = 0.09
        d.polygon([(c + r1 * math.cos(a - w), c + r1 * math.sin(a - w)), (c + r2 * math.cos(a), c + r2 * math.sin(a)),
                   (c + r1 * math.cos(a + w), c + r1 * math.sin(a + w))], fill=dark)
    d.ellipse([c - c * 0.86, c - c * 0.86, c + c * 0.86, c + c * 0.86], fill=dark)
    # farebný disk s jemným prechodom
    disc = Image.new("RGBA", img.size, (0, 0, 0, 0))
    dd = ImageDraw.Draw(disc)
    for i in range(40):
        t = i / 39
        r = c * (0.78 - 0.18 * t)
        dd.ellipse([c - r, c - r - c * 0.04 * t, c + r, c + r - c * 0.04 * t], fill=mix(mix(col, (0, 0, 0, 255), 0.18), mix(col, (255, 255, 255, 255), 0.25), t))
    img.alpha_composite(disc)
    d.ellipse([c - c * 0.6, c - c * 0.6, c + c * 0.6, c + c * 0.6], outline=(255, 255, 255, 190), width=int(SS * 3))
    d.ellipse([c - c * 0.78, c - c * 0.78, c + c * 0.78, c + c * 0.78], outline=mix(col, (255, 255, 255, 255), 0.45), width=int(SS * 2.5))
    out = down(img, S, S)

    bid = b["id"]
    if bid in bodies_by_id and texture(bid) is not None or bid == "earth":
        body = bodies_by_id[bid]
        dp = 118 if not body.get("rings") else 92
        p, (pcx, pcy) = planet(body, dp, rot=0.6)
        shadow = Image.new("RGBA", out.size, (0, 0, 0, 0))
        ImageDraw.Draw(shadow).ellipse([128 - dp / 2 + 4, 132 - dp / 2 + 4, 128 + dp / 2 + 4, 132 + dp / 2 + 4], fill=(0, 0, 0, 90))
        out.alpha_composite(blur(shadow, 5))
        out.alpha_composite(p, (int(128 - pcx), int(128 - pcy)))
    else:
        ic = layer(S, S)
        dI = ImageDraw.Draw(ic)
        name = BADGE_ICON.get(bid, "star")
        sh = layer(S, S)
        icon(ImageDraw.Draw(sh), name, c + SS * 3, c + SS * 4, c * 0.42, (0, 0, 0, 110))
        icon(dI, name, c, c, c * 0.42, (255, 255, 255, 255))
        out.alpha_composite(down(blur(sh, SS * 3), S, S))
        out.alpha_composite(down(ic, S, S))
    # odlesk
    gl = layer(S, S)
    ImageDraw.Draw(gl).chord([c - c * 0.74, c - c * 0.74, c + c * 0.74, c + c * 0.74], 200, 340, fill=(255, 255, 255, 40))
    out.alpha_composite(down(gl, S, S))
    return out


# =============================================================================
#  KARTY  (640 × 360)
# =============================================================================

CW, CH = 640, 360

FACT_ICON = {
    "sun": ["star", "sizes", "lightbeam", "ellipse"],
    "mercury": ["rotate", "thermometer", "crater", "telescope"],
    "venus": ["flame", "rotate_back", "sunrise", "clock"],
    "earth": ["drop", "calendar", "tilt", "meteor"],
    "mars": ["rock", "volcano", "moons", "asteroids", "wind", "storm", "drop"],
    "jupiter": ["sizes", "storm", "moons", "stopwatch"],
    "saturn": ["rings", "thin", "wave", "drop"],
    "uranus": ["tilt", "rings", "telescope", "satellite"],
    "neptune": ["ellipse", "wind", "lightbeam", "observatory"],
}
PROBE_ICON = {"earth": "cube", "uranus": "telescope"}

_space = None


def space_bg(seed):
    global _space
    if _space is None:
        p = os.path.join(ART, "ui", "space.png")
        _space = Image.open(p).convert("RGB") if os.path.exists(p) else None
    rnd = random.Random(seed)
    if _space is not None:
        W, H = _space.size
        cw, ch = int(W * 0.5), int(W * 0.5 * CH / CW)
        x = rnd.randint(0, W - cw)
        y = rnd.randint(0, max(0, H - ch))
        bg = _space.crop((x, y, x + cw, y + ch)).resize((CW, CH), Image.LANCZOS).convert("RGBA")
    else:
        bg = Image.new("RGBA", (CW, CH), rgb(BG))
        d = ImageDraw.Draw(bg)
        for i in range(160):
            x, y, r = rnd.uniform(0, CW), rnd.uniform(0, CH), rnd.uniform(0.4, 1.4)
            d.ellipse([x - r, y - r, x + r, y + r], fill=(255, 255, 255, rnd.randint(80, 230)))
    # stmavenie okrajov, aby vynikla ikona a planéta
    vig = Image.new("L", (CW, CH), 0)
    dv = ImageDraw.Draw(vig)
    for i in range(30):
        t = i / 29
        dv.rectangle([t * 40, t * 30, CW - t * 40, CH - t * 30], fill=int(120 * (1 - t)))
    shade = Image.new("RGBA", (CW, CH), rgb(BG, 255))
    shade.putalpha(blur(vig, 20))
    bg.alpha_composite(shade)
    return bg


def badge_circle(card, name, accent, cx=170, cy=180, r=78):
    L = layer(CW, CH)
    d = ImageDraw.Draw(L)
    X, Y, R = cx * SS, cy * SS, r * SS
    gl = layer(CW, CH)
    ImageDraw.Draw(gl).ellipse([X - R * 1.25, Y - R * 1.25, X + R * 1.25, Y + R * 1.25], fill=rgb(accent, 70))
    card.alpha_composite(down(blur(gl, SS * 14), CW, CH))
    d.ellipse([X - R, Y - R, X + R, Y + R], fill=rgb(PANEL, 235), outline=rgb(accent), width=SS * 4)
    d.ellipse([X - R * 0.86, Y - R * 0.86, X + R * 0.86, Y + R * 0.86], outline=rgb(accent, 80), width=SS * 2)
    icon(d, name, X, Y, R * 0.55, (255, 255, 255, 255))
    card.alpha_composite(down(L, CW, CH))


def chip(card, text, accent, flag=False):
    L = layer(CW, CH)
    d = ImageDraw.Draw(L)
    f = font(15 * SS)
    x0, y0 = 22 * SS, 20 * SS
    off = 0
    if flag:
        sk_flag(L, x0, y0, 40 * SS, 27 * SS)
        off = 48 * SS
    tw = d.textlength(text, font=f)
    d.rounded_rectangle([x0 + off, y0, x0 + off + tw + 26 * SS, y0 + 27 * SS], radius=13 * SS, fill=rgb(PANEL, 220), outline=rgb(accent, 200), width=SS * 2)
    d.text((x0 + off + 13 * SS, y0 + 13.5 * SS), text, font=f, fill=rgb(accent), anchor="lm")
    card.alpha_composite(down(L, CW, CH))


def place_planet(card, body, d, cx, cy, rot=0.0):
    img, (pcx, pcy) = planet(body, d, rot=rot)
    card.alpha_composite(img, (int(cx - pcx), int(cy - pcy)))


def draw_probe(card, x, y, s, kind="satellite", accent=GREEN):
    """Farebná sonda (zlaté telo, modré panely) – kreslená ako na mape hry."""
    L = layer(CW, CH)
    d = ImageDraw.Draw(L)
    X, Y, S = x * SS, y * SS, s * SS
    gold, blue, steel = rgb("E6BF4D"), rgb("3359D9"), rgb("8C99AD")
    if kind == "cube":
        icon(d, "cube", X, Y, S, rgb("DDE3F0"))
        sk_flag(L, X - S * 0.62, Y - S * 0.05, S * 0.5, S * 0.33)
    elif kind == "telescope":
        for i in range(6):
            a = math.radians(60 * i + 30)
            hx, hy = X + S * 0.42 * math.cos(a), Y + S * 0.42 * math.sin(a)
            pts = [(hx + S * 0.24 * math.cos(math.radians(60 * k)), hy + S * 0.24 * math.sin(math.radians(60 * k))) for k in range(6)]
            d.polygon(pts, fill=gold, outline=mix(gold, (0, 0, 0, 255), 0.3))
        d.polygon([(X - S, Y + S * 0.8), (X + S, Y + S * 0.6), (X + S * 0.9, Y + S * 0.95), (X - S * 0.9, Y + S * 1.1)], fill=rgb("9AA7C7"))
    else:
        for side in (-1, 1):
            x0, x1 = X + side * S * 0.3, X + side * S * 1.25
            d.rectangle([min(x0, x1), Y - S * 0.22, max(x0, x1), Y + S * 0.22], fill=blue, outline=steel, width=SS * 2)
            for k in (1, 2, 3):
                xx = x0 + (x1 - x0) * k / 4
                d.line([(xx, Y - S * 0.22), (xx, Y + S * 0.22)], fill=steel, width=SS)
            d.line([(x0, Y), (X, Y)], fill=steel, width=SS * 3)
        d.rounded_rectangle([X - S * 0.3, Y - S * 0.32, X + S * 0.3, Y + S * 0.32], radius=S * 0.06, fill=gold, outline=mix(gold, (0, 0, 0, 255), 0.35), width=SS * 2)
        d.chord([X - S * 0.32, Y - S * 0.95, X + S * 0.32, Y - S * 0.4], 0, 180, fill=rgb("F2F2F2"))
        d.line([(X, Y - S * 0.68), (X, Y - S * 0.98)], fill=steel, width=SS * 2)
        d.ellipse([X + S * 0.12, Y - S * 0.05, X + S * 0.22, Y + S * 0.05], fill=rgb(GREEN))
    card.alpha_composite(down(L, CW, CH))


def silhouette(card, kind, color=(8, 11, 28, 255), seed=1):
    L = layer(CW, CH)
    d = ImageDraw.Draw(L)
    rnd = random.Random(seed)
    W, H = CW * SS, CH * SS
    if kind == "mountains":
        pts = [(0, H)]
        x = 0
        y = H * 0.72
        while x < W:
            x += rnd.uniform(0.04, 0.1) * W
            y = min(H * 0.9, max(H * 0.5, y + rnd.uniform(-0.12, 0.12) * H))
            pts.append((x, y))
        pts += [(W, H)]
        d.polygon(pts, fill=color)
    elif kind == "tatras":
        pts = [(0, H), (0, H * 0.8), (W * 0.18, H * 0.62), (W * 0.3, H * 0.72), (W * 0.45, H * 0.42),
               (W * 0.55, H * 0.58), (W * 0.62, H * 0.5), (W * 0.75, H * 0.68), (W * 0.9, H * 0.6), (W, H * 0.7), (W, H)]
        d.polygon(pts, fill=(36, 46, 92, 255))
        for (px_, py_) in ((0.45, 0.42), (0.18, 0.62), (0.62, 0.5), (0.9, 0.6)):
            d.polygon([(W * px_, H * py_), (W * (px_ - 0.04), H * (py_ + 0.07)), (W * (px_ + 0.035), H * (py_ + 0.06))], fill=(220, 228, 245, 255))
        # observatórium na vrchole
        px, py = W * 0.45, H * 0.42
        d.rectangle([px - 22 * SS, py - 10 * SS, px + 22 * SS, py + 4 * SS], fill=(225, 230, 245, 255))
        d.pieslice([px - 16 * SS, py - 26 * SS, px + 16 * SS, py + 6 * SS], 180, 360, fill=(240, 244, 255, 255))
        d.rectangle([px - 3 * SS, py - 26 * SS, px + 3 * SS, py - 10 * SS], fill=(40, 50, 90, 255))
    elif kind == "hills":
        pts = [(0, H)] + [(i / 40 * W, H * 0.78 - math.sin(i / 40 * math.pi * 2.2 + 0.6) * H * 0.07) for i in range(41)] + [(W, H)]
        d.polygon(pts, fill=color)
    elif kind == "moonground":
        d.ellipse([-W * 0.3, H * 0.66, W * 1.3, H * 1.9], fill=(120, 120, 128, 255))
        for i in range(14):
            x, y, r = rnd.uniform(0, W), rnd.uniform(H * 0.75, H), rnd.uniform(10, 34) * SS
            d.ellipse([x - r, y - r * 0.35, x + r, y + r * 0.35], fill=(95, 95, 104, 255))
    card.alpha_composite(down(L, CW, CH))


def make_fact_card(body, i):
    bid = body["id"]
    card = space_bg(seed_of(bid, i))
    layouts = [(470, 185, 300), (500, 200, 250), (520, 300, 360), (480, 150, 210)]
    cx, cy, d = layouts[i % len(layouts)]
    if bid == "sun":
        cx, cy, d = (560, 180, 330) if i % 2 == 0 else (600, 260, 380)
    place_planet(card, body, d, cx, cy, rot=0.4 + i * 1.7)
    icons = FACT_ICON.get(bid, ["star"])
    badge_circle(card, icons[i % len(icons)], YELLOW)
    chip(card, "%s · OBJAV %d" % (body["name"].upper(), i + 1), YELLOW)
    return card.convert("RGB")


def make_probe_card(body):
    bid = body["id"]
    card = space_bg(seed_of(bid, "probe"))
    place_planet(card, body, 320 if bid != "sun" else 360, 560, 250, rot=1.1)
    kind = PROBE_ICON.get(bid, "satellite")
    draw_probe(card, 400, 130, 44, kind)
    badge_circle(card, kind, GREEN, cx=150, cy=190, r=70)
    chip(card, "SONDA · " + body["name"].upper(), GREEN, flag=bool(body.get("probe", {}).get("sk")))
    return card.convert("RGB")


def make_sk_card(c, bodies_by_id):
    sid = c["id"]
    card = space_bg(seed_of(sid))
    iconname = "star"
    if sid == "bella":
        place_planet(card, bodies_by_id["earth"], 620, 470, 560, rot=2.3)
        draw_probe(card, 470, 120, 30)
        iconname = "rocket"
    elif sid == "cernan":
        silhouette(card, "moonground")
        place_planet(card, bodies_by_id["earth"], 110, 500, 90, rot=1.0)
        iconname = "footprint"
    elif sid == "musilova":
        place_planet(card, bodies_by_id["mars"], 320, 500, 190, rot=0.7)
        iconname = "dome"
    elif sid == "sopky":
        place_planet(card, bodies_by_id["mars"], 300, 520, 200, rot=2.6)
        silhouette(card, "hills", (14, 18, 40, 255))
        iconname = "volcano"
    elif sid == "stefanik":
        L = layer(CW, CH)
        icon(ImageDraw.Draw(L), "eclipse", 480 * SS, 160 * SS, 120 * SS, (255, 236, 190, 255))
        card.alpha_composite(down(blur(L, SS * 4), CW, CH))
        card.alpha_composite(down(L, CW, CH))
        silhouette(card, "mountains", seed=4)
        iconname = "telescope"
    elif sid == "lomnicak":
        place_planet(card, bodies_by_id["sun"], 90, 520, 90)
        silhouette(card, "tatras")
        iconname = "observatory"
    elif sid == "pajdusakova":
        L = layer(CW, CH)
        icon(ImageDraw.Draw(L), "comet", 470 * SS, 140 * SS, 150 * SS, (220, 240, 255, 255))
        card.alpha_composite(down(blur(L, SS * 3), CW, CH))
        silhouette(card, "mountains", seed=9)
        iconname = "comet"
    elif sid == "poloniny":
        band = Image.new("RGBA", (CW, CH), (0, 0, 0, 0))
        ImageDraw.Draw(band).line([(120, 330), (640, 20)], fill=(200, 190, 255, 110), width=70)
        card.alpha_composite(blur(band, 30))
        rnd = random.Random(42)
        ds = ImageDraw.Draw(card)
        for i in range(700):
            t = rnd.random()
            x = 120 + 520 * t + rnd.gauss(0, 22)
            y = 330 - 310 * t + rnd.gauss(0, 22)
            rr = rnd.choice((0.5, 0.6, 0.8, 1.0, 1.3))
            ds.ellipse([x - rr, y - rr, x + rr, y + rr], fill=(255, 255, 255, rnd.randint(110, 255)))
        silhouette(card, "hills", seed=2)
        iconname = "milkyway"
    badge_circle(card, iconname if iconname != "milkyway" else "constellation", CYAN)
    chip(card, "SLOVENSKÝ KÚTIK", CYAN, flag=True)
    return card.convert("RGB")


# =============================================================================
#  LOGO, ASTROM, RAKETY
# =============================================================================

def _wordmark(L, text, x, y, size, anchor="lm", color=YELLOW):
    """Žltý nápis s tmavým obrysom a tieňom (do vrstvy L vo zväčšení SS)."""
    W, H = L.size[0] // SS, L.size[1] // SS
    f = font(size * SS)
    sh = layer(W, H)
    ImageDraw.Draw(sh).text((x + 4 * SS, y + 6 * SS), text, font=f, fill=(0, 0, 0, 170), anchor=anchor)
    L.alpha_composite(blur(sh, SS * 5))
    ImageDraw.Draw(L).text((x, y), text, font=f, fill=rgb(color), anchor=anchor,
                           stroke_width=max(2, size // 30) * SS, stroke_fill=rgb("3A2A00"))


def _fit(text, width, start=130):
    size = start
    while font(size).getlength(text) > width and size > 30:
        size -= 2
    return size


def make_logo(bodies_by_id, style=None):
    """Logo 1040 × 300 (priehľadné pozadie). Štýly: planeta, orbita, dva_riadky."""
    style = style or LOGO_STYLE
    W, H = 1040, 300
    out = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    text = "Malý astronóm"
    if style == "planeta":
        size = _fit(text, W - 250, 120)
        if "saturn" in bodies_by_id:
            p, (pcx, pcy) = planet(bodies_by_id["saturn"], 120, rot=0.5)
            out.alpha_composite(p, (int(120 - pcx), int(150 - pcy)))
        L = layer(W, H)
        _wordmark(L, text, 245 * SS, 150 * SS, size)
        out.alpha_composite(down(L, W, H))
    elif style == "orbita":
        size = _fit(text, W - 120, 120)
        L = layer(W, H)
        cx, cy = W / 2 * SS, 150 * SS
        rx, ry = 490 * SS, 95 * SS
        rot = -8
        def ring(dl, a0, a1, alpha):
            pts = []
            for i in range(121):
                t = math.radians(a0 + (a1 - a0) * i / 120)
                x, y = rx * math.cos(t), ry * math.sin(t)
                rr = math.radians(rot)
                pts.append((cx + x * math.cos(rr) - y * math.sin(rr), cy + x * math.sin(rr) + y * math.cos(rr)))
            dl.line(pts, fill=rgb(CYAN, alpha), width=7 * SS, joint="curve")
            return pts
        ring(ImageDraw.Draw(L), 180, 360, 150)            # zadná polovica dráhy
        _wordmark(L, text, cx, cy, size, anchor="mm")
        front = ring(ImageDraw.Draw(L), 20, 165, 255)       # predná polovica cez text
        out.alpha_composite(down(L, W, H))
        if "earth" in bodies_by_id:
            px, py = front[0]
            p, (pcx, pcy) = planet(bodies_by_id["earth"], 56, rot=1.2)
            out.alpha_composite(p, (int(px / SS - pcx), int(py / SS - pcy)))
        S = layer(W, H)
        ImageDraw.Draw(S).polygon(_poly_star(front[-1][0], front[-1][1], 20 * SS, 8 * SS), fill=rgb(YELLOW))
        out.alpha_composite(down(S, W, H))
    else:  # dva_riadky
        L = layer(W, H)
        d = ImageDraw.Draw(L)
        big = _fit("astronóm", W - 330, 150)
        f_small = font(56 * SS)
        x = 300 * SS
        spaced = " ".join("MALÝ")
        d.text((x + 6 * SS, 78 * SS), spaced, font=f_small, fill=rgb(CYAN), anchor="lm")
        _wordmark(L, "astronóm", x, 190 * SS, big)
        out.alpha_composite(down(L, W, H))
        if "saturn" in bodies_by_id:
            p, (pcx, pcy) = planet(bodies_by_id["saturn"], 150, rot=0.5)
            out.alpha_composite(p, (int(145 - pcx), int(150 - pcy)))
    return out


def make_astro():
    """Portrét Astra 448 × 512 – rovnaký robot ako v bubline hry, len podrobnejší."""
    W, H = 448, 512
    L = layer(W, H)
    d = ImageDraw.Draw(L)
    k = W * SS / 112.0                       # mierka voči kresbe v astro.gd (112 × 128)
    c = (W * SS / 2, H * SS * 0.46)
    P = lambda x, y: (c[0] + x * k, c[1] + y * k)
    body, body_dark = rgb("DBE6FF"), rgb("9EADDB")
    screen, glow, ant = rgb("0F1733"), rgb(CYAN), rgb(YELLOW)
    # telo a tryska
    d.rounded_rectangle([*P(-26, 30), *P(26, 58)], radius=12 * k, fill=body_dark)
    d.rounded_rectangle([*P(-26, 30), *P(26, 36)], radius=3 * k, fill=mix(body_dark, (255, 255, 255, 255), 0.25))
    d.ellipse([*P(-5, 39), *P(5, 49)], fill=glow)
    jet = layer(W, H)
    ImageDraw.Draw(jet).polygon([P(-10, 58), P(10, 58), P(0, 76)], fill=rgb(CYAN, 200))
    L.alpha_composite(blur(jet, 3 * SS))
    # anténa
    d.line([P(0, -34), P(0, -50)], fill=body_dark, width=int(3 * k))
    g2 = layer(W, H)
    ImageDraw.Draw(g2).ellipse([*P(-11, -64), *P(11, -42)], fill=rgb(YELLOW, 120))
    L.alpha_composite(blur(g2, 4 * SS))
    d.ellipse([*P(-6, -59), *P(6, -47)], fill=ant)
    d.ellipse([*P(-3, -57), *P(0, -54)], fill=(255, 255, 255, 220))
    # uši
    for sx in (-1, 1):
        d.ellipse([*P(sx * 45 - 8, -8), *P(sx * 45 + 8, 8)], fill=body_dark)
        d.ellipse([*P(sx * 45 - 4, -4), *P(sx * 45 + 4, 4)], fill=mix(body_dark, (255, 255, 255, 255), 0.3))
    # hlava s jemným tieňom
    d.rounded_rectangle([*P(-42, -34), *P(42, 32)], radius=20 * k, fill=mix(body, (0, 0, 0, 255), 0.1))
    d.rounded_rectangle([*P(-42, -34), *P(42, 28)], radius=20 * k, fill=body)
    d.rounded_rectangle([*P(-36, -30), *P(-10, -26)], radius=2 * k, fill=(255, 255, 255, 160))
    # obrazovka, oči a úsmev
    d.rounded_rectangle([*P(-34, -24), *P(34, 20)], radius=14 * k, fill=screen)
    eg = layer(W, H)
    de = ImageDraw.Draw(eg)
    for x in (-15, 15):
        de.ellipse([*P(x - 10, -18), *P(x + 10, 2)], fill=rgb(CYAN, 110))
    L.alpha_composite(blur(eg, 4 * SS))
    for x in (-15, 15):
        d.ellipse([*P(x - 7, -15), *P(x + 7, -1)], fill=glow)
        d.ellipse([*P(x + 0.5, -12), *P(x + 4, -8.5)], fill=(255, 255, 255, 255))
    d.arc([*P(-8, -2), *P(8, 14)], 25, 155, fill=glow, width=int(2.5 * k))
    return down(L, W, H)


def make_rocket(color):
    """Raketa šikmo letiaca nahor (480 × 260) – ako 3D raketa z Blenderu."""
    W, H = 480, 260
    R = layer(400, 400)          # raketa sa kreslí zvislo a potom otočí
    d = ImageDraw.Draw(R)
    s = 400 * SS / 1.8           # 1 m modelu = s px
    cx, cy = 200 * SS, 210 * SS
    P = lambda x, z: (cx + x * s, cy - z * s)
    tint, white, gold = rgb(color), rgb("F5F7FF"), rgb("F2BF4D")
    dark, steel, glass = rgb("292E3D"), rgb("8C99AD"), rgb("59D9FF")
    # plameň
    fl = layer(400, 400)
    df = ImageDraw.Draw(fl)
    df.polygon([P(-0.1, -0.47), P(0.1, -0.47), P(0, -1.05)], fill=(255, 128, 20, 230))
    df.polygon([P(-0.055, -0.47), P(0.055, -0.47), P(0, -0.8)], fill=(255, 235, 140, 255))
    R.alpha_composite(blur(fl, SS * 3))
    # krídla
    for side in (-1, 1):
        d.polygon([P(side * 0.15, -0.11), P(side * 0.15, -0.47), P(side * 0.39, -0.47)], fill=tint)
        d.ellipse([*P(side * 0.375 - 0.03, -0.41), *P(side * 0.375 + 0.03, -0.49)], fill=dark)
    # tryska, spodok, trup, rameno
    d.polygon([P(-0.07, -0.38), P(0.07, -0.38), P(0.115, -0.47), P(-0.115, -0.47)], fill=steel)
    d.polygon([P(-0.17, -0.3), P(0.17, -0.3), P(0.125, -0.38), P(-0.125, -0.38)], fill=dark)
    d.rectangle([*P(-0.17, 0.3), *P(0.17, -0.3)], fill=white)
    d.polygon([P(-0.17, 0.3), P(0.17, 0.3), P(0.125, 0.44), P(-0.125, 0.44)], fill=white)
    # nos (natiahnutá elipsa)
    nose = [P(-0.125, 0.44)] + [P(0.125 * math.cos(t), 0.44 + 0.306 * math.sin(t)) for t in np.linspace(math.pi, 0, 30)] + [P(0.125, 0.44)]
    d.polygon(nose, fill=tint)
    d.ellipse([*P(-0.022, 0.772), *P(0.022, 0.728)], fill=gold)
    d.line([P(0, 0.75), P(0, 0.82)], fill=steel, width=int(0.008 * s))
    # pásy a lemy
    d.rectangle([*P(-0.174, 0.2925), *P(0.174, 0.2475)], fill=tint)
    d.rectangle([*P(-0.176, 0.308), *P(0.176, 0.296)], fill=gold)
    d.rectangle([*P(-0.174, -0.175), *P(0.174, -0.225)], fill=tint)
    # okienko
    d.ellipse([*P(-0.07, 0.15), *P(0.07, 0.01)], fill=gold)
    d.ellipse([*P(-0.05, 0.13), *P(0.05, 0.03)], fill=glass)
    d.ellipse([*P(-0.03, 0.115), *P(-0.005, 0.09)], fill=(255, 255, 255, 220))
    # tieň na pravej strane trupu (objem)
    sh = layer(400, 400)
    ImageDraw.Draw(sh).rectangle([*P(0.07, 0.45), *P(0.2, -0.4)], fill=(20, 30, 70, 60))
    mask = R.split()[3]
    shade = blur(sh, SS * 4)
    shade.putalpha(Image.fromarray(np.minimum(np.asarray(shade.split()[3]), np.asarray(mask))))
    R.alpha_composite(shade)
    rocket = down(R, 400, 400).rotate(-58, resample=Image.BICUBIC, expand=False)
    out = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    # iskry/hviezdičky okolo
    st = layer(W, H)
    dst = ImageDraw.Draw(st)
    rnd = random.Random(seed_of(color))
    for i in range(9):
        x, y = rnd.uniform(0.05, 0.95) * W * SS, rnd.uniform(0.08, 0.92) * H * SS
        dst.polygon(_poly_star(x, y, rnd.uniform(5, 9) * SS, 2 * SS, 4, -90), fill=(255, 255, 255, rnd.randint(120, 220)))
    out.alpha_composite(down(st, W, H))
    out.alpha_composite(rocket, (W // 2 - 200, H // 2 - 200 + 10))
    return out


# =============================================================================

def main():
    groups = [a for a in sys.argv[1:] if not a.startswith("--")] or ["badges", "cards", "logo", "astro", "rockets"]
    bodies = load("bodies.json")
    by_id = {b["id"]: b for b in bodies}
    if "badges" in groups:
        print("Odznaky:")
        for b in load("badges.json"):
            save(make_badge(b, by_id), "badges/%s.png" % b["id"])
    if "cards" in groups:
        print("Karty:")
        for b in bodies:
            for i in range(len(b.get("facts", []))):
                save(make_fact_card(b, i), "cards/fact_%s_%d.png" % (b["id"], i + 1))
            if b.get("probe"):
                save(make_probe_card(b), "cards/probe_%s.png" % b["id"])
        for c in load("slovakia.json"):
            save(make_sk_card(c, by_id), "cards/sk_%s.png" % c["id"])
    if "logo" in groups:
        print("Logo:")
        save(make_logo(by_id), "ui/logo.png")
    if "astro" in groups:
        print("Astro:")
        save(make_astro(), "ui/astro.png")
    if "rockets" in groups:
        print("Rakety:")
        for r in load("rockets.json"):
            save(make_rocket(r["color"]), "rockets/%s.png" % r["id"])
    print("Hotovo.")


if __name__ == "__main__":
    main()
