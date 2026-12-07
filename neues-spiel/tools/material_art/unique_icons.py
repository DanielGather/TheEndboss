"""Zeichnet die Bilder der zwei Unikate (Item-Umbau Teil 3, Etappen 4 und 5).

Im Stil der Ausrüstungs-Bilder (assets/items/equipment): flache Cartoon-Formen mit dunkler Kontur,
Licht von oben links, 88 px je Rasterfeld. Gezeichnet in vierfacher Größe und verkleinert, damit
die Kanten weich werden. Ohne fremde Vorlagen.

    Splitterhandschuhe (Deathknight, Eis)  unique_splinter_gloves.png  176x176 (2x2)
    Glutträger (Warlock, Glut)             unique_ember_bearer.png     264x88  (3x1)

    python tools/material_art/unique_icons.py assets/items/equipment
"""
import os
import sys

from PIL import Image, ImageDraw, ImageFilter

S = 4
OUTLINE = (24, 22, 34, 255)
LINE = 4 * S


def canvas(w, h):
    return Image.new('RGBA', (w * S, h * S), (0, 0, 0, 0))


def finish(im, w, h, path):
    im.resize((w, h), Image.LANCZOS).save(path)


def scaled(points):
    return [(x * S, y * S) for x, y in points]


def poly(draw, points, fill):
    draw.polygon(scaled(points), fill=fill, outline=OUTLINE, width=LINE)


def ellipse(draw, box, fill, width=LINE):
    x0, y0, x1, y1 = box
    draw.ellipse((x0 * S, y0 * S, x1 * S, y1 * S), fill=fill, outline=OUTLINE, width=width)


def rounded(draw, box, radius, fill):
    x0, y0, x1, y1 = box
    draw.rounded_rectangle(
        (x0 * S, y0 * S, x1 * S, y1 * S), radius * S, fill=fill, outline=OUTLINE, width=LINE
    )


def glow(im, shape_draw, color, blur):
    """Ein weicher Schein hinter der Form, wie Licht eines Kerns."""
    layer = Image.new('RGBA', im.size, (0, 0, 0, 0))
    shape_draw(ImageDraw.Draw(layer), color)
    layer = layer.filter(ImageFilter.GaussianBlur(blur * S))
    return Image.alpha_composite(layer, im)


def splinter_gloves(path):
    """Ein Panzerhandschuh aus Eis: hellblaue Finger, Eissplitter auf dem Rücken, kalter Kern."""
    w = h = 176
    im = canvas(w, h)
    d = ImageDraw.Draw(im)
    ice_dark = (58, 104, 140, 255)
    ice_mid = (112, 178, 220, 255)
    ice_light = (196, 238, 255, 255)
    # Finger
    for x0, top in ((42, 24), (68, 14), (94, 16), (120, 30)):
        rounded(d, (x0, top, x0 + 24, 90), 11, ice_mid)
        d.rectangle(((x0 + 6) * S, (top + 8) * S, (x0 + 10) * S, 70 * S), fill=ice_light)
    # Daumen
    poly(d, [(124, 104), (150, 70), (164, 80), (146, 122)], ice_mid)
    # Handrücken
    rounded(d, (36, 76, 140, 134), 12, ice_mid)
    d.rectangle((44 * S, 84 * S, 132 * S, 92 * S), fill=ice_light)
    # Stulpe
    rounded(d, (30, 128, 146, 164), 8, ice_dark)
    d.rectangle((38 * S, 138 * S, 138 * S, 142 * S), fill=(255, 140, 60, 255))
    # Eissplitter auf dem Handrücken
    for x, tip in ((50, 54), (72, 46), (96, 46), (120, 54)):
        poly(d, [(x - 7, 84), (x, tip), (x + 7, 84)], ice_light)

    im = glow(im, lambda dr, c: dr.ellipse((64 * S, 88 * S, 112 * S, 132 * S), fill=c),
              (140, 230, 255, 190), 7)
    d = ImageDraw.Draw(im)
    poly(d, [(88, 96), (100, 110), (88, 124), (76, 110)], (220, 250, 255, 255))
    d.polygon(scaled([(88, 101), (95, 110), (88, 112), (82, 108)]), fill=(255, 255, 255, 255))
    finish(im, w, h, path)


def ember_bearer(path):
    """Zwei Schulterstücke aus dunklem Stahl mit glühenden Rissen und kleinen Flammen."""
    w, h = 264, 88
    im = canvas(w, h)
    steel_dark = (70, 34, 30, 255)
    steel_mid = (118, 52, 40, 255)
    ember = (255, 120, 40, 255)
    hot = (255, 214, 120, 255)

    def flames(draw, color):
        for cx in (52, 212):
            for dx, top in ((-18, 4), (0, -2), (18, 6)):
                draw.polygon(
                    scaled([(cx + dx - 9, 32), (cx + dx, top), (cx + dx + 9, 32)]), fill=color
                )

    d = ImageDraw.Draw(im)
    # Steg
    rounded(d, (92, 46, 172, 58), 4, (60, 44, 40, 255))
    # Schulterschalen: zwei Platten übereinander, die untere dunkler
    for cx in (52, 212):
        rounded(d, (cx - 40, 50, cx + 40, 82), 14, steel_dark)
        ellipse(d, (cx - 46, 26, cx + 46, 74), steel_mid)
        d.arc(
            ((cx - 36) * S, 32 * S, (cx + 30) * S, 66 * S), 200, 290,
            fill=(170, 92, 70, 255), width=3 * S,
        )
        # glühende Risse
        d.line(scaled([(cx - 20, 44), (cx - 6, 52), (cx - 12, 64)]), fill=ember, width=3 * S)
        d.line(scaled([(cx + 18, 42), (cx + 6, 54), (cx + 14, 66)]), fill=ember, width=3 * S)
        d.line(scaled([(cx - 6, 52), (cx + 6, 54)]), fill=hot, width=2 * S)
    im = glow(im, flames, (255, 110, 30, 200), 4)
    d = ImageDraw.Draw(im)
    for cx in (52, 212):
        for dx, top in ((-18, 8), (0, 2), (18, 10)):
            poly(d, [(cx + dx - 8, 32), (cx + dx, top), (cx + dx + 8, 32)], ember)
            d.polygon(
                scaled([(cx + dx - 3, 30), (cx + dx, top + 10), (cx + dx + 3, 30)]), fill=hot
            )
    # Kern im Steg
    im = glow(im, lambda dr, c: dr.ellipse((116 * S, 36 * S, 148 * S, 68 * S), fill=c),
              (255, 140, 40, 210), 5)
    d = ImageDraw.Draw(im)
    ellipse(d, (121, 41, 143, 63), ember)
    d.ellipse((127 * S, 46 * S, 135 * S, 54 * S), fill=hot)
    finish(im, w, h, path)


def main():
    out_dir = sys.argv[1] if len(sys.argv) > 1 else 'assets/items/equipment'
    splinter_gloves(os.path.join(out_dir, 'unique_splinter_gloves.png'))
    ember_bearer(os.path.join(out_dir, 'unique_ember_bearer.png'))


if __name__ == '__main__':
    main()
