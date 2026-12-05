"""Zeichnet das Symbol der Runentafel (assets/items/rune_tablet.png, 24x24 px Pixelgrafik).

Eine steinerne Tafel mit gewölbtem Kopf, Messingrand und Licht von oben links; darin drei Reihen
eingeritzter Runen, die bläulich leuchten. Ohne fremde Vorlagen.

    python tools/material_art/rune_tablet_icon.py assets/items/rune_tablet.png
"""
import sys
from PIL import Image

W = 24
im = Image.new('RGBA', (W, W), (0, 0, 0, 0))
px = im.load()

# Form: Rechteck x 5..18, y 4..21, Kopf als Bogen (oben abgerundet), unten rechts ein Abbruch
left, right, top, bottom = 5, 18, 3, 21
cx = (left + right) / 2.0
def inside(x, y):
    if x < left or x > right or y < top or y > bottom:
        return False
    # gewölbter Kopf
    if y < top + 4:
        dx = (x + 0.5 - (cx + 0.5)) / ((right - left + 1) / 2.0)
        dy = (top + 4 - (y + 0.5)) / 4.0
        if dx * dx + dy * dy > 1.0:
            return False
    # Abbruch unten rechts
    if x + (bottom - y) > right + 1 and y > bottom - 3:
        return False
    return True

def lerp(c1, c2, t):
    return tuple(int(round(c1[i] + (c2[i] - c1[i]) * t)) for i in range(3))

outline = (22, 17, 12)
brass_dark = (112, 82, 40)
brass = (176, 136, 74)
brass_light = (226, 190, 120)
stone_dark = (52, 46, 44)
stone = (78, 70, 64)
stone_light = (104, 94, 84)

cells = [[inside(x, y) for x in range(W)] for y in range(W)]
def edge_depth(x, y):
    """0 = Außenkante, 1 = Messingrand, 2+ = Fläche."""
    for d in range(3):
        for dx, dy in ((d + 1, 0), (-d - 1, 0), (0, d + 1), (0, -d - 1)):
            nx, ny = x + dx, y + dy
            if not (0 <= nx < W and 0 <= ny < W) or not cells[ny][nx]:
                return d
    return 3

for y in range(W):
    for x in range(W):
        if not cells[y][x]:
            continue
        d = edge_depth(x, y)
        # Licht von oben links
        light = max(0.0, min(1.0, 0.75 - (x - left) / 22.0 - (y - top) / 26.0))
        if d == 0:
            col = outline
        elif d == 1:
            col = lerp(brass_dark, brass_light, light * 1.2) if light > 0.2 else lerp(brass_dark, brass, light * 3)
        else:
            col = lerp(stone_dark, stone_light, light)
            # feine Körnung
            if (x * 7 + y * 13) % 11 == 0:
                col = lerp(col, stone_dark, 0.5)
        px[x, y] = col + (255,)

# Eingeritzte Runen (drei Reihen), leuchtend
glow = (88, 100, 168)
rune = (176, 192, 255)
hot = (236, 240, 255)
glyphs = [
    # Reihe 1: zwei Zeichen (Pfeil, Haken)
    [(9, 8), (9, 9), (9, 10), (8, 9), (10, 9), (13, 8), (13, 9), (13, 10), (14, 8), (15, 9)],
    # Reihe 2: zwei Zeichen (Gabel, Kreuz)
    [(8, 13), (10, 13), (9, 14), (9, 15), (13, 13), (15, 13), (14, 14), (13, 15), (15, 15)],
    # Reihe 3: eine Wellenlinie
    [(8, 18), (9, 17), (10, 18), (11, 17), (12, 18), (13, 17), (14, 18)],
]
rune_pixels = set(p for row in glyphs for p in row)
for (x, y) in list(rune_pixels):
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        nx, ny = x + dx, y + dy
        if (nx, ny) in rune_pixels or not cells[ny][nx] or edge_depth(nx, ny) < 2:
            continue
        r, g, b, a = px[nx, ny]
        px[nx, ny] = lerp((r, g, b), glow, 0.3) + (255,)
for (x, y) in rune_pixels:
    px[x, y] = rune + (255,)
for (x, y) in [(9, 9), (14, 14), (11, 17)]:
    px[x, y] = hot + (255,)

im.save(sys.argv[1])
