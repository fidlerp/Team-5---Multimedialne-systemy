"""Vygeneruje podrobnejšie textúry planét, prstencov, oblakov, pôdy a hviezdneho
pozadia do assets/art/. Všetko je procedurálne (žiadne cudzie obrázky).

    python3 tools/make_textures.py            # všetko
    python3 tools/make_textures.py mars sky   # len vybrané

Potrebuje: pip install numpy pillow
Hra si súbory nájde sama (scripts/art.gd). Keď ich zmažeš, vráti sa k
jednoduchej grafike z kódu.
"""
import os, sys
import numpy as np
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ART = os.path.join(ROOT, "assets", "art")
W, H = 1024, 512


# --- šum ----------------------------------------------------------------------
def _perm(seed):
    rng = np.random.RandomState(seed)
    p = rng.permutation(256)
    return np.concatenate([p, p]), rng.rand(256)


def noise3(x, y, z, seed=0):
    """Hladký hodnotový šum v 3D, výsledok 0..1."""
    p, val = _perm(seed)
    xi, yi, zi = np.floor(x).astype(int), np.floor(y).astype(int), np.floor(z).astype(int)
    xf, yf, zf = x - xi, y - yi, z - zi
    u, v, w = [t * t * (3 - 2 * t) for t in (xf, yf, zf)]
    xi &= 255; yi &= 255; zi &= 255

    def h(a, b, c):
        return val[p[p[p[a & 255] + (b & 255)] + (c & 255)]]
    c000, c100 = h(xi, yi, zi), h(xi + 1, yi, zi)
    c010, c110 = h(xi, yi + 1, zi), h(xi + 1, yi + 1, zi)
    c001, c101 = h(xi, yi, zi + 1), h(xi + 1, yi, zi + 1)
    c011, c111 = h(xi, yi + 1, zi + 1), h(xi + 1, yi + 1, zi + 1)
    x00 = c000 + u * (c100 - c000); x10 = c010 + u * (c110 - c010)
    x01 = c001 + u * (c101 - c001); x11 = c011 + u * (c111 - c011)
    y0 = x00 + v * (x10 - x00); y1 = x01 + v * (x11 - x01)
    return y0 + w * (y1 - y0)


def fbm(x, y, z, seed=0, octaves=6, gain=0.5):
    total = np.zeros_like(x, dtype=float); amp = 1.0; norm = 0.0
    for o in range(octaves):
        f = 2.0 ** o
        total += amp * noise3(x * f, y * f, z * f, seed + o * 17)
        norm += amp; amp *= gain
    return total / norm


def sphere_grid(w=W, h=H):
    """Súradnice bodov na guli pre obdĺžnikovú mapu (bez švu na okraji)."""
    lon = (np.arange(w) + 0.5) / w * 2 * np.pi
    lat = (0.5 - (np.arange(h) + 0.5) / h) * np.pi
    lon, lat = np.meshgrid(lon, lat)
    return np.cos(lat) * np.cos(lon), np.sin(lat), np.cos(lat) * np.sin(lon), lat, lon


def hexcol(s):
    return np.array([int(s[i:i + 2], 16) for i in (0, 2, 4)], dtype=float) / 255.0


def ramp(t, stops):
    """Farebný prechod: stops = [(poloha 0..1, 'rrggbb'), ...]."""
    t = np.clip(t, 0, 1)
    pos = np.array([s[0] for s in stops]); cols = np.array([hexcol(s[1]) for s in stops])
    return np.stack([np.interp(t, pos, cols[:, i]) for i in range(3)], axis=-1)


def stretch(a, lo=1, hi=99):
    l, h = np.percentile(a, lo), np.percentile(a, hi)
    return np.clip((a - l) / (h - l + 1e-9), 0, 1)


