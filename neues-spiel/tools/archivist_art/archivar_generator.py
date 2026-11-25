"""Der Archivar - Pixel-Art-Boss im Stil des Tiny RPG Character Asset Pack.
Jedes Bild 100x100, Figur schaut nach rechts, Sheets einzeilig."""
import math, os, sys
import numpy as np
from PIL import Image, ImageDraw

OUTDIR = sys.argv[1] if len(sys.argv) > 1 else "out"
os.makedirs(OUTDIR, exist_ok=True)

def hx(s, a=255):
    s = s.lstrip('#'); return (int(s[0:2], 16), int(s[2:4], 16), int(s[4:6], 16), a)

BLACK = hx('000000')
D0, D1, D2, D3, D4, D5 = (hx(c) for c in ('1f1a1a', '241c21', '32272e', '44373d', '5b4b53', '75716e'))
G1, G2, G3, GW = (hx(c) for c in ('c97d3f', 'e8b04a', 'f6e08a', 'fff6c8'))
P1, P2, P3 = (hx(c) for c in ('b1a9a6', 'd8cfc0', 'f2ead8'))
C1, C2 = hx('6f1a29'), hx('972f34')
SK1, SK2 = hx('98857d'), hx('7e6160')
M1, M2, M3 = hx('e6eef5'), hx('a9bfd0'), hx('6d8aa3')
RED = hx('e02a2a')

W = H = 100

def layer():
    return Image.new('RGBA', (W, H), (0, 0, 0, 0))

def outline(im):
    a = np.array(im)
    op = a[:, :, 3] > 0
    n = np.zeros_like(op)
    n[1:, :] |= op[:-1, :]; n[:-1, :] |= op[1:, :]
    n[:, 1:] |= op[:, :-1]; n[:, :-1] |= op[:, 1:]
    edge = n & ~op
    a[edge] = BLACK
    return Image.fromarray(a)

def comp(base, part, do_outline=True):
    if do_outline:
        part = outline(part)
    base.alpha_composite(part)

def poly(d, pts, col, ox=0, oy=0):
    d.polygon([(x + ox, y + oy) for x, y in pts], fill=col)

def px(d, pts, col, ox=0, oy=0):
    for x, y in pts:
        d.point((x + ox, y + oy), fill=col)

def line(d, pts, col, ox=0, oy=0, w=1):
    d.line([(x + ox, y + oy) for x, y in pts], fill=col, width=w)

# ---------------------------------------------------------------- Teile

def part_robe(ox, oy, hem_phase=0.0, hem_shift=0, squash=1.0):
    L = layer(); d = ImageDraw.Draw(L)
    # Saum: Zacken, die flattern
    hem = []
    xs = [62, 59, 56, 53, 50, 47, 44, 41, 38]
    for i, x in enumerate(xs):
        up = (i % 2 == 1)
        wob = round(math.sin(hem_phase + i * 1.3) * 1.0)
        y = (57 if up else 54) + (wob if up else 0)
        sh = hem_shift * (i / (len(xs) - 1))  # hinten stärker nachziehen
        hem.append((x + round(sh) - (1 if i == len(xs) - 1 else 0), y))
    pts = [(44, 35), (56, 35), (58, 41), (61, 50)] + hem + [(38, 50), (41, 42)]
    poly(d, pts, D2, ox, oy)
    # Vorderbahn heller
    poly(d, [(52, 36), (56, 36), (58, 42), (60, 50), (61 + 0, 54), (56, 54), (53, 46)], D3, ox, oy)
    line(d, [(56, 36), (58, 42), (60, 49)], D4, ox, oy)
    # Falten
    line(d, [(46, 39), (44, 46), (43, 53)], D1, ox, oy)
    line(d, [(49, 41), (48, 47), (48, 54)], D1, ox, oy)
    # Goldene Runen-Stickerei an der Vorderbahn
    px(d, [(56, 45), (57, 47), (56, 49), (57, 51), (58, 53)], G1, ox, oy)
    px(d, [(57, 45)], G2, ox, oy)
    if squash != 1.0:
        L = squash_v(L, squash, 57 + oy)
    return L

