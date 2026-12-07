"""Zeichnet die Symbole der vier Boss-Ressourcen (24x24 px Pixelgrafik, PRD Boss-Ressourcen 4).

Im Stil von black_ember.png: dunkle Kontur, Licht von oben links, ein leuchtender Kern in der
Akzentfarbe des Bosses. Ohne fremde Vorlagen.

    Höllenfunke (Warlock, Violett)      assets/items/hell_spark.png
    Frostsiegel (Deathknight, Eisblau)  assets/items/frost_seal.png
    Gebundene Seele (Seelenhirte, Grün) assets/items/bound_soul.png
    Verbotene Seite (Archivar, Gold)    assets/items/forbidden_page.png

    python tools/material_art/boss_resource_icons.py assets/items
"""
import math
import os
import sys

from PIL import Image

W = 24
OUTLINE = (12, 8, 16)


def lerp(c1, c2, t):
    t = max(0.0, min(1.0, t))
    return tuple(int(round(c1[i] + (c2[i] - c1[i]) * t)) for i in range(3))


def new_image():
    im = Image.new('RGBA', (W, W), (0, 0, 0, 0))
    return im, im.load()


def fill_shape(px, inside, shade):
    """Füllt alle Felder mit inside(x, y); die Außenkante bekommt die Kontur."""
    cells = [[inside(x, y) for x in range(W)] for y in range(W)]
    for y in range(W):
        for x in range(W):
            if not cells[y][x]:
                continue
            edge = any(
                not (0 <= x + dx < W and 0 <= y + dy < W) or not cells[y + dy][x + dx]
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))
            )
            px[x, y] = (OUTLINE if edge else shade(x, y)) + (255,)
    return cells


def glow_halo(px, cells, color, strength):
    """Ein Schein um die Form (halbdurchsichtig), wie Licht des Kerns."""
    for y in range(W):
        for x in range(W):
            if cells[y][x]:
                continue
            near = sum(
                1
                for dx in (-1, 0, 1)
                for dy in (-1, 0, 1)
                if 0 <= x + dx < W and 0 <= y + dy < W and cells[y + dy][x + dx]
            )
            if near:
                px[x, y] = color + (int(strength * min(near, 3) / 3),)


def hell_spark(path):
    """Ein violetter Funke: vierzackiger Stern mit Flammenzungen und weißheißem Kern."""
    im, px = new_image()
    cx, cy = 11.5, 12.5

    def inside(x, y):
        dx, dy = x + 0.5 - cx - 0.5, y + 0.5 - cy
        a = math.atan2(dy, dx)
        d = math.hypot(dx, dy)
        # vier lange Zacken, vier kurze, leicht gedreht wie eine Flamme
        r = 4.2 + 5.6 * max(0.0, math.cos(2 * (a + 0.25))) ** 6
        r += 2.6 * max(0.0, math.cos(2 * (a + 0.25) + math.pi)) ** 8
        return d <= r and 0 < x < W - 1 and 0 < y < W - 1

    dark = (58, 22, 96)
    mid = (140, 82, 232)
    light = (214, 180, 255)
    hot = (255, 246, 255)

    def shade(x, y):
        d = math.hypot(x + 0.5 - cx - 0.5, y + 0.5 - cy)
        lx = (x - cx) / 10.0
        ly = (y - cy) / 10.0
        t = 1.0 - d / 8.0 + 0.25 * (-lx - ly)
        if t > 0.8:
            return hot
        if t > 0.55:
            return lerp(mid, light, (t - 0.55) / 0.25)
        return lerp(dark, mid, t / 0.55)

    cells = fill_shape(px, inside, shade)
    glow_halo(px, cells, (167, 139, 250), 120)
    # kleine Funken daneben
    for (x, y) in [(19, 5), (4, 19), (20, 18)]:
        px[x, y] = light + (255,)
    for (x, y) in [(18, 5), (20, 5), (19, 4), (19, 6)]:
        px[x, y] = (140, 82, 232, 150)
    im.save(path)


def frost_seal(path):
    """Ein eisblaues Siegel: runde Münze mit gezacktem Rand und eingeprägtem Frostkristall."""
    im, px = new_image()
    cx, cy = 11.5, 11.5

    def inside(x, y):
        dx, dy = x + 0.5 - cx - 0.5, y + 0.5 - cy - 0.5
        a = math.atan2(dy, dx)
        r = 9.6 + 0.7 * math.cos(12 * a)
        return math.hypot(dx, dy) <= r

    dark = (24, 66, 98)
    mid = (70, 148, 196)
    light = (200, 236, 252)

    def shade(x, y):
        dx, dy = x + 0.5 - cx - 0.5, y + 0.5 - cy - 0.5
        d = math.hypot(dx, dy)
        t = 0.6 - 0.05 * dx - 0.06 * dy
        col = lerp(dark, light, t) if t > 0.5 else lerp(dark, mid, t * 2)
        if 6.8 <= d <= 7.8:  # innerer Ring
            col = lerp(col, dark, 0.55)
        return col

    fill_shape(px, inside, shade)
    # Frostkristall: drei Achsen mit Ästchen
    crystal = set()
    for k in range(3):
        a = k * math.pi / 3
        for s in range(-5, 6):
            crystal.add((round(cx + 0.5 + s * math.cos(a)), round(cy + 0.5 + s * math.sin(a))))
        for sign in (-1, 1):
            for b in (a + math.pi / 4, a - math.pi / 4):
                bx = cx + 0.5 + sign * 3 * math.cos(a)
                by = cy + 0.5 + sign * 3 * math.sin(a)
                crystal.add((round(bx + sign * math.cos(b)), round(by + sign * math.sin(b))))
    for (x, y) in crystal:
        px[x, y] = (236, 250, 255, 255)
    px[round(cx + 0.5), round(cy + 0.5)] = (255, 255, 255, 255)
    # Glanz oben links
    for (x, y) in [(6, 5), (7, 4), (5, 6)]:
        px[x, y] = (240, 252, 255, 255)
    im.save(path)