def save(rgb, slot, alpha=None):
    path = os.path.join(ART, slot + ".png")
    os.makedirs(os.path.dirname(path), exist_ok=True)
    arr = (np.clip(rgb, 0, 1) * 255).astype(np.uint8)
    if alpha is not None:
        arr = np.dstack([arr, (np.clip(alpha, 0, 1) * 255).astype(np.uint8)])
    Image.fromarray(arr).save(path, optimize=True)
    print("  " + os.path.relpath(path, ROOT))


def craters(x, y, z, n, seed, rmin=0.01, rmax=0.09):
    """Výšková mapa kráterov na guli (záporné = dno, kladné = val)."""
    rng = np.random.RandomState(seed)
    out = np.zeros_like(x)
    for _ in range(n):
        v = rng.normal(size=3); v /= np.linalg.norm(v)
        r = rmin + (rmax - rmin) * rng.rand() ** 3
        d = np.arccos(np.clip(x * v[0] + y * v[1] + z * v[2], -1, 1)) / r
        m = d < 1.6
        dd = d[m]
        out[m] += np.where(dd < 0.85, -0.5 * (1 - (dd / 0.85) ** 2), 0) + 0.45 * np.exp(-((dd - 1.0) / 0.16) ** 2)
    return out


def shade(rgb, height, strength=1.0):
    """Jemné tieňovanie podľa výškovej mapy, aby povrch pôsobil plasticky."""
    gx = np.roll(height, -1, 1) - np.roll(height, 1, 1)
    gy = np.roll(height, -1, 0) - np.roll(height, 1, 0)
    return rgb * (1.0 + strength * (gx + gy))[..., None]


# --- telesá ---------------------------------------------------------------------
def make_sun():
    x, y, z, lat, lon = sphere_grid()
    g = fbm(x * 9, y * 9, z * 9, 1, 5)
    cells = 1 - np.abs(2 * fbm(x * 26, y * 26, z * 26, 5, 3) - 1)
    t = stretch(0.55 * g + 0.45 * cells)
    rgb = ramp(t, [(0, "c23a00"), (0.3, "f06a00"), (0.6, "ffa51e"), (0.85, "ffd45a"), (1, "fff3b0")])
    spots = fbm(x * 3 + 4, y * 3, z * 3, 9, 3)
    m = np.clip((spots - 0.70) / 0.05, 0, 1) * (np.abs(lat) < 0.6)
    rgb = rgb * (1 - 0.6 * m[..., None])
    save(rgb, "planets/sun")


def make_mercury():
    x, y, z, lat, lon = sphere_grid()
    base = fbm(x * 3, y * 3, z * 3, 11, 6)
    cr = craters(x, y, z, 520, 12, 0.008, 0.11)
    h = base * 0.6 + cr * 0.3
    rgb = ramp(stretch(base + cr * 0.35), [(0, "4a4540"), (0.4, "7d766c"), (0.75, "a8a094"), (1, "cfc7ba")])
    save(shade(rgb, h, 1.6), "planets/mercury")


def make_venus():
    x, y, z, lat, lon = sphere_grid()
    w1 = fbm(x * 2, y * 2, z * 2, 21, 4) - 0.5
    sw = fbm(x * 2.5 + w1 * 2, y * 7 + w1 * 3, z * 2.5 + w1 * 2, 23, 6)
    t = stretch(sw + 0.25 * np.cos(lat * 5 + w1 * 6))
    rgb = ramp(t, [(0, "b97a2c"), (0.35, "d9a554"), (0.65, "ecc98a"), (1, "fbeccb")])
    save(rgb, "planets/venus")