def squash_v(L, f, bottom):
    bb = L.getbbox()
    if not bb:
        return L
    crop = L.crop((0, 0, W, bottom + 1))
    h = max(1, round((bottom + 1) * f))
    small = crop.resize((W, h), Image.NEAREST)
    out = layer(); out.paste(small, (0, bottom + 1 - h))
    return out

def part_hood(ox, oy, eye=1.0, droop=0):
    L = layer(); d = ImageDraw.Draw(L)
    o = oy + droop
    poly(d, [(45, 36), (44, 31), (44, 27), (46, 23), (42, 19), (49, 21), (53, 21), (56, 23), (58, 27), (58, 32), (57, 36)], D3, ox, o)
    # Schatten hinten
    poly(d, [(45, 36), (44, 31), (44, 27), (46, 23), (42, 19), (46, 22), (47, 27), (47, 35)], D2, ox, o)
    line(d, [(50, 21), (53, 21), (56, 23), (57, 26)], D4, ox, o)
    # Gesichtsöffnung
    poly(d, [(51, 26), (55, 25), (57, 28), (57, 33), (54, 35), (51, 33), (50, 29)], BLACK, ox, o)
    if eye > 0:
        c = GW if eye > 1.2 else (G3 if eye > 0.6 else G1)
        px(d, [(53, 29), (56, 29)], c, ox, o)
        if eye > 1.2:
            px(d, [(54, 29), (55, 29)], G2, ox, o)
    return L

def part_clasp(ox, oy):
    L = layer(); d = ImageDraw.Draw(L)
    px(d, [(53, 37), (54, 37)], G2, ox, oy)
    px(d, [(53, 38), (54, 38)], G1, ox, oy)
    return L

def arm(shoulder, hand, ox, oy, near=True, elbow=None):
    L = layer(); d = ImageDraw.Draw(L)
    path = [shoulder] + ([elbow] if elbow else []) + [hand]
    line(d, path, D2 if not near else D3, ox, oy, w=3)
    line(d, [(x + 1, y) for x, y in path], D4 if near else D3, ox, oy)
    poly(d, [(hand[0] - 1, hand[1] - 1), (hand[0] + 1, hand[1] - 1), (hand[0] + 1, hand[1] + 1), (hand[0] - 1, hand[1] + 1)], SK1, ox, oy)
    px(d, [(hand[0] - 1, hand[1] + 1)], SK2, ox, oy)
    return L

def part_book(bx, by, glow=0.0, closed=False):
    """bx,by = linke obere Ecke der Seiten. glow 0..1"""
    L = layer(); d = ImageDraw.Draw(L)
    if closed:
        poly(d, [(bx, by + 1), (bx + 6, by + 1), (bx + 6, by + 5), (bx, by + 5)], C1)
        line(d, [(bx, by + 1), (bx + 6, by + 1)], C2)
        line(d, [(bx + 1, by + 4), (bx + 6, by + 4)], P2)
        px(d, [(bx + 3, by + 2), (bx + 3, by + 3)], G2)
        return L
    page = P3 if glow > 0.5 else P2
    # Einband unten
    poly(d, [(bx - 1, by + 4), (bx + 9, by + 4), (bx + 9, by + 5), (bx - 1, by + 5)], C1)
    px(d, [(bx - 1, by + 3), (bx + 9, by + 3), (bx - 1, by + 4), (bx + 9, by + 4)], C2)
    # Seiten (oben leicht gewölbt)
    poly(d, [(bx, by + 1), (bx + 1, by), (bx + 3, by), (bx + 4, by + 1), (bx + 5, by), (bx + 7, by), (bx + 8, by + 1), (bx + 8, by + 3), (bx, by + 3)], page)
    line(d, [(bx + 4, by + 1), (bx + 4, by + 3)], P1)
    # Schrift-Zeilen
    c = G1 if glow > 0.2 else P1
    px(d, [(bx + 1, by + 2), (bx + 2, by + 2), (bx + 6, by + 2), (bx + 7, by + 2)], c)
    if glow > 0.7:
        px(d, [(bx + 2, by + 1), (bx + 6, by + 1)], G3)
    return L

