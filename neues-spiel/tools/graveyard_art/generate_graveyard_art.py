"""Friedhof (Dungeon 2): Boden-Tileset und Deko als Pixel-Art, prozedural erzeugt.

Aufruf:  python tools/graveyard_art/generate_graveyard_art.py [Zielordner]
Standard-Ziel: assets/maps/graveyard

Erzeugt
- graveyard_ground.png: 768 x 2304 px, Kacheln 96 px, 8 x 24. Die oberen 8 Zeilen sind ein
  nahtloses 768er-Grundmuster (es wiederholt sich in beide Richtungen ohne Naht). Die Zeilen 8-15
  und 16-23 sind zwei Varianten: gleiche Ränder, nur im Inneren jeder Kachel zusätzliche Details
  (Laub, Steinchen, Pilze, Knochen, Moos). Daraus wählt das Spiel je Zelle (MapChunkPlanner).
- Deko als einzelne PNGs mit eingebranntem weichem Schatten (Licht von oben links).

Alles deterministisch (feste Seeds). Gezeichnet wird in Weltgröße (mit Supersampling), danach
"verpixelt" (pixelize): auf 1/PIXEL verkleinert, Alpha hart (voll, halb für Schatten, leer), Farben
auf eine kleine Palette reduziert (ohne Dithering), harte 1-px-Kontur um stehende Deko, dann mit
Nearest wieder auf Weltgröße vergrößert. Ein Kunstpixel ist so PIXEL Weltpixel groß, wie bei den
Figuren (Maßstab 3); im Spiel ohne Glättung gezeichnet.
"""
import math
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

OUT = sys.argv[1] if len(sys.argv) > 1 else os.path.join("assets", "maps", "graveyard")
os.makedirs(OUT, exist_ok=True)

TILE = 96
PERIOD = 768
VARIANTS = 3
## Weltpixel je Kunstpixel (wie der Maßstab der Figuren).
PIXEL = 3
## Farben der Palette: Boden (ganzer Atlas gemeinsam) und je Deko-Bild.
GROUND_COLORS = 28
DECO_COLORS = 16


def hx(s):
    s = s.lstrip("#")
    return np.array([int(s[0:2], 16), int(s[2:4], 16), int(s[4:6], 16)], np.float32) / 255.0


# Nacht-Friedhof: entsättigtes Grün, kalte Erde, grauer Stein mit Moos, dunkles Holz.
GRASS_D, GRASS_M, GRASS_L, GRASS_T = hx("1f2818"), hx("33402a"), hx("4c5a37"), hx("6f7c4a")
DIRT_D, DIRT_M, DIRT_L = hx("2a231c"), hx("41362b"), hx("5d4e3e")
MOSS_D, MOSS_M, MOSS_L = hx("2f3a1c"), hx("4f5e2a"), hx("75843d")
STONE_D, STONE_M, STONE_L = hx("4a4b4f"), hx("7d7c78"), hx("b2afa5")
WOOD_D, WOOD_M, WOOD_L = hx("2f2016"), hx("5a3d26"), hx("86603d")
IRON_D, IRON_M, IRON_L = hx("26272b"), hx("45474d"), hx("7d808a")
BONE_D, BONE_M, BONE_L = hx("8b8473"), hx("c9c1a8"), hx("ece6d2")
LEAF = [hx("6b4a22"), hx("7c5a28"), hx("5a3c1e"), hx("8a6a30"), hx("4c3a20")]
OUTLINE = hx("12120f")


# ------------------------------------------------------------------ Grundwerkzeuge

def periodic_noise(n, feature_px, seed):
    """Nahtloses Rauschen n x n (Wiederholung alle n px), Strukturgröße etwa feature_px, -1..1."""
    rng = np.random.default_rng(seed)
    white = rng.standard_normal((n, n))
    fy = np.fft.fftfreq(n)[:, None]
    fx = np.fft.fftfreq(n)[None, :]
    sigma = 1.0 / max(feature_px, 1.0)
    filt = np.exp(-(fx * fx + fy * fy) / (2.0 * sigma * sigma))
    field = np.real(np.fft.ifft2(np.fft.fft2(white) * filt))
    field -= field.mean()
    field /= np.abs(field).max() + 1e-9
    return field.astype(np.float32)


def noise(h, w, feature_px, seed):
    n = max(h, w)
    size = 1 << int(math.ceil(math.log2(n)))
    return periodic_noise(size, feature_px, seed)[:h, :w]