def make_mars():
    x, y, z, lat, lon = sphere_grid()
    big = fbm(x * 1.6, y * 1.6, z * 1.6, 31, 5)
    det = fbm(x * 7, y * 7, z * 7, 33, 6)
    cr = craters(x, y, z, 160, 34, 0.008, 0.05)
    t = stretch(0.65 * big + 0.35 * det)
    rgb = ramp(t, [(0, "4d1c10"), (0.3, "8a3a1e"), (0.55, "bd5a2e"), (0.8, "d9824a"), (1, "ebb078")])
    rgb = shade(rgb, det * 0.5 + cr * 0.4, 1.8)
    cap = np.clip((np.abs(lat) - 1.40 + 0.06 * (det - 0.5) * 2) / 0.04, 0, 1)
    rgb = rgb * (1 - cap[..., None]) + np.array([0.96, 0.95, 0.93]) * cap[..., None]
    save(rgb, "planets/mars")


def _bands(seed, stops, turb=0.05, streak=0.35, detail=0.12):
    x, y, z, lat, lon = sphere_grid()
    w = fbm(x * 2.2, y * 5, z * 2.2, seed, 5) - 0.5
    v = lat / np.pi + 0.5 + turb * w
    rgb = ramp(v, stops)
    st = fbm(x * 3, y * 42, z * 3, seed + 3, 5) - 0.5
    ed = fbm(x * 10 + w * 3, y * 24, z * 10 + w * 3, seed + 5, 5) - 0.5
    rgb = rgb * (1 + streak * st + detail * ed)[..., None]
    return rgb, x, y, z, lat, lon


def _spot(rgb, lat, lon, lat0, lon0, rx, ry, col, strength=1.0):
    dx = np.angle(np.exp(1j * (lon - lon0))) / rx
    dy = (lat - lat0) / ry
    d = np.sqrt(dx * dx + dy * dy)
    m = np.clip(1.25 - d, 0, 1) ** 1.5 * strength
    swirl = 0.85 + 0.15 * np.cos(d * 9 - np.arctan2(dy, dx) * 2)
    return rgb * (1 - m[..., None]) + hexcol(col) * swirl[..., None] * m[..., None]


def make_jupiter():
    stops = [(0, "8f7a66"), (0.1, "a98a6c"), (0.2, "d9c4a2"), (0.28, "a8683e"), (0.36, "ead9ba"), (0.44, "f3e7cf"),
             (0.5, "c9895a"), (0.56, "f1e3c6"), (0.63, "9c5b34"), (0.7, "e6d2ae"), (0.8, "b98e66"), (0.9, "a08468"), (1, "8a7663")]
    rgb, x, y, z, lat, lon = _bands(41, stops, 0.06, 0.3, 0.2)
    rgb = _spot(rgb, lat, lon, -0.38, 2.2, 0.26, 0.12, "c2502c")
    save(rgb, "planets/jupiter")


def make_saturn():
    stops = [(0, "a89468"), (0.12, "c2aa74"), (0.25, "dcc690"), (0.38, "efe0b4"), (0.5, "f5e8c2"), (0.6, "e3cf9c"),
             (0.72, "d2b87e"), (0.85, "c4aa74"), (1, "9f8c66")]
    rgb, *_ = _bands(51, stops, 0.03, 0.14, 0.06)
    save(rgb, "planets/saturn")


def make_uranus():
    stops = [(0, "8fd3d8"), (0.3, "a9e6e8"), (0.5, "bdf0f1"), (0.7, "a6e4e7"), (1, "86cdd4")]
    rgb, *_ = _bands(61, stops, 0.02, 0.05, 0.03)
    save(rgb, "planets/uranus")


def make_neptune():
    stops = [(0, "1c2f9c"), (0.2, "2747c4"), (0.4, "3a66e2"), (0.5, "4a7df0"), (0.62, "3460dc"), (0.8, "2545be"), (1, "1a2b92")]
    rgb, x, y, z, lat, lon = _bands(71, stops, 0.04, 0.16, 0.1)
    rgb = _spot(rgb, lat, lon, -0.35, 4.0, 0.22, 0.11, "14237a", 0.85)
    cl = fbm(x * 4, y * 30, z * 4, 77, 5)
    m = np.clip((cl - 0.62) / 0.08, 0, 1) * np.exp(-((lat + 0.18) / 0.1) ** 2)
    rgb = rgb + 0.55 * m[..., None]
    save(rgb, "planets/neptune")


