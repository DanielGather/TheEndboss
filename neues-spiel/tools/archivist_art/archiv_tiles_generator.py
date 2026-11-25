"""Arena-Tileset für den Archivar. Kacheln 16x16 px, Farben aus dem Tiny-RPG-Pack.
Erzeugt: archiv_tileset.png (Atlas), Einzel-Sheets für Objekte, Belegungsplan."""
import math, os, sys, json
import numpy as np
from PIL import Image, ImageDraw

OUT = sys.argv[1] if len(sys.argv) > 1 else 'tiles_out'
os.makedirs(OUT, exist_ok=True)
T = 16
COLS = 16

def hx(s, a=255):
    s = s.lstrip('#'); return (int(s[0:2], 16), int(s[2:4], 16), int(s[4:6], 16), a)

BLACK = hx('000000')
D0, D1, D2, D3, D4, D5 = (hx(c) for c in ('1f1a1a', '241c21', '32272e', '44373d', '5b4b53', '75716e'))
SPK1, SPK2 = hx('3d3137'), hx('4f4148')
G1, G2, G3, GW = (hx(c) for c in ('c97d3f', 'e8b04a', 'f6e08a', 'fff6c8'))
P1, P2, P3 = (hx(c) for c in ('b1a9a6', 'd8cfc0', 'f2ead8'))
C1, C2 = hx('6f1a29'), hx('972f34')
M1, M2, M3 = hx('e6eef5'), hx('a9bfd0'), hx('6d8aa3')
V0, V1, V2 = hx('0b0910'), hx('15101c'), hx('2a1f35')
WOOD1, WOOD2, WOOD3 = hx('3a2c2a'), hx('5d4a48'), hx('7e6160')
BOOKS = [C1, C2, hx('4d122f'), hx('273f9c'), hx('3567a8'), D4, hx('645852'), G1, hx('583f4c'), hx('781523')]

def img(w=T, h=T):
    return Image.new('RGBA', (w, h), (0, 0, 0, 0))

def put(a, x, y, c):
    if 0 <= x < a.shape[1] and 0 <= y < a.shape[0]:
        a[y, x] = c

def outline(im):
    a = np.array(im); op = a[:, :, 3] > 0
    n = np.zeros_like(op)
    n[1:, :] |= op[:-1, :]; n[:-1, :] |= op[1:, :]; n[:, 1:] |= op[:, :-1]; n[:, :-1] |= op[:, 1:]
    a[n & ~op] = BLACK
    return Image.fromarray(a)

# ------------------------------------------------------------------ Boden

def floor_tile(seed, crack=0, inlay=False):
    rng = np.random.default_rng(seed)
    a = np.zeros((T, T, 4), np.uint8); a[:, :] = D3
    # Fugen: rechts + unten dunkel, links + oben hell -> Plattenraster
    a[:, T - 1] = D1; a[T - 1, :] = D1
    a[0, :T - 1] = D4; a[:T - 1, 0] = D4
    a[T - 2, 1:T - 1] = D2; a[1:T - 1, T - 2] = D2
    # Körnung
    for _ in range(14):
        x, y = rng.integers(2, T - 2, 2)
        a[y, x] = SPK1 if rng.random() < 0.6 else SPK2
    # Abnutzung: kleine helle Stellen
    for _ in range(2):
        x, y = rng.integers(2, T - 3, 2)
        a[y, x] = D4
    if crack:
        x, y = int(rng.integers(3, 7)), int(rng.integers(2, 5))
        steps = 7 if crack == 1 else 11
        for i in range(steps):
            a[y, x] = D1
            if crack == 2 and i % 3 == 1:
                put(a, x + 1, y, D2)
            x += int(rng.choice([0, 1, 1])); y += 1
            if x >= T - 2 or y >= T - 2:
                break
    if inlay:
        # kleine goldene Rune im Stein
        cx, cy = 7, 7
        for p in [(cx, cy - 2), (cx, cy - 1), (cx, cy), (cx, cy + 1), (cx, cy + 2), (cx - 2, cy), (cx - 1, cy), (cx + 1, cy), (cx + 2, cy), (cx - 1, cy - 1), (cx + 1, cy + 1)]:
            a[p[1], p[0]] = hx('6b4630')
        a[cy, cx] = G1
    return Image.fromarray(a)