def smoothstep(a, b, x):
    t = np.clip((x - a) / (b - a), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def lerp(a, b, t):
    t = t[..., None] if np.ndim(t) == 2 else t
    return a + (b - a) * t


def over(dst, src):
    """Alpha-Compositing (RGBA float, nicht vormultipliziert): src über dst."""
    sa = src[..., 3:4]
    da = dst[..., 3:4]
    out_a = sa + da * (1.0 - sa)
    rgb = (src[..., :3] * sa + dst[..., :3] * da * (1.0 - sa)) / np.maximum(out_a, 1e-6)
    return np.concatenate([rgb, out_a], axis=-1)


def downsample(rgba, factor):
    """Kastenfilter auf vormultipliziertem Alpha."""
    h, w = rgba.shape[0] // factor, rgba.shape[1] // factor
    a = rgba[..., 3:4]
    pre = np.concatenate([rgba[..., :3] * a, a], axis=-1)
    pre = pre[: h * factor, : w * factor].reshape(h, factor, w, factor, 4).mean(axis=(1, 3))
    alpha = pre[..., 3:4]
    rgb = pre[..., :3] / np.maximum(alpha, 1e-6)
    return np.concatenate([rgb, alpha], axis=-1)


def mask_from(draw_fn, w, h):
    im = Image.new("L", (w, h), 0)
    draw_fn(ImageDraw.Draw(im))
    return np.asarray(im, np.float32) / 255.0


def blur(arr, radius):
    im = Image.fromarray(np.clip(arr * 255.0, 0, 255).astype(np.uint8))
    return np.asarray(im.filter(ImageFilter.GaussianBlur(radius)), np.float32) / 255.0


def bevel(mask, radius, light=(-0.6, -0.8)):
    """Licht von oben links auf eine Form: >0 beleuchtet, <0 abgewandt."""
    soft = blur(mask, radius)
    gy, gx = np.gradient(soft)
    lit = -(gx * light[0] + gy * light[1]) * radius * 2.2
    return np.clip(lit, -1.0, 1.0)


def solid(mask, rgb):
    out = np.zeros(mask.shape + (4,), np.float32)
    out[..., :3] = rgb
    out[..., 3] = mask
    return out


def to_image(rgba):
    return Image.fromarray(np.clip(rgba * 255.0 + 0.5, 0, 255).astype(np.uint8))


def pixelize(rgba, colors, outline):
    """Weltbild -> Pixel-Art in Weltgröße (siehe Kopf der Datei)."""
    h, w = rgba.shape[:2]
    ph, pw = -(-h // PIXEL) * PIXEL, -(-w // PIXEL) * PIXEL
    padded = np.zeros((ph, pw, 4), np.float32)
    padded[:h, :w] = rgba
    small = downsample(padded, PIXEL)
    alpha = small[..., 3]
    solid_mask = alpha >= 0.5
    alpha_q = np.where(solid_mask, 1.0, np.where(alpha >= 0.15, 0.5, 0.0)).astype(np.float32)
    rgb = np.clip(small[..., :3], 0.0, 1.0)
    im = Image.fromarray((rgb * 255.0 + 0.5).astype(np.uint8))
    pal = im.quantize(colors, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE)
    rgb_q = np.asarray(pal.convert("RGB"), np.float32) / 255.0
    if outline:
        grown = np.zeros_like(solid_mask)
        grown[1:, :] |= solid_mask[:-1, :]
        grown[:-1, :] |= solid_mask[1:, :]
        grown[:, 1:] |= solid_mask[:, :-1]
        grown[:, :-1] |= solid_mask[:, 1:]
        ring = grown & ~solid_mask
        rgb_q[ring] = OUTLINE
        alpha_q[ring] = 1.0
    out = np.concatenate([rgb_q, alpha_q[..., None]], axis=-1)
    out = out.repeat(PIXEL, axis=0).repeat(PIXEL, axis=1)
    return out[:ph, :pw]


# ------------------------------------------------------------------ Boden

def wrap_positions(x, y, extent, n):
    """Kopien eines Elements, damit es über den Rand des periodischen Bildes weiterläuft."""
    for dx in (-n, 0, n):
        for dy in (-n, 0, n):
            if -extent <= x + dx <= n + extent and -extent <= y + dy <= n + extent:
                yield x + dx, y + dy


def ground_base(seed=7):
    ss = 2
    n = PERIOD * ss
    big = periodic_noise(n, 140 * ss, seed + 1)
    mid = periodic_noise(n, 26 * ss, seed + 2)
    fine = periodic_noise(n, 5 * ss, seed + 3)
    grain = periodic_noise(n, 1.2 * ss, seed + 4)

    # Erde gegen Gras: große Flecken, ausgefranst durch mittleres Rauschen.
    dirt = smoothstep(0.18, 0.42, big + 0.22 * mid)
    moss = smoothstep(0.35, 0.6, -big + 0.3 * periodic_noise(n, 60 * ss, seed + 5)) * (1.0 - dirt)

    grass_col = lerp(GRASS_D, GRASS_M, smoothstep(-0.6, 0.6, mid + 0.4 * fine))
    grass_col = lerp(grass_col, GRASS_L, smoothstep(0.55, 1.0, fine) * 0.5)
    dirt_col = lerp(DIRT_D, DIRT_M, smoothstep(-0.7, 0.7, mid * 0.6 + fine * 0.6))
    dirt_col = lerp(dirt_col, DIRT_L, smoothstep(0.6, 1.0, grain) * 0.6)
    moss_col = lerp(MOSS_D, MOSS_M, smoothstep(-0.5, 0.8, fine))
    col = lerp(grass_col, dirt_col, dirt)
    col = lerp(col, moss_col, moss * 0.8)
    col *= (1.0 + 0.10 * grain[..., None] + 0.06 * mid[..., None])

    base = np.concatenate([col, np.ones((n, n, 1), np.float32)], axis=-1)
    layer = Image.new("RGBA", (n, n), (0, 0, 0, 0))
    draw = ImageDraw.Draw(layer)
    rng = np.random.default_rng(seed + 10)

    # Steinchen in der Erde.
    for _ in range(900):
        x, y = rng.uniform(0, n, 2)
        if dirt[int(y) % n, int(x) % n] < 0.5:
            continue
        r = rng.uniform(1.5, 4.5) * ss
        shade = rng.uniform(0.75, 1.1)
        c_dark = tuple(int(v * 255 * shade) for v in STONE_D * 0.8) + (230,)
        c_mid = tuple(int(v * 255 * shade) for v in STONE_M * 0.85) + (255,)
        c_hi = tuple(int(min(1.0, v * shade) * 255) for v in STONE_L * 0.9) + (200,)
        for px, py in wrap_positions(x, y, r * 2, n):
            draw.ellipse([px - r, py - r * 0.6 + r * 0.25, px + r, py + r * 0.6 + r * 0.25], fill=c_dark)
            draw.ellipse([px - r, py - r * 0.6, px + r, py + r * 0.6], fill=c_mid)
            draw.ellipse([px - r * 0.6, py - r * 0.5, px, py - r * 0.05], fill=c_hi)

    # Grashalme: viele kurze Striche, dunkler Fuß, helle Spitze, dichter im Gras.
    for _ in range(52000):
        x, y = rng.uniform(0, n, 2)
        d = dirt[int(y) % n, int(x) % n]
        if rng.random() < d * 0.93:
            continue
        length = rng.uniform(4.0, 11.0) * ss
        tilt = rng.normal(0.0, 0.35)
        tip_x, tip_y = x + math.sin(tilt) * length, y - math.cos(tilt) * length
        t = rng.random()
        c = GRASS_M + (GRASS_T - GRASS_M) * t * 0.9
        c = c * rng.uniform(0.8, 1.1)
        base_c = tuple(int(v * 255) for v in GRASS_D * 0.9) + (210,)
        tip_c = tuple(int(min(1.0, v) * 255) for v in c) + (235,)
        width = max(1, int(round(ss * rng.uniform(0.7, 1.3))))
        mx, my = (x + tip_x) / 2, (y + tip_y) / 2
        for ox, oy in wrap_positions(x, y, length + 2, n):
            dx, dy = ox - x, oy - y
            draw.line([(x + dx, y + dy), (mx + dx, my + dy)], fill=base_c, width=width + 1)
            draw.line([(mx + dx, my + dy), (tip_x + dx, tip_y + dy)], fill=tip_c, width=width)

    # Vereinzelte blasse Blüten und Kleeblätter.
    for _ in range(70):
        x, y = rng.uniform(0, n, 2)
        if dirt[int(y) % n, int(x) % n] > 0.3:
            continue
        r = rng.uniform(1.2, 2.0) * ss
        petal = (150, 156, 168, 170) if rng.random() < 0.7 else (140, 126, 160, 170)
        for px, py in wrap_positions(x, y, r * 3, n):
            for k in range(5):
                a = k / 5 * math.tau
                cx, cy = px + math.cos(a) * r, py + math.sin(a) * r * 0.8
                draw.ellipse([cx - r * 0.7, cy - r * 0.6, cx + r * 0.7, cy + r * 0.6], fill=petal)
            draw.ellipse([px - r * 0.5, py - r * 0.5, px + r * 0.5, py + r * 0.5], fill=(214, 186, 96, 255))

    details = np.asarray(layer, np.float32) / 255.0
    out = over(base, details)
    # Weiche Großflächen-Helligkeit gegen Gleichförmigkeit.
    out[..., :3] *= (1.0 + 0.08 * periodic_noise(n, 220 * ss, seed + 6))[..., None]
    return downsample(out, ss)


def draw_interior_details(tile_rgba, rng, kind):
    """Zusätzliche Details nur im Inneren einer Kachel (Abstand zum Rand), damit die Ränder gleich
    bleiben wie im Grundmuster."""
    ss = 4
    size = TILE * ss
    margin = 18 * ss
    layer = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    draw = ImageDraw.Draw(layer)

    def rnd_point(pad=0):
        return rng.uniform(margin + pad, size - margin - pad, 2)

    def leaf(x, y, r):
        c = LEAF[rng.integers(len(LEAF))] * rng.uniform(0.85, 1.15)
        a = rng.uniform(0, math.tau)
        pts = []
        for k in range(12):
            t = k / 12 * math.tau
            rr = r * (0.55 + 0.45 * abs(math.cos(t)))
            px = math.cos(t) * rr
            py = math.sin(t) * rr * 0.45
            pts.append((x + px * math.cos(a) - py * math.sin(a), y + px * math.sin(a) + py * math.cos(a)))
        draw.polygon(pts, fill=tuple(int(min(1, v) * 255) for v in c) + (240,))
        draw.line([pts[0], pts[6]], fill=tuple(int(v * 200) for v in c) + (200,), width=ss)

    def pebble(x, y, r):
        s = rng.uniform(0.8, 1.1)
        draw.ellipse([x - r, y - r * 0.55 + r * 0.3, x + r, y + r * 0.55 + r * 0.3], fill=(20, 20, 18, 120))
        draw.ellipse([x - r, y - r * 0.6, x + r, y + r * 0.6], fill=tuple(int(v * 255 * s) for v in STONE_M) + (255,))
        draw.ellipse([x - r * 0.7, y - r * 0.55, x + r * 0.1, y - r * 0.05], fill=tuple(int(min(1, v * s) * 255) for v in STONE_L) + (210,))

    def mushroom(x, y, r):
        draw.ellipse([x - r * 1.2, y - r * 0.2, x + r * 1.2, y + r * 0.5], fill=(15, 15, 12, 110))
        draw.rectangle([x - r * 0.25, y - r * 1.1, x + r * 0.25, y], fill=(205, 196, 170, 255))
        draw.pieslice([x - r, y - r * 1.9, x + r, y - r * 0.5], 180, 360, fill=(150, 86, 60, 255))
        draw.ellipse([x - r * 0.45, y - r * 1.65, x - r * 0.1, y - r * 1.35], fill=(226, 214, 190, 230))
        draw.ellipse([x + r * 0.2, y - r * 1.5, x + r * 0.45, y - r * 1.3], fill=(226, 214, 190, 230))

    def bone(x, y, length):
        a = rng.uniform(0, math.pi)
        dx, dy = math.cos(a) * length / 2, math.sin(a) * length / 2 * 0.6
        col = tuple(int(v * 255) for v in BONE_M) + (255,)
        draw.line([(x - dx, y - dy + 3 * ss), (x + dx, y + dy + 3 * ss)], fill=(15, 15, 12, 100), width=5 * ss)
        draw.line([(x - dx, y - dy), (x + dx, y + dy)], fill=col, width=4 * ss)
        for ex, ey in ((x - dx, y - dy), (x + dx, y + dy)):
            for o in (-1, 1):
                ox, oy = -math.sin(a) * 2.2 * ss * o, math.cos(a) * 2.2 * ss * o
                draw.ellipse([ex + ox - 2.6 * ss, ey + oy - 2.6 * ss, ex + ox + 2.6 * ss, ey + oy + 2.6 * ss], fill=col)
        draw.line([(x - dx * 0.8, y - dy * 0.8 - ss), (x + dx * 0.8, y + dy * 0.8 - ss)], fill=tuple(int(v * 255) for v in BONE_L) + (200,), width=ss)

    def moss_clump(x, y, r):
        for _ in range(26):
            ox, oy = rng.normal(0, r * 0.45, 2)
            rr = rng.uniform(0.25, 0.5) * r
            c = (MOSS_D + (MOSS_M - MOSS_D) * rng.random()) * 1.05
            draw.ellipse([x + ox - rr, y + oy * 0.7 - rr * 0.8, x + ox + rr, y + oy * 0.7 + rr * 0.8], fill=tuple(int(v * 255) for v in c) + (220,))

    def crack(x, y, length):
        pts = [(x, y)]
        a = rng.uniform(0, math.tau)
        for _ in range(6):
            a += rng.normal(0, 0.6)
            step = length / 6
            pts.append((pts[-1][0] + math.cos(a) * step, pts[-1][1] + math.sin(a) * step))
        draw.line(pts, fill=(18, 14, 10, 170), width=int(1.6 * ss))

    if kind == 1:
        for _ in range(rng.integers(5, 11)):
            leaf(*rnd_point(6 * ss), rng.uniform(4.5, 7.0) * ss)
        for _ in range(rng.integers(1, 4)):
            pebble(*rnd_point(5 * ss), rng.uniform(2.5, 4.5) * ss)
        if rng.random() < 0.45:
            x, y = rnd_point(10 * ss)
            for k in range(rng.integers(1, 4)):
                mushroom(x + rng.uniform(-6, 6) * ss, y + rng.uniform(-3, 3) * ss, rng.uniform(2.6, 4.2) * ss)
    else:
        if rng.random() < 0.55:
            moss_clump(*rnd_point(14 * ss), rng.uniform(12, 18) * ss)
        if rng.random() < 0.18:
            bone(*rnd_point(12 * ss), rng.uniform(14, 20) * ss)
        if rng.random() < 0.5:
            crack(*rnd_point(16 * ss), rng.uniform(18, 30) * ss)
        for _ in range(rng.integers(0, 4)):
            leaf(*rnd_point(6 * ss), rng.uniform(4.0, 6.0) * ss)
        for _ in range(rng.integers(0, 3)):
            pebble(*rnd_point(5 * ss), rng.uniform(2.0, 3.6) * ss)

    detail = downsample(np.asarray(layer, np.float32) / 255.0, ss)
    return over(tile_rgba, detail)


def build_ground():
    base = ground_base()
    rows = PERIOD // TILE
    atlas = np.zeros((PERIOD * VARIANTS, PERIOD, 4), np.float32)
    atlas[:PERIOD] = base
    rng = np.random.default_rng(99)
    for variant in range(1, VARIANTS):
        for ty in range(rows):
            for tx in range(rows):
                tile = base[ty * TILE:(ty + 1) * TILE, tx * TILE:(tx + 1) * TILE].copy()
                tile = draw_interior_details(tile, rng, variant)
                y0 = variant * PERIOD + ty * TILE
                atlas[y0:y0 + TILE, tx * TILE:(tx + 1) * TILE] = tile
    atlas[..., 3] = 1.0
    atlas = pixelize(atlas, GROUND_COLORS, outline=False)
    to_image(atlas).convert("RGB").save(os.path.join(OUT, "graveyard_ground.png"), optimize=True)
    return base


# ------------------------------------------------------------------ Deko

SS = 4


class Canvas:
    """Ein Deko-Bild in SS-facher Auflösung; Koordinaten in Endpixeln."""

    def __init__(self, w, h):
        self.w, self.h = w, h
        self.rgba = np.zeros((h * SS, w * SS, 4), np.float32)

    def mask(self, fn):
        return mask_from(lambda d: fn(d, SS), self.w * SS, self.h * SS)

    def paint(self, layer):
        self.rgba = over(self.rgba, layer)

    def shadow(self, cx, cy, rx, ry, strength=0.5, soft=4.0):
        m = self.mask(lambda d, s: d.ellipse([(cx - rx) * s, (cy - ry) * s, (cx + rx) * s, (cy + ry) * s], fill=255))
        m = blur(m, soft * SS) * strength
        self.paint(solid(m, hx("0b0d08")))

    def save(self, name, outline=True):
        out = pixelize(downsample(self.rgba, SS), DECO_COLORS, outline)
        to_image(out).save(os.path.join(OUT, name + ".png"), optimize=True)
        return out


def material(mask, dark, mid, light, seed, feature=6.0, bevel_r=2.5, grain=0.12):
    h, w = mask.shape
    n1 = noise(h, w, feature * SS, seed)
    n2 = noise(h, w, 1.4 * SS, seed + 1)
    lit = bevel(mask, bevel_r * SS)
    t = np.clip(0.5 + 0.55 * lit + 0.18 * n1, 0.0, 1.0)
    col = np.where(t[..., None] < 0.5, lerp(dark, mid, t * 2.0), lerp(mid, light, t * 2.0 - 1.0))
    col *= (1.0 + grain * n2)[..., None]
    out = np.zeros((h, w, 4), np.float32)
    out[..., :3] = col
    out[..., 3] = mask
    return out


def add_moss(canvas, mask, seed, amount=0.5, from_bottom=True):
    h, w = mask.shape
    n = noise(h, w, 5 * SS, seed)
    fine = noise(h, w, 1.2 * SS, seed + 3)
    ys = np.linspace(0.0, 1.0, h)[:, None]
    bias = ys if from_bottom else 1.0 - ys
    cover = smoothstep(0.55, 0.85, n * 0.6 + bias * amount + fine * 0.15) * mask
    col = lerp(MOSS_D, MOSS_L, smoothstep(-0.6, 0.9, fine + n * 0.4))
    layer = np.concatenate([col, cover[..., None] * 0.92], axis=-1)
    canvas.paint(layer)


def add_lines(canvas, fn, color, alpha=1.0):
    m = canvas.mask(fn) * alpha
    canvas.paint(solid(m, color))


def headstone_round(name, seed, w=60, h=96, tilt=0.0, broken=False):
    c = Canvas(w, h)
    foot_y = h - 14
    sw, sh = 42, 58
    left, top = (w - sw) / 2, foot_y - sh
    c.shadow(w / 2 + 6, foot_y + 2, 26, 7, 0.55, 3.5)
    # Grabhügel davor (flach, Erde mit Gras).
    mound = c.mask(lambda d, s: d.ellipse([(w / 2 - 25) * s, (foot_y - 4) * s, (w / 2 + 25) * s, (h - 2) * s], fill=255))
    mlayer = material(mound, DIRT_D, DIRT_M, DIRT_L, seed + 20, 3.0, 3.5, 0.2)
    c.paint(mlayer)
    add_moss(c, mound, seed + 21, 0.2, False)

    def stone(d, s):
        cx = w / 2
        r = sw / 2
        pts = []
        for k in range(0, 181, 6):
            a = math.radians(180 + k)
            pts.append((cx + math.cos(a) * r, top + r + math.sin(a) * r))
        pts += [(cx + r, foot_y), (cx - r, foot_y)]
        if broken:
            pts = [(x, max(y, top + 12 + (x - left) * 0.45)) if x > cx - 6 else (x, y) for x, y in pts]
        pts = [(cx + (x - cx) * math.cos(tilt) - (y - foot_y) * math.sin(tilt), foot_y + (x - cx) * math.sin(tilt) + (y - foot_y) * math.cos(tilt)) for x, y in pts]
        d.polygon([(x * s, y * s) for x, y in pts], fill=255)

    side = c.mask(lambda d, s: stone(d, s))
    side = np.roll(side, (int(-2 * SS), int(3 * SS)), axis=(0, 1))
    c.paint(material(side, STONE_D * 0.7, STONE_D, STONE_M * 0.8, seed + 1, 6, 1.5))
    m = c.mask(stone)
    c.paint(material(m, STONE_D, STONE_M, STONE_L, seed, 7, 2.2))
    add_moss(c, m, seed + 5, 0.55)
    # Gravur: Kreuz und Zeilen, eingeschnitten (dunkel mit heller Unterkante).
    cx, cy = w / 2, top + 20

    def engraving(d, s, dy=0.0):
        d.line([(cx * s, (cy - 8 + dy) * s), (cx * s, (cy + 9 + dy) * s)], fill=255, width=int(2.2 * s))
        d.line([((cx - 6) * s, (cy - 2 + dy) * s), ((cx + 6) * s, (cy - 2 + dy) * s)], fill=255, width=int(2.2 * s))
        for row in range(3):
            y = cy + 16 + row * 6 + dy
            half = 13 - row * 3
            d.line([((cx - half) * s, y * s), ((cx + half) * s, y * s)], fill=255, width=int(1.4 * s))

    if not broken and tilt == 0.0:
        add_lines(c, lambda d, s: engraving(d, s, 0.7), STONE_L, 0.55)
        add_lines(c, engraving, STONE_D * 0.55, 0.9)
    crack_m = c.mask(lambda d, s: d.line([((left + 30) * s, (top + 8) * s), ((left + 26) * s, (top + 22) * s), ((left + 31) * s, (top + 33) * s)], fill=255, width=int(1.1 * s)))
    if tilt != 0.0:
        c.paint(solid(crack_m * m * 0.8, STONE_D * 0.4))
    if broken:
        frag = c.mask(lambda d, s: d.polygon([((w / 2 + 6) * s, (foot_y + 2) * s), ((w / 2 + 20) * s, (foot_y - 1) * s), ((w / 2 + 24) * s, (foot_y + 6) * s), ((w / 2 + 10) * s, (foot_y + 9) * s)], fill=255))
        c.paint(material(frag, STONE_D, STONE_M, STONE_L, seed + 9, 4, 1.5))
    c.save(name)
    return (w / 2, foot_y)


def headstone_cross(name, seed, w=56, h=104):
    c = Canvas(w, h)
    foot_y = h - 14
    c.shadow(w / 2 + 7, foot_y + 2, 24, 7, 0.55, 3.5)
    mound = c.mask(lambda d, s: d.ellipse([(w / 2 - 22) * s, (foot_y - 4) * s, (w / 2 + 22) * s, (h - 2) * s], fill=255))
    c.paint(material(mound, DIRT_D, DIRT_M, DIRT_L, seed + 20, 3.0, 3.5, 0.2))
    add_moss(c, mound, seed + 21, 0.25, False)
    cx = w / 2

    def cross(d, s):
        d.rectangle([(cx - 5) * s, (foot_y - 76) * s, (cx + 5) * s, foot_y * s], fill=255)
        d.rectangle([(cx - 19) * s, (foot_y - 60) * s, (cx + 19) * s, (foot_y - 50) * s], fill=255)
        d.ellipse([(cx - 10) * s, (foot_y - 65) * s, (cx + 10) * s, (foot_y - 45) * s], outline=255, width=int(3.2 * s))
        d.rectangle([(cx - 10) * s, (foot_y - 7) * s, (cx + 10) * s, foot_y * s], fill=255)

    side = np.roll(c.mask(cross), (int(-2 * SS), int(3 * SS)), axis=(0, 1))
    c.paint(material(side, STONE_D * 0.7, STONE_D, STONE_M * 0.8, seed + 1, 6, 1.5))
    m = c.mask(cross)
    c.paint(material(m, STONE_D, STONE_M, STONE_L, seed, 6, 1.6))
    add_moss(c, m, seed + 4, 0.5)
    c.save(name)
    return (cx, foot_y)


def obelisk(name, seed, w=58, h=148):
    c = Canvas(w, h)
    foot_y = h - 10
    cx = w / 2
    c.shadow(cx + 9, foot_y, 26, 8, 0.6, 4)

    def base(d, s):
        d.rectangle([(cx - 21) * s, (foot_y - 16) * s, (cx + 21) * s, foot_y * s], fill=255)
        d.rectangle([(cx - 16) * s, (foot_y - 26) * s, (cx + 16) * s, (foot_y - 15) * s], fill=255)

    def shaft(d, s):
        d.polygon([((cx - 11) * s, (foot_y - 26) * s), ((cx + 11) * s, (foot_y - 26) * s), ((cx + 7) * s, (foot_y - 118) * s), (cx * s, (foot_y - 132) * s), ((cx - 7) * s, (foot_y - 118) * s)], fill=255)

    bm = c.mask(base)
    c.paint(material(bm, STONE_D, STONE_M * 0.95, STONE_L * 0.95, seed, 6, 1.2))
    sm = c.mask(shaft)
    # Rechte Seite dunkler (Licht von links).
    right = c.mask(lambda d, s: d.polygon([(cx * s, (foot_y - 26) * s), ((cx + 11) * s, (foot_y - 26) * s), ((cx + 7) * s, (foot_y - 118) * s), (cx * s, (foot_y - 132) * s)], fill=255))
    c.paint(material(sm, STONE_D, STONE_M, STONE_L, seed + 1, 8, 1.2))
    c.paint(solid(right * 0.35, STONE_D * 0.5))
    add_moss(c, np.maximum(bm, sm), seed + 3, 0.4)
    add_lines(c, lambda d, s: d.line([((cx - 9) * s, (foot_y - 9) * s), ((cx + 9) * s, (foot_y - 9) * s)], fill=255, width=int(1.3 * s)), STONE_D * 0.5, 0.8)
    c.save(name)
    return (cx, foot_y)


def tomb_slab(name, seed, w=74, h=104):
    """Liegende Grabplatte mit kleinem Kopfstein (von schräg oben)."""
    c = Canvas(w, h)
    cx = w / 2
    foot_y = 40
    c.shadow(cx + 5, h / 2 + 18, 34, 36, 0.45, 4)

    def slab(d, s):
        d.rounded_rectangle([(cx - 26) * s, (foot_y - 4) * s, (cx + 26) * s, (h - 10) * s], radius=4 * s, fill=255)

    def edge(d, s):
        d.rounded_rectangle([(cx - 26) * s, (h - 14) * s, (cx + 26) * s, (h - 6) * s], radius=3 * s, fill=255)

    c.paint(material(c.mask(edge), STONE_D * 0.6, STONE_D, STONE_M * 0.8, seed + 2, 6, 1.0))
    sm = c.mask(slab)
    c.paint(material(sm, STONE_D, STONE_M * 0.92, STONE_L * 0.9, seed, 9, 1.6))
    add_moss(c, sm, seed + 3, 0.35)
    add_lines(c, lambda d, s: d.rounded_rectangle([(cx - 20) * s, (foot_y + 4) * s, (cx + 20) * s, (h - 18) * s], radius=3 * s, outline=255, width=int(1.3 * s)), STONE_D * 0.5, 0.7)
    add_lines(c, lambda d, s: (d.line([(cx * s, (foot_y + 12) * s), (cx * s, (foot_y + 40) * s)], fill=255, width=int(2 * s)), d.line([((cx - 9) * s, (foot_y + 20) * s), ((cx + 9) * s, (foot_y + 20) * s)], fill=255, width=int(2 * s))), STONE_D * 0.45, 0.85)

    def head(d, s):
        d.rounded_rectangle([(cx - 22) * s, 6 * s, (cx + 22) * s, (foot_y + 2) * s], radius=8 * s, fill=255)

    side = np.roll(c.mask(head), (int(-2 * SS), int(3 * SS)), axis=(0, 1))
    c.paint(material(side, STONE_D * 0.7, STONE_D, STONE_M * 0.8, seed + 5, 6, 1.5))
    hm = c.mask(head)
    c.paint(material(hm, STONE_D, STONE_M, STONE_L, seed + 6, 7, 2.0))
    add_moss(c, hm, seed + 7, 0.5)
    c.save(name)
    return (cx, foot_y + 2)


def barrel(name, seed, w=52, h=68):
    c = Canvas(w, h)
    cx = w / 2
    foot_y = h - 8
    top_y = 12
    rx = 19
    c.shadow(cx + 6, foot_y, 22, 6, 0.6, 3)

    def body(d, s):
        pts = []
        for k in range(21):
            t = k / 20
            y = top_y + (foot_y - top_y) * t
            bulge = rx + 3.2 * math.sin(math.pi * t)
            pts.append((cx + bulge, y))
        for k in range(20, -1, -1):
            t = k / 20
            y = top_y + (foot_y - top_y) * t
            bulge = rx + 3.2 * math.sin(math.pi * t)
            pts.append((cx - bulge, y))
        d.polygon([(x * s, y * s) for x, y in pts], fill=255)
        d.ellipse([(cx - rx) * s, (foot_y - 5) * s, (cx + rx) * s, (foot_y + 5) * s], fill=255)

    bm = c.mask(body)
    hh, ww = bm.shape
    xs = (np.arange(ww)[None, :] / SS - cx) / (rx + 3)
    cyl = np.clip(1.0 - xs * xs, 0.0, 1.0) ** 0.5
    light = np.broadcast_to(np.clip(0.25 + 0.75 * cyl - 0.25 * xs, 0.0, 1.2), bm.shape)
    wood_n = noise(hh, ww, 1.0 * SS, seed)
    streak = noise(hh, ww, 2.0 * SS, seed + 1)
    streak = np.repeat(streak[:1, :], hh, axis=0) * 0.6 + noise(hh, ww, 8 * SS, seed + 2) * 0.4
    t = np.clip(light * 0.75 + 0.15 * streak + 0.06 * wood_n, 0, 1)
    col = np.where(t[..., None] < 0.5, lerp(WOOD_D, WOOD_M, t * 2), lerp(WOOD_M, WOOD_L, t * 2 - 1))
    c.paint(np.concatenate([col, bm[..., None]], axis=-1))
    # Dauben-Fugen.
    for k in range(-3, 4):
        x = cx + k * 6.2
        add_lines(c, lambda d, s, x=x: d.line([(x * s, top_y * s), (x * s, foot_y * s)], fill=255, width=int(0.9 * s)), WOOD_D * 0.55, 0.75)
    c.rgba[..., 3] = np.minimum(c.rgba[..., 3], np.maximum(bm, 0))
    # Eisenreifen.
    for yy in (top_y + 8, top_y + 20, foot_y - 18, foot_y - 6):
        t = (yy - top_y) / (foot_y - top_y)
        bulge = rx + 3.2 * math.sin(math.pi * t)
        hoop = c.mask(lambda d, s, yy=yy, b=bulge: d.chord([(cx - b) * s, (yy - 5) * s, (cx + b) * s, (yy + 2.5) * s], 0, 180, fill=255))
        hoop2 = c.mask(lambda d, s, yy=yy, b=bulge: d.chord([(cx - b) * s, (yy - 7.5) * s, (cx + b) * s, (yy) * s], 0, 180, fill=255))
        ring = np.clip(hoop - hoop2, 0, 1) * bm
        c.paint(np.concatenate([lerp(IRON_D, IRON_L, np.clip(light * 0.8, 0, 1)), ring[..., None]], axis=-1))
    # Deckel.
    lid = c.mask(lambda d, s: d.ellipse([(cx - rx) * s, (top_y - 6) * s, (cx + rx) * s, (top_y + 6) * s], fill=255))
    c.paint(material(lid, WOOD_D, WOOD_M * 1.05, WOOD_L, seed + 4, 3, 1.2, 0.2))
    rim = c.mask(lambda d, s: d.ellipse([(cx - rx) * s, (top_y - 6) * s, (cx + rx) * s, (top_y + 6) * s], outline=255, width=int(2 * s)))
    c.paint(solid(rim * 0.9, IRON_M))
    for k in (-1, 0, 1):
        add_lines(c, lambda d, s, k=k: d.line([((cx - rx + 3) * s, (top_y + k * 3.2) * s), ((cx + rx - 3) * s, (top_y + k * 3.2) * s)], fill=255, width=int(0.8 * s)), WOOD_D * 0.6, 0.7 * lid.max())
    c.save(name)
    return (cx, foot_y)


def barrel_lying(name, seed, w=78, h=52):
    c = Canvas(w, h)
    foot_y = h - 8
    cy = foot_y - 17
    left, right = 12, w - 20
    c.shadow(w / 2 + 4, foot_y, 33, 6, 0.6, 3)

    def body(d, s):
        pts = []
        for k in range(21):
            t = k / 20
            x = left + (right - left) * t
            bulge = 15 + 3 * math.sin(math.pi * t)
            pts.append((x, cy - bulge))
        for k in range(20, -1, -1):
            t = k / 20
            x = left + (right - left) * t
            bulge = 15 + 3 * math.sin(math.pi * t)
            pts.append((x, cy + bulge))
        d.polygon([(x * s, y * s) for x, y in pts], fill=255)

    bm = c.mask(body)
    hh, ww = bm.shape
    ys = (np.arange(hh)[:, None] / SS - cy) / 18
    cyl = np.clip(1.0 - ys * ys, 0.0, 1.0) ** 0.5
    light = np.broadcast_to(np.clip(0.2 + 0.8 * cyl - 0.3 * ys, 0, 1.2), bm.shape)
    streak = noise(hh, ww, 2 * SS, seed)
    streak = np.repeat(streak[:, :1], ww, axis=1) * 0.6 + noise(hh, ww, 8 * SS, seed + 2) * 0.4
    t = np.clip(light * 0.75 + 0.15 * streak, 0, 1)
    col = np.where(t[..., None] < 0.5, lerp(WOOD_D, WOOD_M, t * 2), lerp(WOOD_M, WOOD_L, t * 2 - 1))
    c.paint(np.concatenate([col, bm[..., None]], axis=-1))
    for k in range(-2, 3):
        y = cy + k * 6.5
        add_lines(c, lambda d, s, y=y: d.line([(left * s, y * s), (right * s, y * s)], fill=255, width=int(0.9 * s)), WOOD_D * 0.55, 0.7)
    for xx in (left + 7, left + 19, right - 19, right - 7):
        hoop = c.mask(lambda d, s, xx=xx: d.rectangle([(xx - 1.8) * s, 0, (xx + 1.8) * s, h * s], fill=255)) * bm
        c.paint(np.concatenate([lerp(IRON_D, IRON_L, np.clip(light * 0.8, 0, 1)), hoop[..., None]], axis=-1))
    # Stirnseite rechts.
    end = c.mask(lambda d, s: d.ellipse([(right - 6) * s, (cy - 15) * s, (right + 7) * s, (cy + 15) * s], fill=255))
    c.paint(material(end, WOOD_D, WOOD_M, WOOD_L * 0.95, seed + 5, 2.5, 1.2, 0.25))
    rim = c.mask(lambda d, s: d.ellipse([(right - 6) * s, (cy - 15) * s, (right + 7) * s, (cy + 15) * s], outline=255, width=int(2 * s)))
    c.paint(solid(rim, IRON_M))
    c.save(name)
    return (w / 2, foot_y)


def crate(name, seed, w=56, h=62):
    c = Canvas(w, h)
    cx = w / 2
    foot_y = h - 6
    c.shadow(cx + 7, foot_y - 2, 24, 7, 0.6, 3)
    front = c.mask(lambda d, s: d.rectangle([(cx - 20) * s, (foot_y - 34) * s, (cx + 14) * s, foot_y * s], fill=255))
    side = c.mask(lambda d, s: d.polygon([((cx + 14) * s, (foot_y - 34) * s), ((cx + 22) * s, (foot_y - 40) * s), ((cx + 22) * s, (foot_y - 6) * s), ((cx + 14) * s, foot_y * s)], fill=255))
    top = c.mask(lambda d, s: d.polygon([((cx - 20) * s, (foot_y - 34) * s), ((cx - 12) * s, (foot_y - 40) * s), ((cx + 22) * s, (foot_y - 40) * s), ((cx + 14) * s, (foot_y - 34) * s)], fill=255))
    c.paint(material(front, WOOD_D, WOOD_M, WOOD_L, seed, 3, 0.8, 0.2))
    c.paint(material(side, WOOD_D * 0.7, WOOD_D, WOOD_M * 0.85, seed + 1, 3, 0.8, 0.2))
    c.paint(material(top, WOOD_M * 0.9, WOOD_L, WOOD_L * 1.15, seed + 2, 3, 0.8, 0.2))
    for k in range(1, 4):
        y = foot_y - 34 + k * 8.5
        add_lines(c, lambda d, s, y=y: d.line([((cx - 20) * s, y * s), ((cx + 14) * s, y * s)], fill=255, width=int(0.9 * s)), WOOD_D * 0.5, 0.8)
    add_lines(c, lambda d, s: (d.line([((cx - 18) * s, (foot_y - 32) * s), ((cx + 12) * s, (foot_y - 2) * s)], fill=255, width=int(3 * s)), d.line([((cx - 18) * s, (foot_y - 2) * s), ((cx + 12) * s, (foot_y - 32) * s)], fill=255, width=int(3 * s))), WOOD_M * 1.1, 0.95)
    add_lines(c, lambda d, s: d.rectangle([(cx - 20) * s, (foot_y - 34) * s, (cx + 14) * s, foot_y * s], outline=255, width=int(2.4 * s)), WOOD_D * 0.9, 0.9)
    c.save(name)
    return (cx, foot_y)


def dead_tree(name, seed, w=190, h=250):
    c = Canvas(w, h)
    rng = np.random.default_rng(seed)
    foot_y = h - 16
    cx = w / 2
    c.shadow(cx + 18, foot_y, 46, 12, 0.55, 6)
    segments = []

    def grow(x, y, angle, length, width, depth):
        if depth == 0 or width < 0.7:
            return
        nx = x + math.cos(angle) * length
        ny = y + math.sin(angle) * length
        mx = (x + nx) / 2 + rng.normal(0, length * 0.12)
        my = (y + ny) / 2 + rng.normal(0, length * 0.08)
        segments.append(((x, y), (mx, my), (nx, ny), width))
        n_children = 2 if depth > 1 else rng.integers(1, 3)
        for k in range(n_children):
            spread = rng.uniform(0.35, 0.75) * (1 if k == 0 else -1)
            grow(nx, ny, angle + spread + rng.normal(0, 0.15), length * rng.uniform(0.62, 0.8), width * 0.62, depth - 1)
        if depth > 2 and rng.random() < 0.6:
            grow(nx, ny, angle + rng.normal(0, 0.2), length * 0.6, width * 0.55, depth - 2)

    # Stamm mit Wurzelansatz.
    grow(cx, foot_y - 2, -math.pi / 2 + 0.08, 70, 15, 6)

    def tree(d, s):
        for (ax, ay), (mx, my), (bx, by), wdt in segments:
            pts = [(ax, ay), (mx, my), (bx, by)]
            d.line([(px * s, py * s) for px, py in pts], fill=255, width=max(1, int(wdt * s)), joint="curve")
            d.ellipse([(bx - wdt / 2) * s, (by - wdt / 2) * s, (bx + wdt / 2) * s, (by + wdt / 2) * s], fill=255)
        for k in (-1, 1):
            d.polygon([((cx - 7) * s, (foot_y - 22) * s), ((cx + k * 24) * s, (foot_y + 1) * s), ((cx + k * 12) * s, (foot_y + 2) * s), ((cx + 7) * s, (foot_y - 22) * s)], fill=255)
        d.ellipse([(cx - 11) * s, (foot_y - 5) * s, (cx + 11) * s, (foot_y + 3) * s], fill=255)

    m = c.mask(tree)
    hh, ww = m.shape
    bark = noise(hh, ww, 1.1 * SS, seed + 2)
    bark_long = noise(hh, ww, 3 * SS, seed + 3)
    lit = bevel(m, 2.5 * SS)
    t = np.clip(0.42 + 0.5 * lit + 0.15 * bark + 0.12 * bark_long, 0, 1)
    dark, mid, light = hx("1c1712"), hx("3b3127"), hx("6a5a48")
    col = np.where(t[..., None] < 0.5, lerp(dark, mid, t * 2), lerp(mid, light, t * 2 - 1))
    c.paint(np.concatenate([col, m[..., None]], axis=-1))
    add_moss(c, m, seed + 9, 0.35)
    c.save(name)
    return (cx, foot_y)


def candles(name, seed, w=60, h=62):
    c = Canvas(w, h)
    foot_y = h - 14
    cx = w / 2
    # Warmer Lichtschein auf dem Boden.
    glow = c.mask(lambda d, s: d.ellipse([(cx - 26) * s, (foot_y - 14) * s, (cx + 26) * s, (foot_y + 12) * s], fill=255))
    c.paint(solid(blur(glow, 6 * SS) * 0.35, hx("ffb455")))
    c.shadow(cx + 3, foot_y + 1, 15, 4, 0.5, 2)
    for k, (ox, height, rad) in enumerate(((-9, 22, 4.2), (2, 31, 4.8), (11, 17, 3.8))):
        x = cx + ox
        body = c.mask(lambda d, s, x=x, height=height, rad=rad: (d.rectangle([(x - rad) * s, (foot_y - height) * s, (x + rad) * s, (foot_y + 1) * s], fill=255), d.ellipse([(x - rad) * s, (foot_y - 1.5) * s, (x + rad) * s, (foot_y + 2.5) * s], fill=255)))
        c.paint(material(body, hx("8e8470"), hx("d4cbb3"), hx("f4eedc"), seed + k, 2, 1.0, 0.08))
        drip = c.mask(lambda d, s, x=x, height=height, rad=rad: d.ellipse([(x - rad) * s, (foot_y - height - 1.6) * s, (x + rad) * s, (foot_y - height + 1.6) * s], fill=255))
        c.paint(solid(drip, hx("efe7d3")))
        flame_glow = c.mask(lambda d, s, x=x, height=height: d.ellipse([(x - 7) * s, (foot_y - height - 15) * s, (x + 7) * s, (foot_y - height + 1) * s], fill=255))
        c.paint(solid(blur(flame_glow, 3 * SS) * 0.6, hx("ffb04a")))
        flame = c.mask(lambda d, s, x=x, height=height: d.polygon([(x * s, (foot_y - height - 11) * s), ((x + 2.6) * s, (foot_y - height - 3) * s), (x * s, (foot_y - height - 0.5) * s), ((x - 2.6) * s, (foot_y - height - 3) * s)], fill=255))
        c.paint(solid(flame, hx("ffd27a")))
        core = c.mask(lambda d, s, x=x, height=height: d.ellipse([(x - 1.1) * s, (foot_y - height - 5) * s, (x + 1.1) * s, (foot_y - height - 1) * s], fill=255))
        c.paint(solid(core, hx("fff6d6")))
    c.save(name, outline=False)
    return (cx, foot_y)


def grass_tuft(name, seed, w=44, h=34):
    c = Canvas(w, h)
    rng = np.random.default_rng(seed)
    foot_y = h - 6
    cx = w / 2
    c.shadow(cx + 2, foot_y, 14, 3.5, 0.45, 2)
    layer = Image.new("RGBA", (w * SS, h * SS), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    for _ in range(46):
        x = cx + rng.normal(0, 5.5)
        tilt = rng.normal(0, 0.42) + (x - cx) * 0.03
        length = rng.uniform(12, 24)
        tx, ty = x + math.sin(tilt) * length, foot_y - math.cos(tilt) * length
        tcol = GRASS_M + (GRASS_T - GRASS_M) * rng.random()
        d.polygon([((x - 1.3) * SS, foot_y * SS), ((x + 1.3) * SS, foot_y * SS), (tx * SS, ty * SS)], fill=tuple(int(min(1, v) * 255) for v in tcol) + (255,))
        d.line([(x * SS, foot_y * SS), (((x + tx) / 2) * SS, ((foot_y + ty) / 2) * SS)], fill=tuple(int(v * 255) for v in GRASS_D) + (200,), width=SS)
    c.paint(np.asarray(layer, np.float32) / 255.0)
    c.save(name, outline=False)
    return (cx, foot_y)


def leaf_pile(name, seed, w=70, h=44):
    c = Canvas(w, h)
    rng = np.random.default_rng(seed)
    layer = Image.new("RGBA", (w * SS, h * SS), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    for _ in range(38):
        x, y = rng.normal(w / 2, w * 0.17), rng.normal(h / 2, h * 0.16)
        r = rng.uniform(3.0, 5.5)
        a = rng.uniform(0, math.tau)
        col = LEAF[rng.integers(len(LEAF))] * rng.uniform(0.8, 1.2)
        pts = []
        for k in range(10):
            t = k / 10 * math.tau
            rr = r * (0.55 + 0.45 * abs(math.cos(t)))
            px, py = math.cos(t) * rr, math.sin(t) * rr * 0.45
            pts.append(((x + px * math.cos(a) - py * math.sin(a)) * SS, (y + px * math.sin(a) + py * math.cos(a)) * SS))
        d.polygon([(px + 1.5 * SS, py + 1.5 * SS) for px, py in pts], fill=(10, 10, 8, 90))
        d.polygon(pts, fill=tuple(int(min(1, v) * 255) for v in col) + (255,))
        d.line([pts[0], pts[5]], fill=tuple(int(v * 180) for v in col) + (220,), width=SS)
    c.paint(np.asarray(layer, np.float32) / 255.0)
    c.save(name, outline=False)
    return (w / 2, h / 2)


def skull_bones(name, seed, w=54, h=38):
    c = Canvas(w, h)
    cx, cy = w / 2 - 6, h / 2 - 2
    c.shadow(cx + 3, cy + 7, 12, 4, 0.5, 2)
    c.shadow(cx + 18, cy + 9, 13, 3, 0.4, 2)

    def bone(d, s):
        d.line([((cx + 6) * s, (cy + 10) * s), ((cx + 28) * s, (cy + 5) * s)], fill=255, width=int(3.2 * s))
        for ex, ey in ((cx + 6, cy + 10), (cx + 28, cy + 5)):
            for o in (-1.6, 1.6):
                d.ellipse([(ex - 2.4) * s, (ey + o - 2.4) * s, (ex + 2.4) * s, (ey + o + 2.4) * s], fill=255)

    bm = c.mask(bone)
    c.paint(material(bm, BONE_D, BONE_M, BONE_L, seed, 2, 1.0, 0.06))

    def skull(d, s):
        d.ellipse([(cx - 9) * s, (cy - 10) * s, (cx + 9) * s, (cy + 6) * s], fill=255)
        d.rounded_rectangle([(cx - 6) * s, (cy + 2) * s, (cx + 6) * s, (cy + 10) * s], radius=2 * s, fill=255)

    sm = c.mask(skull)
    c.paint(material(sm, BONE_D, BONE_M, BONE_L, seed + 1, 2, 1.6, 0.06))
    holes = c.mask(lambda d, s: (d.ellipse([(cx - 6.5) * s, (cy - 3) * s, (cx - 1.5) * s, (cy + 2) * s], fill=255), d.ellipse([(cx + 1.5) * s, (cy - 3) * s, (cx + 6.5) * s, (cy + 2) * s], fill=255), d.polygon([(cx * s, (cy + 3) * s), ((cx - 1.4) * s, (cy + 6) * s), ((cx + 1.4) * s, (cy + 6) * s)], fill=255)))
    c.paint(solid(holes, hx("231e18")))
    teeth = c.mask(lambda d, s: [d.line([((cx - 4 + k * 2) * s, (cy + 7) * s), ((cx - 4 + k * 2) * s, (cy + 10) * s)], fill=255, width=int(0.6 * s)) for k in range(5)])
    c.paint(solid(teeth * 0.7, BONE_D * 0.6))
    c.save(name)
    return (w / 2, h / 2)


def mushrooms(name, seed, w=40, h=34):
    c = Canvas(w, h)
    rng = np.random.default_rng(seed)
    foot_y = h - 7
    c.shadow(w / 2 + 2, foot_y + 1, 13, 3.5, 0.45, 2)
    for k, (ox, height, rad) in enumerate(sorted(((-8, 9, 5), (2, 14, 7), (10, 7, 4.2)), key=lambda e: e[1])):
        x = w / 2 + ox + rng.normal(0, 0.5)
        stem = c.mask(lambda d, s, x=x, height=height: d.rounded_rectangle([(x - 1.8) * s, (foot_y - height) * s, (x + 1.8) * s, foot_y * s], radius=1.5 * s, fill=255))
        c.paint(material(stem, hx("9c927a"), hx("d8cfb4"), hx("f1ead6"), seed + k, 2, 0.8, 0.05))
        cap = c.mask(lambda d, s, x=x, height=height, rad=rad: d.pieslice([(x - rad) * s, (foot_y - height - rad * 0.8) * s, (x + rad) * s, (foot_y - height + rad * 0.8) * s], 180, 360, fill=255))
        c.paint(material(cap, hx("4f2a1d"), hx("8a4a2e"), hx("c07a4c"), seed + 10 + k, 2, 1.0, 0.08))
        dots = c.mask(lambda d, s, x=x, height=height, rad=rad: [d.ellipse([(x + dx * rad - 0.8) * s, (foot_y - height - rad * 0.45 + dy - 0.7) * s, (x + dx * rad + 0.8) * s, (foot_y - height - rad * 0.45 + dy + 0.7) * s], fill=255) for dx, dy in ((-0.45, 0.6), (0.1, -0.1), (0.5, 0.8))])
        c.paint(solid(dots * cap, hx("efe3c8")))
    c.save(name)
    return (w / 2, foot_y)


def ground_patch(name, seed, w, h, kind):
    """Große flache Flecken (Erde, Moos, Pfütze), weich auslaufend: brechen die Wiederholung."""
    c = Canvas(w, h)
    hh, ww = h * SS, w * SS
    ys, xs = np.mgrid[0:hh, 0:ww].astype(np.float32)
    nx = (xs / ww - 0.5) * 2
    ny = (ys / hh - 0.5) * 2
    radial = 1.0 - np.sqrt(nx * nx + ny * ny)
    wobble = noise(hh, ww, 14 * SS, seed) * 0.45 + noise(hh, ww, 4 * SS, seed + 1) * 0.15
    fine = noise(hh, ww, 1.2 * SS, seed + 2)
    if kind == "dirt":
        m = smoothstep(0.0, 0.35, radial + wobble)
        col = lerp(DIRT_D, DIRT_M, smoothstep(-0.6, 0.8, fine + wobble))
        col = lerp(col, DIRT_L, smoothstep(0.55, 1.0, fine) * 0.5)
        c.paint(np.concatenate([col, (m * 0.95)[..., None]], axis=-1))
        rng = np.random.default_rng(seed + 3)
        layer = Image.new("RGBA", (ww, hh), (0, 0, 0, 0))
        d = ImageDraw.Draw(layer)
        for _ in range(int(w * h / 260)):
            x, y = rng.uniform(0, w), rng.uniform(0, h)
            if m[int(y * SS), int(x * SS)] < 0.8:
                continue
            r = rng.uniform(1.2, 3.2)
            sc = rng.uniform(0.75, 1.05)
            d.ellipse([(x - r) * SS, (y - r * 0.6 + r * 0.3) * SS, (x + r) * SS, (y + r * 0.6 + r * 0.3) * SS], fill=(18, 16, 12, 130))
            d.ellipse([(x - r) * SS, (y - r * 0.6) * SS, (x + r) * SS, (y + r * 0.6) * SS], fill=tuple(int(v * 255 * sc) for v in STONE_M) + (255,))
        c.paint(np.asarray(layer, np.float32) / 255.0)
    elif kind == "moss":
        m = smoothstep(0.0, 0.4, radial + wobble)
        col = lerp(MOSS_D * 0.85, MOSS_M * 0.85, smoothstep(-0.6, 0.6, fine + wobble))
        col = lerp(col, MOSS_M, smoothstep(0.6, 1.0, fine) * 0.5)
        c.paint(np.concatenate([col, (m * 0.6)[..., None]], axis=-1))
    else:  # Pfütze
        m = smoothstep(0.05, 0.25, radial + wobble * 0.6)
        rim = smoothstep(-0.1, 0.2, radial + wobble * 0.6) - m
        c.paint(np.concatenate([np.broadcast_to(DIRT_D * 0.8, (hh, ww, 3)), (np.clip(rim, 0, 1) * 0.9)[..., None]], axis=-1))
        sky = lerp(hx("10161c"), hx("2b3a48"), smoothstep(-0.5, 0.9, ny * -0.6 + fine * 0.2))
        c.paint(np.concatenate([sky, (m * 0.95)[..., None]], axis=-1))
        glint = smoothstep(0.75, 0.95, noise(hh, ww, 3 * SS, seed + 5)) * m
        c.paint(solid(glint * 0.5, hx("8fa6b8")))
    c.save(name, outline=False)
    return (w / 2, h / 2)


def main():
    build_ground()
    anchors = {}
    anchors["grave_round"] = headstone_round("grave_round", 11)
    anchors["grave_round_mossy"] = headstone_round("grave_round_mossy", 23)
    anchors["grave_leaning"] = headstone_round("grave_leaning", 31, w=70, tilt=0.2)
    anchors["grave_broken"] = headstone_round("grave_broken", 41, broken=True)
    anchors["grave_cross"] = headstone_cross("grave_cross", 51)
    anchors["grave_obelisk"] = obelisk("grave_obelisk", 61)
    anchors["grave_slab"] = tomb_slab("grave_slab", 71)
    anchors["barrel"] = barrel("barrel", 81)
    anchors["barrel_lying"] = barrel_lying("barrel_lying", 91)
    anchors["crate"] = crate("crate", 95)
    anchors["dead_tree"] = dead_tree("dead_tree", 101)
    anchors["dead_tree_small"] = dead_tree("dead_tree_small", 107, w=150, h=200)
    anchors["candles"] = candles("candles", 111)
    anchors["grass_tuft"] = grass_tuft("grass_tuft", 121)
    anchors["grass_tuft_b"] = grass_tuft("grass_tuft_b", 127)
    anchors["leaf_pile"] = leaf_pile("leaf_pile", 131)
    anchors["skull_bones"] = skull_bones("skull_bones", 141)
    anchors["mushrooms"] = mushrooms("mushrooms", 151)
    anchors["patch_dirt"] = ground_patch("patch_dirt", 161, 300, 200, "dirt")
    anchors["patch_moss"] = ground_patch("patch_moss", 171, 260, 180, "moss")
    anchors["puddle"] = ground_patch("puddle", 181, 120, 64, "puddle")
    for key, (ax, ay) in anchors.items():
        print("%s anchor_px = Vector2(%g, %g)" % (key, round(ax, 1), round(ay, 1)))


if __name__ == "__main__":
    main()