def make_clouds():
    """Oblaky Zeme – priehľadná vrstva nad planétou."""
    x, y, z, lat, lon = sphere_grid()
    w = fbm(x * 2, y * 2, z * 2, 81, 4) - 0.5
    c = fbm(x * 4 + w * 2.5, y * 6 + w * 2, z * 4 + w * 2.5, 83, 6)
    a = np.clip((c - 0.5) / 0.22, 0, 1) ** 1.3
    a *= 0.75 + 0.25 * np.cos(lat * 6)
    save(np.ones((H, W, 3)), "planets/earth_clouds", a * 0.9)


def make_rings():
    """Prstence ako pásik: zľava vnútorný okraj, sprava vonkajší."""
    n = 512
    rng = np.random.RandomState(5)
    t = np.linspace(0, 1, n)
    fine = np.interp(t, np.linspace(0, 1, 90), rng.rand(90)) * 0.5 + np.interp(t, np.linspace(0, 1, 23), rng.rand(23)) * 0.5
    a = np.zeros(n)
    for lo, hi, base in [(0.0, 0.26, 0.38), (0.27, 0.66, 0.92), (0.705, 0.93, 0.7), (0.945, 1.0, 0.3)]:
        m = (t >= lo) & (t <= hi)
        a[m] = base * (0.72 + 0.4 * fine[m])
    a *= np.clip(t / 0.03, 0, 1) * np.clip((1 - t) / 0.02, 0, 1)
    col = ramp(t, [(0, "8f7f62"), (0.28, "cdb98c"), (0.5, "efe0b6"), (0.7, "d9c69a"), (1, "b3a37e")]) * (0.85 + 0.3 * fine)[:, None]
    save(np.tile(col[None], (8, 1, 1)), "planets/saturn_rings", np.tile(np.clip(a, 0, 1)[None], (8, 1)))
    a = np.zeros(n)
    for c, wd, s in [(0.08, 0.012, 0.5), (0.2, 0.01, 0.45), (0.34, 0.012, 0.5), (0.52, 0.01, 0.45), (0.68, 0.014, 0.55), (0.9, 0.035, 0.9)]:
        a += s * np.exp(-((t - c) / wd) ** 2)
    save(np.tile(hexcol("d5dee6")[None, None], (8, n, 1)), "planets/uranus_rings", np.tile(np.clip(a, 0, 1)[None], (8, 1)))


def make_sky():
    """Hviezdne pozadie: Mliečna cesta, jemné hmloviny a tisíce hviezd."""
    w, h = 2048, 1024
    x, y, z, lat, lon = sphere_grid(w, h)
    nrm = np.array([0.25, 0.86, 0.44]); nrm /= np.linalg.norm(nrm)
    d = x * nrm[0] + y * nrm[1] + z * nrm[2]
    cloud = fbm(x * 3, y * 3, z * 3, 91, 6)
    dust = fbm(x * 6 + 3, y * 6, z * 6, 93, 5)
    band = np.exp(-(d / 0.2) ** 2) * (0.35 + 0.9 * cloud) * np.clip(1.25 - 1.5 * np.clip(dust - 0.45, 0, 1) * np.exp(-(d / 0.09) ** 2) * 3, 0.15, 1)
    rgb = np.zeros((h, w, 3)) + hexcol("04060f")
    rgb += band[..., None] * np.array([0.13, 0.14, 0.21])
    core = np.exp(-(d / 0.1) ** 2) * np.clip(x * 0.6 + z * 0.5 + 0.3, 0, 1) ** 2
    rgb += core[..., None] * np.array([0.16, 0.11, 0.06]) * (0.5 + cloud)[..., None]
    for seed, col, off in [(95, [0.10, 0.03, 0.14], 0.60), (97, [0.02, 0.09, 0.12], 0.62)]:
        nb = np.clip((fbm(x * 1.7, y * 1.7, z * 1.7, seed, 5) - off) / 0.25, 0, 1)
        rgb += nb[..., None] * np.array(col)
    rng = np.random.RandomState(7)
    n = 9000
    v = rng.normal(size=(n, 3)); v /= np.linalg.norm(v, axis=1)[:, None]
    extra = rng.normal(size=(5000, 3)); extra -= np.outer(extra @ nrm, nrm) * 0.88; extra /= np.linalg.norm(extra, axis=1)[:, None]
    v = np.vstack([v, extra])
    sx = ((np.arctan2(v[:, 2], v[:, 0]) % (2 * np.pi)) / (2 * np.pi) * w).astype(int) % w
    sy = np.clip(((0.5 - np.arcsin(v[:, 1]) / np.pi) * h).astype(int), 1, h - 2)
    br = 0.15 + 0.75 * rng.rand(len(v)) ** 8
    tint = np.stack([1 + 0.25 * (rng.rand(len(v)) - 0.5), np.ones(len(v)), 1 + 0.3 * (rng.rand(len(v)) - 0.5)], axis=1)
    for i in range(len(v)):
        c = br[i] * tint[i]
        rgb[sy[i], sx[i]] += c
        if br[i] > 0.6:
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                rgb[sy[i] + dy, (sx[i] + dx) % w] += c * 0.35
    save(rgb, "ui/space")