def bound_soul(path):
    """Eine geistergrüne Seele (Flamme mit Gesicht-Schimmer), von einer Eisenkette umschlungen."""
    im, px = new_image()
    cx = 11.5

    def inside(x, y):
        # Tropfen: unten rund, oben spitz und leicht geschwungen
        fx = x + 0.5 - cx - 0.5 - 1.2 * math.sin((y - 2) / 4.0)
        if y < 2 or y > 21:
            return False
        if y >= 13:
            return fx * fx + (y + 0.5 - 14.5) ** 2 * 1.2 <= 49
        width = 7.0 * (y - 2) / 11.0
        return abs(fx) <= width

    dark = (22, 84, 54)
    mid = (84, 210, 140)
    light = (200, 255, 222)

    def shade(x, y):
        t = 0.35 + 0.5 * (1.0 - abs(x - cx) / 7.0) * (0.4 + y / 30.0) - 0.02 * (x - cx)
        return lerp(dark, mid, t * 1.4) if t < 0.7 else lerp(mid, light, (t - 0.7) * 3)

    cells = fill_shape(px, inside, shade)
    glow_halo(px, cells, (134, 239, 172), 110)
    # Augen-Schimmer
    for (x, y) in [(10, 13), (14, 13)]:
        px[x, y] = (236, 255, 244, 255)
    # Kette quer über die Seele: Glieder abwechselnd hell und dunkel
    iron_dark = (40, 38, 46)
    iron = (110, 108, 120)
    iron_light = (170, 168, 182)
    for x in range(2, 22):
        y = round(15.5 + 2.2 * math.sin((x - 2) / 5.0) - (x - 2) * 0.12)
        link = (x // 3) % 2
        px[x, y] = (iron_light if link else iron) + (255,)
        px[x, y + 1] = iron_dark + (255,)
        if link:
            px[x, y - 1] = iron + (255,)
    im.save(path)


def forbidden_page(path):
    """Eine vergilbte Seite mit Textzeilen, eingerissener Ecke und einem glühenden Goldsiegel."""
    im, px = new_image()
    left, right, top, bottom = 4, 19, 2, 21

    def inside(x, y):
        if x < left or x > right or y < top or y > bottom:
            return False
        if x + y > right + top + 4 and y < top + 5 and x > right - 4:  # Eselsohr oben rechts
            return x + y <= right + top + 5
        if (bottom - y) + (x - left) < 2:  # Riss unten links
            return False
        return True

    paper_dark = (150, 112, 60)
    paper = (214, 182, 122)
    paper_light = (244, 226, 180)

    def shade(x, y):
        t = 0.75 - (x - left) / 30.0 - (y - top) / 34.0
        col = lerp(paper_dark, paper_light, t)
        if (x * 5 + y * 11) % 13 == 0:
            col = lerp(col, paper_dark, 0.35)
        return col

    fill_shape(px, inside, shade)
    # Eselsohr schattiert
    for (x, y) in [(17, 3), (18, 4), (17, 4)]:
        px[x, y] = paper_dark + (255,)
    # Textzeilen (dunkle Tinte), mit Lücken
    ink = (66, 40, 22)
    for row, (start, end) in zip(range(5, 20, 2), [(6, 15), (6, 17), (6, 12), (6, 17),
                                                    (6, 10), (6, 17), (6, 14), (6, 16)]):
        for x in range(start, end + 1):
            if (x + row) % 7 != 0:
                px[x, row] = ink + (255,)
    # Goldsiegel unten rechts mit Glühen
    gold_dark = (140, 88, 20)
    gold = (232, 176, 74)
    gold_hot = (255, 236, 170)
    scx, scy = 15.5, 16.5
    for y in range(12, 22):
        for x in range(11, 21):
            d = math.hypot(x + 0.5 - scx, y + 0.5 - scy)
            if d <= 3.6:
                col = gold_hot if d < 1.3 else (gold if d < 2.6 else gold_dark)
                px[x, y] = col + (255,)
            elif d <= 4.6:
                r, g, b, a = px[x, y]
                if a == 0:
                    px[x, y] = gold + (110,)
                else:
                    px[x, y] = lerp((r, g, b), gold, 0.5) + (255,)
    im.save(path)


def main():
    out_dir = sys.argv[1]
    hell_spark(os.path.join(out_dir, 'hell_spark.png'))
    frost_seal(os.path.join(out_dir, 'frost_seal.png'))
    bound_soul(os.path.join(out_dir, 'bound_soul.png'))
    forbidden_page(os.path.join(out_dir, 'forbidden_page.png'))


if __name__ == '__main__':
    main()