def part_lantern(lx, ly, lit=1.0, chain=3):
    """lx,ly = Aufhängepunkt (Hand)."""
    L = layer(); d = ImageDraw.Draw(L)
    for i in range(1, chain + 1):
        px(d, [(lx, ly + i)], D5)
    t = ly + chain + 1
    poly(d, [(lx - 1, t), (lx + 1, t), (lx + 2, t + 1), (lx - 2, t + 1)], D3)
    glass = G3 if lit > 0.6 else (G1 if lit > 0.2 else D2)
    poly(d, [(lx - 2, t + 2), (lx + 2, t + 2), (lx + 2, t + 5), (lx - 2, t + 5)], G1 if lit > 0.2 else D2)
    poly(d, [(lx - 1, t + 2), (lx + 1, t + 2), (lx + 1, t + 5), (lx - 1, t + 5)], glass)
    if lit > 0.6:
        px(d, [(lx, t + 3)], GW)
    line(d, [(lx - 2, t + 6), (lx + 2, t + 6)], D3)
    return L

def part_page(x, y, tilt=0):
    L = layer(); d = ImageDraw.Draw(L)
    if tilt == 0:
        poly(d, [(x, y), (x + 3, y), (x + 3, y + 2), (x, y + 2)], P2)
        px(d, [(x + 1, y + 1)], P1)
    else:
        poly(d, [(x, y + 1), (x + 2, y), (x + 3, y + 2), (x + 1, y + 3)], P2)
    return L

# ---------------------------------------------------------------- Effekte (ohne Umriss)

def fx_layer():
    return layer()

def fx_sparks(L, pts, col):
    d = ImageDraw.Draw(L)
    for p in pts:
        d.point(p, fill=col)

def fx_glyph(L, cx, cy, col):
    """kleine Rune 3x3"""
    d = ImageDraw.Draw(L)
    for p in [(cx, cy - 1), (cx - 1, cy), (cx + 1, cy), (cx, cy + 1), (cx, cy)]:
        d.point(p, fill=col)

def fx_ring(L, cx, cy, r, col, step=1):
    d = ImageDraw.Draw(L)
    n = max(8, int(2 * math.pi * r))
    for i in range(0, n, step):
        a = 2 * math.pi * i / n
        d.point((round(cx + r * math.cos(a)), round(cy + r * 0.7 * math.sin(a))), fill=col)

def fx_hex(L, cx, cy, r, cols, frac=1.0, shimmer=None, fill_a=0):
    d = ImageDraw.Draw(L)
    pts = [(cx + r * math.cos(math.radians(60 * i)), cy + r * math.sin(math.radians(60 * i))) for i in range(6)]
    pts = [(round(x), round(y)) for x, y in pts]
    if fill_a and frac >= 1.0:
        tmp = layer(); ImageDraw.Draw(tmp).polygon(pts, fill=(200, 220, 235, fill_a))
        L.alpha_composite(tmp)
        d = ImageDraw.Draw(L)
    segs = int(round(6 * frac))
    for i in range(segs):
        a, b = pts[i], pts[(i + 1) % 6]
        d.line([a, b], fill=cols[1], width=1)
    for i in range(segs + (1 if frac < 1 else 0)):
        d.point(pts[i % 6], fill=cols[0])
    if shimmer is not None and frac >= 1.0:
        i = shimmer % 6
        a, b = pts[i], pts[(i + 1) % 6]
        for t in (0.35, 0.5, 0.65):
            d.point((round(a[0] + (b[0] - a[0]) * t), round(a[1] + (b[1] - a[1]) * t)), fill=cols[0])