# --- pôda (bezšvové dlaždice 512 x 512 + mapa nerovností) ----------------------------
def tnoise(n, period, seed):
    rng = np.random.RandomState(seed)
    g = rng.rand(period, period)
    c = (np.arange(n) + 0.5) / n * period
    xi = np.floor(c).astype(int); f = c - xi; u = f * f * (3 - 2 * f)
    x0, x1 = xi % period, (xi + 1) % period
    a = g[np.ix_(x0, x0)]; b = g[np.ix_(x0, x1)]; cc = g[np.ix_(x1, x0)]; dd = g[np.ix_(x1, x1)]
    U = u[None, :]; V = u[:, None]
    return (a * (1 - U) + b * U) * (1 - V) + (cc * (1 - U) + dd * U) * V


def tfbm(n, seed, base=4, octaves=6, gain=0.55):
    t = np.zeros((n, n)); amp = 1.0; norm = 0.0
    for o in range(octaves):
        t += amp * tnoise(n, base * 2 ** o, seed + o); norm += amp; amp *= gain
    return t / norm


def tcraters(n, count, seed, rmin=0.02, rmax=0.12):
    rng = np.random.RandomState(seed)
    c = (np.arange(n) + 0.5) / n
    X, Y = np.meshgrid(c, c)
    out = np.zeros((n, n))
    for _ in range(count):
        cx, cy = rng.rand(2); r = rmin + (rmax - rmin) * rng.rand() ** 2.5
        dx = np.abs(X - cx); dx = np.minimum(dx, 1 - dx)
        dy = np.abs(Y - cy); dy = np.minimum(dy, 1 - dy)
        d = np.sqrt(dx * dx + dy * dy) / r
        out += np.where(d < 0.85, -0.5 * (1 - (d / 0.85) ** 2), 0) + 0.4 * np.exp(-((d - 1.0) / 0.15) ** 2)
    return out


def save_ground(slot, height, stops, bump=6.0, tint=None):
    hs = stretch(height, 0.5, 99.5)
    rgb = ramp(hs, stops)
    if tint is not None:
        rgb = rgb * (1 - tint[1][..., None]) + hexcol(tint[0]) * tint[1][..., None]
    occ = 0.82 + 0.18 * stretch(height - 0.5 * (np.roll(height, 6, 0) + np.roll(height, 6, 1)))
    save(rgb * occ[..., None], "surfaces/" + slot)
    gx = (np.roll(height, -1, 1) - np.roll(height, 1, 1)) * bump
    gy = (np.roll(height, -1, 0) - np.roll(height, 1, 0)) * bump
    nz = np.ones_like(gx); ln = np.sqrt(gx * gx + gy * gy + 1)
    nm = np.stack([-gx / ln, -gy / ln, nz / ln], -1) * 0.5 + 0.5
    save(nm, "surfaces/" + slot + "_n")


