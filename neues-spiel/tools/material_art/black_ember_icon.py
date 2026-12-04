"""Zeichnet das Symbol der Schwarzglut (assets/items/black_ember.png, 24x24 px Pixelgrafik).

Ein dunkler Klumpen mit Licht von oben links und karmesinroten Glutrissen, ohne fremde Vorlagen.

    python tools/material_art/black_ember_icon.py assets/items/black_ember.png
"""
import sys, math
from PIL import Image
W = 24
im = Image.new('RGBA', (W, W), (0, 0, 0, 0))
px = im.load()
# Unregelmäßiger Klumpen: Radius je Winkel
cx, cy = 11.6, 12.6
def radius(a):
    return 8.4 + 1.1*math.sin(3*a+0.6) + 0.7*math.sin(5*a+2.1) + 0.4*math.cos(7*a)
inside = [[False]*W for _ in range(W)]
for y in range(W):
    for x in range(W):
        dx, dy = x+0.5-cx, (y+0.5-cy)*1.12
        d = math.hypot(dx, dy)
        a = math.atan2(dy, dx)
        if d <= radius(a) and 1 <= x <= W-2 and 1 <= y <= W-2:
            inside[y][x] = True
def lerp(c1, c2, t):
    return tuple(int(round(c1[i]+(c2[i]-c1[i])*t)) for i in range(3))
dark = (10, 7, 12)
mid = (34, 26, 36)
light = (66, 52, 64)
for y in range(W):
    for x in range(W):
        if not inside[y][x]:
            continue
        edge = not all(inside[y+dy][x+dx] for dx, dy in ((1,0),(-1,0),(0,1),(0,-1)) if 0 <= x+dx < W and 0 <= y+dy < W)
        # Licht von oben links
        lx, ly = (x+0.5-cx)/9.0, (y+0.5-cy)/9.0
        t = max(0.0, min(1.0, 0.55 - 0.6*lx - 0.75*ly))
        # Facetten: grob quantisieren
        t = round(t*3)/3
        col = lerp(dark, light, t) if t > 0.5 else lerp(dark, mid, t*2)
        if edge:
            col = (5, 3, 7)
        px[x, y] = col + (255,)
# Glutrisse (Karmesin), Kern heller
cracks = [
    [(6,10),(8,11),(10,10),(12,12),(14,12),(16,14),(18,14)],
    [(10,10),(10,8),(11,6)],
    [(12,12),(11,15),(9,17)],
    [(14,12),(15,9),(17,8)],
    [(16,14),(15,17),(16,19)],
]
glow = (140, 16, 33)
core = (214, 42, 60)
hot = (255, 120, 110)
def line(p0, p1):
    (x0, y0), (x1, y1) = p0, p1
    n = max(abs(x1-x0), abs(y1-y0))
    return [(round(x0+(x1-x0)*i/n), round(y0+(y1-y0)*i/n)) for i in range(n+1)]
crack_pixels = set()
for path in cracks:
    for i in range(len(path)-1):
        crack_pixels.update(line(path[i], path[i+1]))
# Schein um die Risse
for (x, y) in list(crack_pixels):
    for dx, dy in ((1,0),(-1,0),(0,1),(0,-1)):
        nx, ny = x+dx, y+dy
        if (nx, ny) in crack_pixels or not inside[ny][nx]:
            continue
        r, g, b, a = px[nx, ny]
        if (r, g, b) == (5, 3, 7):
            continue
        px[nx, ny] = lerp((r, g, b), glow, 0.45) + (255,)
for (x, y) in crack_pixels:
    if inside[y][x]:
        px[x, y] = glow + (255,)
for (x, y) in [(8,11),(10,10),(12,12),(14,12),(16,14),(10,8),(15,9),(11,15)]:
    px[x, y] = core + (255,)
for (x, y) in [(12,12),(14,12)]:
    px[x, y] = hot + (255,)
im.save(sys.argv[1])