def void_tile(seed):
    rng = np.random.default_rng(seed + 500)
    a = np.zeros((T, T, 4), np.uint8); a[:, :] = V0
    for _ in range(10):
        x, y = rng.integers(0, T, 2); a[y, x] = V1
    for _ in range(2):
        x, y = rng.integers(0, T, 2); a[y, x] = V2
    if rng.random() < 0.35:
        x, y = rng.integers(1, T - 1, 2); a[y, x] = hx('5a3b2a')
    return Image.fromarray(a)

def cliff_tile(seed):
    """Abgrund-Kachel direkt unter einer Bodenkachel: zeigt die Steindicke."""
    rng = np.random.default_rng(seed + 900)
    im = void_tile(seed); a = np.array(im)
    face = [D2, D2, D1, D1, D0, D0]
    for y, c in enumerate(face):
        a[y, :] = c
    for x in range(0, T, 4):  # Steinschichten
        for y in range(1, 5):
            if rng.random() < 0.6:
                a[y, (x + int(rng.integers(0, 2))) % T] = D0 if y > 2 else D1
    # unregelmäßige Unterkante
    for x in range(T):
        d = int(rng.integers(0, 3))
        for y in range(6, 6 + d):
            a[y, x] = D0
    return Image.fromarray(a)

def rim_tile(mask, seed):
    """Bodenplatte mit ausgebrochenen Kanten. mask: 1=N,2=E,4=S,8=W grenzt an Abgrund."""
    rng = np.random.default_rng(seed * 31 + mask)
    a = np.array(floor_tile(seed))
    def side_cells(side):
        for i in range(T):
            if side == 'N': yield i, 0, (0, 1)
            if side == 'S': yield i, T - 1, (0, -1)
            if side == 'W': yield 0, i, (1, 0)
            if side == 'E': yield T - 1, i, (-1, 0)
    for bit, side in ((1, 'N'), (2, 'E'), (4, 'S'), (8, 'W')):
        if not mask & bit:
            continue
        depth = [int(rng.integers(1, 3)) for _ in range(T)]
        for k in range(1, T - 1):  # glätten
            depth[k] = max(1, round((depth[k - 1] + depth[k] + depth[k + 1]) / 3 + rng.random() * 0.6))
        for idx, (x, y, (dx, dy)) in enumerate(side_cells(side)):
            dpt = depth[idx]
            for s in range(dpt):  # weggebrochen -> Abgrund
                a[y + dy * s, x + dx * s] = V0
            # dunkle Bruchkante
            put(a, x + dx * dpt, y + dy * dpt, D1)
            if side in ('N', 'W'):
                put(a, x + dx * (dpt + 1), y + dy * (dpt + 1), D2)
    return Image.fromarray(a)