def make_surfaces():
    n = 512
    f = lambda s, b=4, o=6: tfbm(n, s, b, o)
    # Merkúr a Mesiac: prach a krátery
    save_ground("mercury", f(101) + 0.5 * tcraters(n, 26, 102), [(0, "45413c"), (0.5, "847d73"), (1, "b3ab9e")], 9)
    save_ground("earth", f(111) + 0.55 * tcraters(n, 30, 112), [(0, "5c5c5e"), (0.5, "9a9a9c"), (1, "d6d6d8")], 9)
    # Venuša: popraskané lávové dosky
    cells = 1 - np.abs(2 * f(121, 6, 4) - 1)
    save_ground("venus", f(122) * 0.7 + 0.5 * cells ** 3, [(0, "5a3413"), (0.5, "9c5f26"), (1, "cf9144")], 8)
    # Mars: duny a kamienky
    c = (np.arange(n) + 0.5) / n; X, Y = np.meshgrid(c, c)
    dunes = 0.5 + 0.5 * np.sin(2 * np.pi * (6 * Y + 1 * X) + 5 * (f(131, 3, 3) - 0.5))
    save_ground("mars", f(132) * 0.8 + 0.25 * dunes + 0.25 * tfbm(n, 133, 32, 3), [(0, "6e2f18"), (0.5, "b5582f"), (1, "e09a66")], 7)
    # Európa: ľad s hnedastými prasklinami
    ridges = 1 - np.abs(2 * f(141, 3, 5) - 1)
    crack = np.clip((ridges - 0.9) / 0.1, 0, 1)
    save_ground("jupiter", f(142) * 0.6 - 0.5 * crack, [(0, "8497ac"), (0.5, "b9c6d4"), (1, "dfe7ee")], 7, ("8a6a52", crack * 0.75))
    # Titan: tmavé duny a okruhliaky
    dunes = 0.5 + 0.5 * np.sin(2 * np.pi * (5 * Y) + 4 * (f(151, 3, 3) - 0.5))
    save_ground("saturn", f(152) * 0.8 + 0.3 * dunes, [(0, "3a2710"), (0.5, "8a5a22"), (1, "c48c3c")], 6)
    # Titania: ľad, krátery a zlomy
    save_ground("uranus", f(161) + 0.45 * tcraters(n, 18, 162) - 0.3 * np.clip(((1 - np.abs(2 * f(163, 2, 4) - 1)) - 0.9) / 0.1, 0, 1),
                [(0, "5f656e"), (0.5, "a3aab3"), (1, "dde2e8")], 8)
    # Triton: ružovkastý dusíkový ľad s jamkami ("melónový" terén)
    pits = 1 - np.abs(2 * tfbm(n, 171, 10, 3) - 1)
    save_ground("neptune", f(172) * 0.6 + 0.5 * pits ** 2, [(0, "8f8791"), (0.5, "c9b8c0"), (1, "f0e6ea")], 7)


JOBS = {"sun": make_sun, "mercury": make_mercury, "venus": make_venus, "mars": make_mars, "jupiter": make_jupiter,
        "saturn": make_saturn, "uranus": make_uranus, "neptune": make_neptune, "clouds": make_clouds,
        "rings": make_rings, "sky": make_sky, "surfaces": make_surfaces}

if __name__ == "__main__":
    for name in (sys.argv[1:] or list(JOBS)):
        if name not in JOBS:
            sys.exit("Neznáma položka: %s. Možnosti: %s" % (name, ", ".join(JOBS)))
        print(name)
        JOBS[name]()