# ---------------------------------------------------------------- ganze Figur

def figure(dx=0, dy=0, lean=0, hem_phase=0.0, hem_shift=0, eye=1.0,
           book=None, book_glow=0.0, book_closed=False, arm_hand=None, elbow=None,
           lantern=(0, 0), lantern_lit=1.0, page_pos=((31, 26),), droop=0,
           squash=1.0, show_lantern=True, show_book=True, show_page=True):
    img = layer()
    ox, oy = dx, dy
    # schwebende Seiten hinten
    if show_page:
        for i, (x, y) in enumerate(page_pos):
            comp(img, part_page(x + ox, y + oy, tilt=i % 2))
    # Laterne + hinterer Arm
    back_hand = (35 + lantern[0] // 2, 43)
    if show_lantern:
        comp(img, arm((44, 37), back_hand, ox, oy, near=False))
    if show_lantern:
        comp(img, part_lantern(back_hand[0] + ox + lantern[0] - lantern[0] // 2, back_hand[1] + oy + lantern[1] + 1, lantern_lit))
    # Robe
    comp(img, part_robe(ox, oy, hem_phase, hem_shift, squash))
    if squash == 1.0:
        comp(img, part_hood(ox + lean, oy, eye, droop))
        comp(img, part_clasp(ox + lean, oy), do_outline=False)
    # vorderer Arm + Buch
    if show_book:
        bx, by = book if book else (62, 37)
        hand = arm_hand if arm_hand else (bx, by + 5)
        comp(img, arm((56 + lean, 38), hand, ox, oy, near=True, elbow=elbow))
        comp(img, part_book(bx + ox, by + oy, book_glow, book_closed))
    return img

def bob(i, n, amp=1):
    return round(math.sin(2 * math.pi * i / n) * amp)

# ---------------------------------------------------------------- Animationen

def anim_idle():
    fr = []
    n = 6
    for i in range(n):
        b = [0, -1, -1, 0, 1, 1][i]
        img = figure(dy=b, hem_phase=i * 2 * math.pi / n, lantern=([0, 0, 1, 1, 0, 0][i], 0),
                     book_glow=0.3 + 0.3 * (i in (2, 3)),
                     page_pos=((31, 26 + [0, 0, -1, -1, 0, 0][i] - b),))
        fr.append(img)
    return fr

def anim_walk():
    fr = []
    n = 8
    for i in range(n):
        b = [0, -1, -1, -1, 0, 1, 1, 1][i]
        img = figure(dy=b, lean=1, hem_phase=i * 2 * math.pi / n, hem_shift=-2 - (i % 2),
                     lantern=(-2 + (i % 4 > 1), 0), book=(63, 38),
                     page_pos=((29 - (i % 2), 27),), book_glow=0.3)
        fr.append(img)
    return fr

def anim_attack01():
    """Runen wirken: Buch hebt sich, Runen steigen auf, Bild 7 = Freisetzen."""
    fr = []
    books = [(62, 37), (62, 36), (63, 34), (63, 33), (63, 33), (63, 33), (64, 33), (63, 34), (62, 36), (62, 37)]
    glow = [0.3, 0.4, 0.6, 0.8, 1.0, 1.0, 1.0, 0.7, 0.4, 0.3]
    eye = [1, 1, 1, 1.4, 1.4, 1.4, 1.6, 1, 1, 1]
    for i in range(10):
        img = figure(hem_phase=i * 0.7, book=books[i], book_glow=glow[i], eye=eye[i],
                     lean=1 if 3 <= i <= 7 else 0)
        fx = fx_layer()
        bx, by = books[i]
        if i in (3, 4, 5):
            k = i - 2
            for j in range(k + 1):
                fx_glyph(fx, bx + 2 + j * 3, by - 3 - j * 3 - (i - 3), G2 if j % 2 else G3)
        if i == 6:  # Freisetzen
            fx_ring(fx, bx + 12, by + 2, 6, G3)
            fx_ring(fx, bx + 12, by + 2, 3, GW)
            fx_sparks(fx, [(bx + 12, by + 2), (bx + 10, by - 2), (bx + 15, by - 1), (bx + 17, by + 4)], GW)
        if i == 7:
            fx_ring(fx, bx + 13, by + 2, 8, G1, step=2)
            fx_sparks(fx, [(bx + 9, by - 4), (bx + 18, by - 2), (bx + 16, by + 7)], G2)
        if i == 8:
            fx_sparks(fx, [(bx + 8, by - 6), (bx + 19, by - 4)], G1)
        img.alpha_composite(fx)
        fr.append(img)
    return fr

def anim_attack02():
    """Zeichen zeigen: Buch über den Kopf, Lichtsäule nach oben. Bilder 7-9 = Halten (Schleife)."""
    fr = []
    books = [(62, 37), (62, 33), (61, 28), (59, 22), (55, 16), (51, 12), (51, 11), (51, 12), (51, 11), (55, 16), (60, 25), (62, 37)]
    hands = [None, None, None, None, (59, 21), (55, 17), (55, 16), (55, 17), (55, 16), (59, 21), None, None]
    elbows = [None, None, (61, 33), (62, 30), (62, 29), (61, 27), (61, 27), (61, 27), (61, 27), (62, 29), (62, 31), None]
    for i in range(12):
        glow = 1.0 if 5 <= i <= 8 else 0.5
        img = figure(hem_phase=i * 0.6, book=books[i], arm_hand=hands[i], elbow=elbows[i], book_glow=glow,
                     eye=1.5 if 5 <= i <= 8 else 1)
        fx = fx_layer(); d = ImageDraw.Draw(fx)
        if 5 <= i <= 8:
            bx, by = books[i]
            cx = bx + 4
            a = 160 if i % 2 else 110
            d.line([(cx, 1), (cx, by - 1)], fill=(246, 224, 138, a))
            d.line([(cx - 2, 3), (cx - 2, by - 1)], fill=(232, 176, 74, a // 2))
            d.line([(cx + 2, 3), (cx + 2, by - 1)], fill=(232, 176, 74, a // 2))
            fx_sparks(fx, [(cx - 4, by - 3 - (i % 3)), (cx + 5, by - 5 + (i % 2)), (cx - 1, by - 7)], G3)
        img.alpha_composite(fx)
        fr.append(img)
    return fr

def anim_attack03():
    """Spiegelschild: Buch an die Brust, Spiegel-Sechseck baut sich auf. Bilder 5-8 = Schleife."""
    fr = []
    for i in range(8):
        img = figure(hem_phase=i * 0.8, book=(57, 39), arm_hand=(57, 43), book_closed=True,
                     eye=1.5 if i >= 2 else 1, dy=-1 if i >= 2 else 0)
        fx = fx_layer()
        cols = (M1, M2)
        if i == 2:
            fx_sparks(fx, [(30, 38), (70, 38), (50, 16), (50, 62), (36, 22), (64, 56)], M1)
        elif i == 3:
            fx_hex(fx, 50, 39, 24, cols, frac=0.5)
        elif i >= 4:
            fx_hex(fx, 50, 39, 24, cols, frac=1.0, shimmer=i - 4, fill_a=35 if i % 2 else 50)
        img.alpha_composite(fx)
        fr.append(img)
    return fr

def anim_hurt():
    fr = []
    base = [figure(dx=-1, eye=1.6), figure(dx=-2, eye=1.6), figure(dx=-1), figure()]
    for i, img in enumerate(base):
        if i == 1:
            a = np.array(img)
            op = a[:, :, 3] > 0
            black = (a[:, :, 0] < 8) & (a[:, :, 1] < 8) & (a[:, :, 2] < 8) & op
            a[black] = RED
            tint = op & ~black
            a[tint, 0] = np.clip(a[tint, 0] * 0.6 + 110, 0, 255)
            a[tint, 1] = (a[tint, 1] * 0.55).astype(np.uint8)
            a[tint, 2] = (a[tint, 2] * 0.55).astype(np.uint8)
            img = Image.fromarray(a)
        elif i == 2:
            a = np.array(img)
            op = a[:, :, 3] > 0
            a[op, 0] = np.clip(a[op, 0].astype(int) + 40, 0, 255)
            img = Image.fromarray(a)
        fr.append(img)
    return fr

def anim_death():
    fr = []
    # 1-2: Zucken, Augen flackern
    fr.append(figure(dx=-1, eye=1.6))
    fr.append(figure(dx=-1, eye=0.5, lantern=(0, 2), book_glow=0.0))
    # 3: Kapuze sinkt, Laterne fällt
    img = figure(eye=0.3, droop=2, show_lantern=False, book=(62, 40), book_glow=0)
    comp(img, part_lantern(34, 49, lit=0.5, chain=1))
    fr.append(img)
    # 4-6: Robe sackt zusammen, Seiten fliegen auf
    for k, s in enumerate((0.8, 0.6, 0.42)):
        img = figure(squash=s, show_lantern=False, show_book=False, show_page=False, eye=0)
        comp(img, part_lantern(35, 50, lit=0.3, chain=0))
        comp(img, part_book(62, 52, closed=True))
        for j in range(3 + k):
            comp(img, part_page(42 + j * 5 + k, 30 - k * 4 - (j % 2) * 3, tilt=j % 2))
        fr.append(img)
    # 7-10: Haufen, Seiten verwehen, Funken verglühen
    for k in range(4):
        img = layer()
        pile = layer(); d = ImageDraw.Draw(pile)
        poly(d, [(39, 57), (41, 53), (45, 51), (52, 51), (57, 52), (61, 55), (62, 57)], D2)
        line(d, [(45, 52), (52, 52)], D3)
        px(d, [(55, 54), (57, 55)], G1)
        comp(img, pile)
        comp(img, part_lantern(35, 50, lit=0.0 if k > 1 else 0.3, chain=0))
        comp(img, part_book(62, 52, closed=True))
        if k < 3:
            for j in range(3 - k):
                comp(img, part_page(44 + j * 6 + k * 2, 22 - k * 6 + (j % 2) * 4, tilt=(j + k) % 2))
        fx = fx_layer()
        if k < 3:
            fx_sparks(fx, [(48 + k, 46 - k * 4), (53 - k, 44 - k * 5), (46, 40 - k * 3)], G1 if k else G2)
        img.alpha_composite(fx)
        fr.append(img)
    return fr

ANIMS = {
    'Idle': anim_idle, 'Walk': anim_walk, 'Attack01': anim_attack01,
    'Attack02': anim_attack02, 'Attack03': anim_attack03, 'Hurt': anim_hurt, 'Death': anim_death,
}

def sheet(frames):
    s = Image.new('RGBA', (W * len(frames), H), (0, 0, 0, 0))
    for i, f in enumerate(frames):
        s.paste(f, (i * W, 0))
    return s

if __name__ == '__main__':
    allf = {}
    for name, fn in ANIMS.items():
        frames = fn()
        allf[name] = frames
        sheet(frames).save(os.path.join(OUTDIR, f'Archivar_{name}.png'))
        print(name, len(frames))
    # Übersicht wie im Pack: eine Zeile je Animation
    cols = max(len(v) for v in allf.values())
    ov = Image.new('RGBA', (W * cols, H * len(allf)), (0, 0, 0, 0))
    for r, (name, frames) in enumerate(allf.items()):
        for c, f in enumerate(frames):
            ov.paste(f, (c * W, r * H))
    ov.save(os.path.join(OUTDIR, 'Archivar.png'))