def break_frames(seed):
    """Bodenplatte bricht weg: 0 heil, 1-2 Risse, 3 Warnglühen, 4-5 Splitter, 6-7 Abgrund."""
    rng = np.random.default_rng(seed + 77)
    frames = []
    base = np.array(floor_tile(seed))
    voidp = np.array(void_tile(seed))
    cracks = [[(3, 2), (4, 3), (5, 4), (5, 5), (6, 6), (7, 7), (7, 8), (8, 9), (9, 10), (10, 11), (11, 12), (12, 13)],
              [(13, 3), (12, 4), (11, 5), (10, 6), (9, 7), (8, 8), (7, 9), (6, 10), (5, 11), (4, 12), (3, 13)],
              [(2, 8), (3, 8), (4, 8), (5, 8), (6, 7), (10, 8), (11, 8), (12, 7), (13, 7)]]
    frames.append(Image.fromarray(base.copy()))
    a = base.copy()
    for p in cracks[0][:7]: a[p[1], p[0]] = D1
    frames.append(Image.fromarray(a.copy()))
    for p in cracks[0] + cracks[1]: a[p[1], p[0]] = D1
    frames.append(Image.fromarray(a.copy()))
    w = a.copy()
    for c in cracks:
        for p in c: w[p[1], p[0]] = G2
    frames.append(Image.fromarray(w))
    # Splitter: Platte zerfällt in Stücke, die kleiner werden (fallen)
    for k, shrink in enumerate((1, 3)):
        f = voidp.copy()
        pieces = [(1, 1, 7, 7), (8, 1, 14, 6), (1, 8, 6, 14), (8, 8, 14, 14)]
        for (x0, y0, x1, y1) in pieces:
            cx, cy = (x0 + x1) // 2, (y0 + y1) // 2
            hw, hh = max(1, (x1 - x0) // 2 - shrink), max(1, (y1 - y0) // 2 - shrink)
            off = k + 1
            ox = off if cx > 7 else -off; oy = off if cy > 7 else -off
            for y in range(cy - hh, cy + hh + 1):
                for x in range(cx - hw, cx + hw + 1):
                    col = D3 if (x + y) % 5 else SPK1
                    if y == cy - hh: col = D4
                    if y == cy + hh or x == cx + hw: col = D1
                    put(f, x + ox // 2, y + oy // 2, col)
        frames.append(Image.fromarray(f))
    # letzte Krümel
    f = voidp.copy()
    for (x, y) in [(4, 5), (11, 4), (6, 11), (12, 12)]:
        put(f, x, y, D2); put(f, x + 1, y, D1)
    frames.append(Image.fromarray(f))
    frames.append(Image.fromarray(voidp))
    return frames

# ------------------------------------------------------------------ Energiewände (Labyrinth)

def wall_tile(mask, frame, blink=False):
    """mask: 1=N,2=E,4=S,8=W verbunden. frame 0..3 (Schimmern)."""
    im = img(); a = np.array(im)
    core, band, glow = (M1, M2, M3) if blink else (GW, G2, G1)
    glow_a = (glow[0], glow[1], glow[2], 110)
    c = 7  # Mitte (2 px breiter Kern: 7,8)
    segs = []
    if mask & 1: segs.append(('v', 0, c + 1))
    if mask & 4: segs.append(('v', c, T - 1))
    if mask & 8: segs.append(('h', 0, c + 1))
    if mask & 2: segs.append(('h', c, T - 1))
    if mask == 0: segs = []
    def stripe(kind, s, e):
        for t in range(s, e + 1):
            gap = blink and ((t + frame * 2) % 5 == 0)
            for off, col in ((-2, glow_a), (-1, band), (0, core), (1, core), (2, band), (3, glow_a)):
                cc = col
                if gap and off in (0, 1): cc = band
                if gap and off in (-1, 2): cc = glow_a
                x, y = (c + off, t) if kind == 'v' else (t, c + off)
                if a[y, x][3] == 0 or cc[3] == 255:
                    a[y, x] = cc
            # Schimmer: wandernder heller Punkt
            if not blink and (t + frame * 4) % 16 == 0:
                x, y = (c, t) if kind == 'v' else (t, c)
                a[y, x] = (255, 255, 255, 255)
    for kind, s, e in segs:
        stripe(kind, s, e)
    straight = mask in (5, 10)
    if not straight:
        # Emitter-Stein in der Mitte
        for y in range(c - 3, c + 5):
            for x in range(c - 3, c + 5):
                a[y, x] = D3
        for x in range(c - 3, c + 5):
            a[c - 3, x] = D4; a[c + 4, x] = D1
        for y in range(c - 3, c + 5):
            a[y, c - 3] = D4 if y < c + 4 else D1; a[y, c + 4] = D1
        gem = [core, band, core, band][frame] if not blink else [M1, M2, M1, M2][frame]
        for y in range(c - 1, c + 3):
            for x in range(c - 1, c + 3):
                a[y, x] = band
        a[c, c] = gem; a[c + 1, c + 1] = gem; a[c, c + 1] = core
        # schwarzer Umriss um den Stein
        for y in range(c - 4, c + 6):
            for x in range(c - 4, c + 6):
                if (y in (c - 4, c + 5) or x in (c - 4, c + 5)) and a[y, x][3] < 255:
                    a[y, x] = BLACK
    return Image.fromarray(a)

# ------------------------------------------------------------------ Regalwand (Flucht-Korridor)

def shelf_tiles(seed):
    """Regal von vorn, 16 breit x 32 hoch -> obere und untere Kachel."""
    rng = np.random.default_rng(seed + 300)
    a = np.zeros((32, T, 4), np.uint8); a[:, :] = WOOD1
    a[0:3, :] = WOOD2; a[0, :] = WOOD3; a[2, :] = WOOD1
    a[15:17, :] = WOOD2; a[15, :] = WOOD3
    a[29:32, :] = WOOD2; a[29, :] = WOOD3; a[31, :] = D0
    for (top, bot) in ((3, 14), (17, 28)):
        x = 0
        while x < T:
            w = int(rng.integers(1, 4))
            h = int(rng.integers(7, bot - top + 1))
            col = BOOKS[int(rng.integers(0, len(BOOKS)))]
            for xx in range(x, min(T, x + w)):
                for y in range(bot - h + 1, bot + 1):
                    a[y, xx] = col
                a[bot - h + 1, xx] = tuple(min(255, v + 30) for v in col[:3]) + (255,)
            if w >= 2 and rng.random() < 0.5:  # Goldprägung
                a[bot - h // 2, x] = G1
            # dunkle Trennfuge zwischen Büchern
            if x + w < T:
                for y in range(bot - h + 1, bot + 1):
                    if rng.random() < 0.5:
                        a[y, min(T - 1, x + w)] = D0
            x += w + (1 if rng.random() < 0.25 else 0)
    im = Image.fromarray(a)
    return im.crop((0, 0, T, T)), im.crop((0, T, T, 2 * T))

def shelf_top_tile(seed):
    rng = np.random.default_rng(seed + 400)
    a = np.zeros((T, T, 4), np.uint8); a[:, :] = WOOD2
    a[0, :] = WOOD3; a[T - 1, :] = WOOD1
    for x in range(1, T - 1, 2):
        col = BOOKS[int(rng.integers(0, len(BOOKS)))]
        for y in range(4, 12):
            a[y, x] = col
    a[3, 1:T - 1] = WOOD1; a[12, 1:T - 1] = WOOD1
    return Image.fromarray(a)

# ------------------------------------------------------------------ Atlas bauen

def build_atlas():
    rows = []
    plan = {}
    def add(name, tile_img):
        idx = len(rows)
        rows.append(tile_img)
        plan.setdefault(name, []).append([idx % COLS, idx // COLS])
    def pad_row():
        while len(rows) % COLS:
            rows.append(img())
    # Zeile 0: Boden
    for s in range(4): add('boden', floor_tile(s))
    for s in range(2): add('boden_riss', floor_tile(10 + s, crack=1 + s))
    for s in range(2): add('boden_rune', floor_tile(20 + s, inlay=True))
    for s in range(4): add('abgrund', void_tile(s))
    for s in range(4): add('abgrund_kante', cliff_tile(s))
    pad_row()
    # Zeile 1: Bodenrand nach Maske 0..15
    for m in range(16): add(f'rand_{m}', rim_tile(m, 3))
    pad_row()
    # Zeile 2: Bruch-Animation (8 Bilder) + Regal
    for f in break_frames(1): add('bruch', f)
    up, lo = shelf_tiles(0); add('regal_oben', up); add('regal_unten', lo)
    up, lo = shelf_tiles(1); add('regal_oben', up); add('regal_unten', lo)
    up, lo = shelf_tiles(2); add('regal_oben', up); add('regal_unten', lo)
    add('regal_draufsicht', shelf_top_tile(0)); add('regal_draufsicht', shelf_top_tile(1))
    pad_row()
    # Zeilen 3-6: Energiewand, je Maske 4 Bilder nebeneinander (Godot-Tile-Animation)
    for m in range(16):
        for f in range(4): add(f'wand_{m}', wall_tile(m, f))
    pad_row()
    # Zeilen 7-10: blinkbare Wand
    for m in range(16):
        for f in range(4): add(f'wand_blink_{m}', wall_tile(m, f, blink=True))
    pad_row()
    nrows = len(rows) // COLS
    atlas = img(COLS * T, nrows * T)
    for i, t in enumerate(rows):
        atlas.paste(t, ((i % COLS) * T, (i // COLS) * T))
    return atlas, plan

# ------------------------------------------------------------------ Objekte (einzeilige Sheets)

def sheet(frames):
    w, h = frames[0].size
    s = img(w * len(frames), h)
    for i, f in enumerate(frames): s.paste(f, (i * w, 0))
    return s

def rune_plate(state, k=0):
    """48x48 Runenfeld. state: idle | lit (k 0..3) | boom (k 0..5) | burnt"""
    S = 48; im = img(S, S); d = ImageDraw.Draw(im)
    c = S // 2
    # Steinscheibe
    d.ellipse((3, 3, S - 4, S - 4), fill=D2)
    d.ellipse((4, 4, S - 5, S - 5), fill=D3)
    d.arc((4, 4, S - 5, S - 5), 200, 340, fill=D4)
    d.arc((4, 4, S - 5, S - 5), 20, 160, fill=D1)
    ring = {'idle': hx('6b4630'), 'lit': [G1, G2, G3, G2][k % 4], 'boom': [GW, GW, GW, G3, G2, G1][k % 6], 'burnt': D1}[state]
    if state == 'burnt':
        d.ellipse((6, 6, S - 7, S - 7), fill=D1)
        d.ellipse((14, 14, S - 15, S - 15), fill=D0)
    d.ellipse((9, 9, S - 10, S - 10), outline=ring)
    d.ellipse((15, 15, S - 16, S - 16), outline=ring if state != 'idle' else D1)
    # Runenzeichen auf dem Ring
    for i in range(8):
        ang = math.radians(i * 45 + 22)
        x, y = c + round(math.cos(ang) * 12) - 1, c + round(math.sin(ang) * 12) - 1
        col = ring if state != 'idle' else (G1 if i % 2 else D1)
        d.point((x, y), fill=col); d.point((x + 1, y + 1), fill=col)
    # Mitte
    glyph = [(0, -4), (0, -3), (0, -2), (0, -1), (0, 0), (0, 1), (0, 2), (0, 3), (-3, 0), (-2, 0), (2, 0), (3, 0), (-2, -2), (2, 2), (-2, 2), (2, -2)]
    gcol = {'idle': D1, 'lit': [G1, G2, G3, GW][k % 4], 'boom': GW, 'burnt': D0}[state]
    for (x, y) in glyph:
        d.point((c + x, c + y), fill=gcol)
    im = outline(im)
    if state == 'lit':
        fx = img(S, S); fd = ImageDraw.Draw(fx)
        r = 21 + (k % 2)
        fd.ellipse((c - r, c - r, c + r - 1, c + r - 1), outline=(246, 224, 138, 70 + 40 * k))
        im.alpha_composite(fx)
    if state == 'boom':
        fx = img(S, S); fd = ImageDraw.Draw(fx)
        if k == 0:
            fd.ellipse((4, 4, S - 5, S - 5), fill=(255, 246, 200, 230))
        r = [14, 18, 21, 23, 23, 23][k]
        a = [255, 230, 190, 140, 90, 40][k]
        fd.ellipse((c - r, c - r, c + r - 1, c + r - 1), outline=(246, 224, 138, a), width=2 if k < 3 else 1)
        if 1 <= k <= 3:
            # Lichtsäule
            w = [6, 8, 5][k - 1]
            fd.rectangle((c - w // 2, 0, c + w // 2 - 1, c), fill=(255, 246, 200, [220, 170, 110][k - 1]))
        rng = np.random.default_rng(k)
        for _ in range(10 - k):
            ang = rng.random() * 2 * math.pi; rr = 6 + k * 3 + rng.random() * 4
            fd.point((c + math.cos(ang) * rr, c + math.sin(ang) * rr * 0.8), fill=(246, 224, 138, a))
        im.alpha_composite(fx)
    return im

def lantern_post(on, k=0):
    im = img(16, 32); d = ImageDraw.Draw(im)
    d.rectangle((5, 27, 10, 30), fill=D3); d.line((5, 27, 10, 27), fill=D4)
    d.rectangle((7, 11, 8, 26), fill=D2); d.line((7, 11, 7, 26), fill=D3)
    d.line((5, 6, 10, 6), fill=D3); d.line((4, 7, 11, 7), fill=D2)
    glass = [G3, G2, G3][k] if on else D1
    frame = G1 if on else D2
    d.rectangle((5, 8, 10, 12), fill=frame); d.rectangle((6, 8, 9, 12), fill=glass)
    if on:
        d.point((7, 10), fill=GW if k != 1 else G3); d.point((8, 9), fill=GW)
    d.line((5, 13, 10, 13), fill=D3)
    im = outline(im)
    return im

def crystal(state, k=0):
    im = img(16, 32); d = ImageDraw.Draw(im)
    if state == 'idle':
        d.polygon([(8, 2), (12, 8), (12, 24), (8, 29), (4, 24), (4, 8)], fill=M2)
        d.polygon([(8, 2), (8, 29), (4, 24), (4, 8)], fill=M3)
        d.line((9, 5, 11, 9), fill=M1)
        gy = 6 + k * 5
        d.line((10, gy, 11, gy + 2), fill=(255, 255, 255, 255))
        d.rectangle((3, 27, 12, 30), fill=D3); d.line((3, 27, 12, 27), fill=D4)
    else:
        d.rectangle((3, 27, 12, 30), fill=D3); d.line((3, 27, 12, 27), fill=D4)
        body = [(8, 2), (12, 8), (12, 24), (8, 29), (4, 24), (4, 8)]
        if k == 0:
            d.polygon(body, fill=M1)
        elif k == 1:
            d.polygon(body, fill=M2); d.polygon([(8, 2), (8, 29), (4, 24), (4, 8)], fill=M3)
            d.line((6, 6, 9, 13, 7, 19, 10, 25), fill=M1); d.line((9, 13, 11, 15), fill=M1)
        else:
            spread = (k - 1) * 3
            shards = [(-1, -1, 5), (1, -1, 9), (-1, 0, 14), (1, 0, 17), (-1, 1, 21), (1, 1, 24)]
            for i, (sx, sy, y0) in enumerate(shards):
                if k == 4 and i % 2:
                    continue
                x = 8 + sx * spread; y = y0 + sy * spread + (k - 2) * 2
                y = min(y, 25)
                col = M2 if i % 2 else M1
                d.polygon([(x - 2, y), (x + 1, y - 2), (x + 2, y + 2)], fill=col)
    im = outline(im)
    return im

SYMBOLS = {
    'sonne': ["....#....", ".#..#..#.", "..#####..", ".##...##.", "###...###", ".##...##.", "..#####..", ".#..#..#.", "....#...."],
    'mond': ["...####..", "..##.....", ".##......", ".##......", ".##......", ".##......", ".##......", "..##.....", "...####.."],
    'auge': [".........", "...###...", ".##...##.", "#...#...#", "#..###..#", "#...#...#", ".##...##.", "...###...", "........."],
    'schluessel': ["..###....", ".#...#...", ".#...#...", "..###....", "...#.....", "...#.....", "...###...", "...#.....", "...##...."],
    'dreieck': ["....#....", "...#.#...", "...#.#...", "..#...#..", "..#.#.#..", ".#.....#.", ".#.....#.", "#########", "........."],
    'spirale': ["..#####..", ".#.....#.", "#..###..#", "#.#...#.#", "#.#.#.#.#", "#.#..##.#", "#..#....#", ".#..####.", "..#......"],
}

def symbol_tile(rows):
    im = img(); a = np.array(im)
    for y, r in enumerate(rows):
        for x, ch in enumerate(r):
            if ch == '#':
                a[y + 3, x + 3] = G3
    im = outline(Image.fromarray(a))
    return im

def seal(state, k=0):
    S = 32; im = img(S, S); d = ImageDraw.Draw(im); c = 16
    if state in ('aktiv', 'treffer'):
        d.ellipse((4, 4, 27, 27), fill=D2); d.ellipse((6, 6, 25, 25), fill=C1)
        d.ellipse((9, 9, 22, 22), fill=C2)
        for i in range(6):
            ang = math.radians(i * 60 + k * 15)
            d.point((c + round(math.cos(ang) * 9) - 1, c + round(math.sin(ang) * 9) - 1), fill=G3)
        d.ellipse((13, 13, 18, 18), fill=G2); d.point((15, 15), fill=GW)
        im = outline(im)
        if state == 'treffer':
            a = np.array(im); op = a[:, :, 3] > 0
            a[op, :3] = np.clip(a[op, :3].astype(int) + (140 if k == 0 else 70), 0, 255)
            im = Image.fromarray(a)
    else:  # gebrochen k 0..4
        if k <= 1:
            d.ellipse((4, 4, 27, 27), fill=D2); d.ellipse((6, 6, 25, 25), fill=C1); d.ellipse((9, 9, 22, 22), fill=C2)
            d.line((8, 10, 15, 16, 12, 24), fill=G3); d.line((15, 16, 24, 12), fill=G3)
            if k == 1: d.line((16, 6, 15, 16, 22, 23), fill=GW)
            im = outline(im)
        else:
            sh = (k - 1) * 3
            for (x, y, dx, dy) in [(9, 9, -1, -1), (19, 8, 1, -1), (8, 18, -1, 1), (19, 19, 1, 1)]:
                if k == 4 and (x + y) % 2:
                    continue
                d.polygon([(x + dx * sh, y + dy * sh), (x + 5 + dx * sh, y + 1 + dy * sh), (x + 2 + dx * sh, y + 5 + dy * sh)], fill=C2 if k < 4 else C1)
            im = outline(im)
    return im

def main():
    atlas, plan = build_atlas()
    atlas.save(os.path.join(OUT, 'archiv_tileset.png'))
    json.dump(plan, open(os.path.join(OUT, 'archiv_tileset_plan.json'), 'w'), indent=1)
    sheet([break_frames(1)[i] for i in range(8)]).save(os.path.join(OUT, 'Boden_Bruch.png'))
    sheet([rune_plate('idle')]).save(os.path.join(OUT, 'Runenfeld_Ruhe.png'))
    sheet([rune_plate('lit', k) for k in range(4)]).save(os.path.join(OUT, 'Runenfeld_Leuchten.png'))
    sheet([rune_plate('boom', k) for k in range(6)] + [rune_plate('burnt')]).save(os.path.join(OUT, 'Runenfeld_Explosion.png'))
    sheet([lantern_post(False)]).save(os.path.join(OUT, 'Laterne_Aus.png'))
    sheet([lantern_post(True, k) for k in range(3)]).save(os.path.join(OUT, 'Laterne_An.png'))
    sheet([crystal('idle', k) for k in range(4)]).save(os.path.join(OUT, 'Kristall_Ruhe.png'))
    sheet([crystal('break', k) for k in range(5)]).save(os.path.join(OUT, 'Kristall_Zerbrechen.png'))
    sheet([symbol_tile(r) for r in SYMBOLS.values()]).save(os.path.join(OUT, 'Zeichen.png'))
    sheet([seal('aktiv', k) for k in range(4)]).save(os.path.join(OUT, 'Siegel_Aktiv.png'))
    sheet([seal('treffer', k) for k in range(2)]).save(os.path.join(OUT, 'Siegel_Treffer.png'))
    sheet([seal('gebrochen', k) for k in range(5)]).save(os.path.join(OUT, 'Siegel_Gebrochen.png'))
    print('Atlas', atlas.size, 'Zeilen', atlas.size[1] // T)
    print('Symbole', list(SYMBOLS))

if __name__ == '__main__':
    main()
