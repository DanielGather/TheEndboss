"""Kartenbilder für Blitz- und Frost-Formen und Wegmarken, prozedural erzeugt (PRD Karten, Builds und
Entwicklungen, Etappe A8).

Aufruf:  python tools/card_art/generate_card_art.py [Zielordner]
Standard-Ziel: assets/upgrade_cards

Erzeugt im Hochformat 1024 x 1536 px wie die vorhandenen Kartenbilder (`nebelrahmen_blau.png`):
leuchtende Linien auf dunklem Grund. Die Karte dunkelt
das Bild im Spiel noch ab; Name und Text stehen oben, deshalb bleibt das obere Drittel dunkel und
alles Helle liegt darunter (`DungeonUiConfig`, Gruppe „Level-up“).

- donnerwelle.png, statikfeld.png, gewitterwolke.png: die Blitz-Formen (Welle, Mantel, Schauer).
- eiswelle.png, eismantel.png, hagelsturm.png: die Frost-Formen (Welle, Mantel, Schauer, Etappe B3).
- wegmarke_pfad.png, wegmarke_schluesselstein.png, wegmarke_pakt.png: je Art der Wegmarke.

Technik: Linien werden weiß auf eine Graustufen-Ebene gezeichnet, mehrfach unterschiedlich weich
gezeichnet (Gauß) und gewichtet addiert, dann eingefärbt und auf den Grund addiert; am Ende eine
weiche Belichtung (1 - e^-x). Alles deterministisch (feste Seeds).
"""
import math
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

OUT = sys.argv[1] if len(sys.argv) > 1 else os.path.join("assets", "upgrade_cards")
os.makedirs(OUT, exist_ok=True)

W = 1024
H = 1536
## Weichzeichner-Radien und Gewichte des Leuchtens (innen scharf, außen weit).
GLOW = [(1.5, 1.2), (6.0, 1.0), (18.0, 0.9), (55.0, 0.8)]


def rgb(r, g, b):
    return np.array([r, g, b], dtype=np.float32)


def blank():
    return Image.new("L", (W, H), 0)


def glow(mask_image, color, core=0.6, strength=1.0):
    """Leuchten einer weißen Zeichnung: eingefärbt, der Kern zum Weiß hin."""
    total = np.zeros((H, W), dtype=np.float32)
    for radius, weight in GLOW:
        layer = mask_image.filter(ImageFilter.GaussianBlur(radius))
        total += np.asarray(layer, dtype=np.float32) / 255.0 * weight
    sharp = np.asarray(mask_image.filter(ImageFilter.GaussianBlur(1.0)), dtype=np.float32) / 255.0
    tint = total[..., None] * color[None, None, :]
    white = sharp[..., None] * core * np.ones(3, dtype=np.float32)[None, None, :]
    return (tint + white) * strength


def nebula(rng, color, scale=0.7, blur=70.0):
    """Weicher, wolkiger Grund in der Farbe."""
    noise = Image.fromarray((rng.random((H // 8, W // 8)) * 255).astype(np.uint8))
    noise = noise.resize((W, H), Image.BICUBIC).filter(ImageFilter.GaussianBlur(blur))
    field = np.asarray(noise, dtype=np.float32) / 255.0
    field = np.clip((field - 0.35) * 2.2, 0.0, 1.0) ** 2
    return field[..., None] * color[None, None, :] * scale


def vignette(strength=0.65):
    ys, xs = np.mgrid[0:H, 0:W].astype(np.float32)
    dx = (xs - W / 2) / (W / 2)
    dy = (ys - H / 2) / (H / 2)
    dist = np.sqrt(dx * dx + dy * dy)
    return np.clip(1.0 - strength * np.clip(dist - 0.35, 0.0, 1.0), 0.0, 1.0)[..., None]


def calm_top(amount=0.55):
    """Dunkelt das obere Drittel ab, wo auf der Karte Name, Stärke und Beschreibung stehen."""
    ys = np.arange(H, dtype=np.float32)[:, None] / H
    fade = np.clip((0.45 - ys) / 0.25, 0.0, 1.0)
    fade = fade * fade * (3.0 - 2.0 * fade)
    return (1.0 - amount * fade)[..., None] * np.ones((1, W, 1), dtype=np.float32)


def save(canvas, name):
    toned = 1.0 - np.exp(-canvas * 1.4)
    pixels = (np.clip(toned, 0.0, 1.0) * 255).astype(np.uint8)
    Image.fromarray(pixels).save(os.path.join(OUT, name), optimize=True)
    print("geschrieben:", name)


def base(rng, color, dark):
    canvas = np.ones((H, W, 3), dtype=np.float32) * dark[None, None, :]
    canvas += nebula(rng, color)
    return canvas


def sparks(rng, draw, count, area=(0, 0, W, H), size=(1.5, 4.0)):
    for _ in range(count):
        x = rng.uniform(area[0], area[2])
        y = rng.uniform(area[1], area[3])
        r = rng.uniform(*size)
        draw.ellipse((x - r, y - r, x + r, y + r), fill=int(rng.uniform(120, 255)))


# --- Blitze ---------------------------------------------------------------------------------


def bolt_points(rng, start, end, roughness=0.22, depth=7):
    """Mittelpunkt-Verschiebung: ein gezackter Weg von start nach end."""
    points = [np.array(start, dtype=np.float32), np.array(end, dtype=np.float32)]
    offset = roughness * float(np.linalg.norm(points[1] - points[0]))
    for _ in range(depth):
        refined = [points[0]]
        for a, b in zip(points[:-1], points[1:]):
            middle = (a + b) / 2.0
            direction = b - a
            normal = np.array([-direction[1], direction[0]], dtype=np.float32)
            length = float(np.linalg.norm(normal)) or 1.0
            middle += normal / length * rng.uniform(-offset, offset)
            refined += [middle, b]
        points = refined
        offset *= 0.55
    return points


def draw_bolt(rng, draw, start, end, width=4, branches=3, roughness=0.22, fill=255):
    points = bolt_points(rng, start, end, roughness)
    draw.line([tuple(p) for p in points], fill=fill, width=width, joint="curve")
    for _ in range(branches):
        index = int(rng.integers(len(points) // 5, len(points) * 4 // 5))
        origin = points[index]
        direction = np.array(end, dtype=np.float32) - np.array(start, dtype=np.float32)
        angle = math.atan2(direction[1], direction[0]) + rng.choice([-1, 1]) * rng.uniform(0.4, 1.0)
        reach = float(np.linalg.norm(direction)) * rng.uniform(0.15, 0.35)
        tip = origin + np.array([math.cos(angle), math.sin(angle)], dtype=np.float32) * reach
        twig = bolt_points(rng, origin, tip, roughness * 1.3, depth=5)
        draw.line([tuple(p) for p in twig], fill=int(fill * 0.7), width=max(1, width - 2))


LIGHTNING = rgb(0.35, 0.45, 1.0)
LIGHTNING_SOFT = rgb(0.45, 0.3, 0.95)
LIGHTNING_DARK = rgb(0.012, 0.016, 0.05)


def thunder_wave():
    """Donnerwelle: gezackte Blitzfronten, die sich wie eine Welle von unten nach oben wölben."""
    rng = np.random.default_rng(301)
    canvas = base(rng, LIGHTNING_SOFT, LIGHTNING_DARK)
    lines = blank()
    draw = ImageDraw.Draw(lines)
    for index, center_y in enumerate([760, 1010, 1260, 1440]):
        bow = 160
        left = (-60, center_y + bow * 0.2)
        mid_left = (W * 0.3, center_y - bow * 0.35)
        mid_right = (W * 0.7, center_y - bow * 0.35)
        right = (W + 60, center_y + bow * 0.2)
        width = 5 if index % 2 == 0 else 3
        for a, b in [(left, mid_left), (mid_left, mid_right), (mid_right, right)]:
            draw_bolt(rng, draw, a, b, width=width, branches=2, roughness=0.12)
    sparks(rng, draw, 140, (0, 0, W, H))
    canvas += glow(lines, LIGHTNING, core=0.7)
    save(canvas * calm_top() * vignette(), "donnerwelle.png")


def static_field():
    """Statikfeld: ein knisternder Ring aus kurzen Bögen um die Mitte."""
    rng = np.random.default_rng(302)
    canvas = base(rng, LIGHTNING_SOFT, LIGHTNING_DARK)
    lines = blank()
    draw = ImageDraw.Draw(lines)
    center = np.array([W / 2, H * 0.71], dtype=np.float32)
    for ring, radius in enumerate([330.0, 360.0]):
        steps = 26
        for step in range(steps):
            a0 = (step + rng.uniform(0.0, 0.3)) / steps * math.tau
            a1 = a0 + math.tau / steps * rng.uniform(0.7, 1.2)
            stretch = 1.25
            p0 = center + np.array([math.cos(a0) * radius, math.sin(a0) * radius * stretch])
            p1 = center + np.array([math.cos(a1) * radius, math.sin(a1) * radius * stretch])
            draw_bolt(rng, draw, p0, p1, width=4 - ring, branches=1, roughness=0.35)
    for _ in range(18):
        angle = rng.uniform(0.0, math.tau)
        inner = center + np.array([math.cos(angle) * 220, math.sin(angle) * 220 * 1.25])
        outer = center + np.array([math.cos(angle) * 410, math.sin(angle) * 410 * 1.25])
        draw_bolt(rng, draw, inner, outer, width=2, branches=1, roughness=0.3, fill=170)
    sparks(rng, draw, 160)
    canvas += glow(lines, LIGHTNING, core=0.65)
    save(canvas * calm_top(0.45) * vignette(), "statikfeld.png")


def storm_cloud():
    """Gewitterwolke: eine dunkle, von innen erhellte Wolke, Blitze schlagen nach unten."""
    rng = np.random.default_rng(303)
    canvas = base(rng, LIGHTNING_SOFT, LIGHTNING_DARK)
    cloud = blank()
    cloud_draw = ImageDraw.Draw(cloud)
    for _ in range(70):
        x = rng.uniform(-80, W + 80)
        y = rng.uniform(560, 760) + 0.0004 * (x - W / 2) ** 2
        r = rng.uniform(70, 160)
        cloud_draw.ellipse((x - r, y - r * 0.7, x + r, y + r * 0.7), fill=int(rng.uniform(60, 140)))
    cloud = cloud.filter(ImageFilter.GaussianBlur(28))
    cloud_field = np.asarray(cloud, dtype=np.float32)[..., None] / 255.0
    canvas += cloud_field * rgb(0.16, 0.14, 0.32) * 1.2
    lines = blank()
    draw = ImageDraw.Draw(lines)
    for start_x, end_x, end_y in [(200, 120, 1500), (520, 610, 1520), (830, 930, 1440)]:
        draw_bolt(rng, draw, (start_x, 720), (end_x, end_y), width=5, branches=4, roughness=0.2)
    for _ in range(10):
        x = rng.uniform(60, W - 60)
        draw_bolt(rng, draw, (x, 650), (x + rng.uniform(-160, 160), 800), width=2, branches=1)
    sparks(rng, draw, 90, (0, 900, W, H))
    canvas += glow(lines, LIGHTNING, core=0.75)
    canvas += glow(cloud.point(lambda v: int(v * 0.6)), LIGHTNING_SOFT, core=0.0, strength=0.5)
    save(canvas * calm_top(0.4) * vignette(), "gewitterwolke.png")


# --- Eis ------------------------------------------------------------------------------------

FROST = rgb(0.45, 0.8, 1.0)
FROST_SOFT = rgb(0.25, 0.5, 0.85)
FROST_DARK = rgb(0.01, 0.022, 0.045)


def ice_spike(draw, base_point, angle, length, width, fill=255):
    """Eine Eiszacke als spitzes Dreieck mit heller Mittelkante."""
    along = np.array([math.cos(angle), math.sin(angle)], dtype=np.float32)
    across = np.array([-along[1], along[0]], dtype=np.float32) * width / 2.0
    base_point = np.array(base_point, dtype=np.float32)
    tip = base_point + along * length
    draw.polygon([tuple(base_point - across), tuple(tip), tuple(base_point + across)],
                 fill=int(fill * 0.55))
    draw.line([tuple(base_point), tuple(tip)], fill=fill, width=max(1, int(width * 0.18)))


def snowflake(draw, center, radius, fill=255, width=3):
    """Ein sechsstrahliger Eiskristall mit kleinen Seitenästen."""
    cx, cy = center
    for arm in range(6):
        angle = math.tau * arm / 6
        tip = (cx + math.cos(angle) * radius, cy + math.sin(angle) * radius)
        draw.line([(cx, cy), tip], fill=fill, width=width)
        for share in (0.45, 0.7):
            mx = cx + math.cos(angle) * radius * share
            my = cy + math.sin(angle) * radius * share
            for side in (-1, 1):
                twig = angle + side * 0.75
                draw.line([(mx, my), (mx + math.cos(twig) * radius * 0.25,
                                      my + math.sin(twig) * radius * 0.25)],
                          fill=int(fill * 0.8), width=max(1, width - 1))


def ice_wave():
    """Eiswelle: Bögen aus Eiszacken, die sich wie eine Welle von unten nach oben wölben."""
    rng = np.random.default_rng(311)
    canvas = base(rng, FROST_SOFT, FROST_DARK)
    lines = blank()
    draw = ImageDraw.Draw(lines)
    for index, center_y in enumerate([780, 1030, 1280, 1460]):
        count = 22
        for step in range(count + 1):
            x = -40 + (W + 80) * step / count
            bow = 150 * (1.0 - ((x - W / 2) / (W / 2)) ** 2)
            y = center_y - bow * 0.5
            length = rng.uniform(50, 110) * (1.0 if index % 2 == 0 else 0.7)
            ice_spike(draw, (x, y), -math.pi / 2 + rng.uniform(-0.35, 0.35), length,
                      rng.uniform(16, 26))
    sparks(rng, draw, 150)
    canvas += glow(lines, FROST, core=0.7)
    save(canvas * calm_top() * vignette(), "eiswelle.png")


def ice_cloak():
    """Eismantel: ein Kranz aus Eiszacken um die Mitte, Kristalle und Reif darin."""
    rng = np.random.default_rng(312)
    canvas = base(rng, FROST_SOFT, FROST_DARK)
    lines = blank()
    draw = ImageDraw.Draw(lines)
    center = np.array([W / 2, H * 0.71], dtype=np.float32)
    for ring, radius in enumerate([330.0, 300.0]):
        steps = 30
        for step in range(steps):
            angle = (step + 0.5 * ring) / steps * math.tau
            base_point = center + np.array([math.cos(angle) * radius,
                                            math.sin(angle) * radius * 1.25])
            length = rng.uniform(60, 120) if ring == 0 else rng.uniform(30, 60)
            ice_spike(draw, base_point, angle, length, rng.uniform(18, 28))
    for _ in range(7):
        angle = rng.uniform(0.0, math.tau)
        reach = rng.uniform(40, 220)
        at = center + np.array([math.cos(angle) * reach, math.sin(angle) * reach * 1.25])
        snowflake(draw, tuple(at), rng.uniform(22, 48), fill=200, width=3)
    sparks(rng, draw, 180)
    canvas += glow(lines, FROST, core=0.65)
    save(canvas * calm_top(0.45) * vignette(), "eismantel.png")


def hail_storm():
    """Hagelsturm: eine kalte Wolke, aus der Hagelbrocken schräg herabstürzen und zerspringen."""
    rng = np.random.default_rng(313)
    canvas = base(rng, FROST_SOFT, FROST_DARK)
    cloud = blank()
    cloud_draw = ImageDraw.Draw(cloud)
    for _ in range(70):
        x = rng.uniform(-80, W + 80)
        y = rng.uniform(560, 760) + 0.0004 * (x - W / 2) ** 2
        r = rng.uniform(70, 160)
        cloud_draw.ellipse((x - r, y - r * 0.7, x + r, y + r * 0.7), fill=int(rng.uniform(60, 140)))
    cloud = cloud.filter(ImageFilter.GaussianBlur(28))
    canvas += np.asarray(cloud, dtype=np.float32)[..., None] / 255.0 * rgb(0.14, 0.22, 0.32) * 1.2
    lines = blank()
    draw = ImageDraw.Draw(lines)
    fall = np.array([-0.35, 1.0], dtype=np.float32)
    fall /= np.linalg.norm(fall)
    for _ in range(26):
        at = np.array([rng.uniform(40, W + 120), rng.uniform(820, 1480)], dtype=np.float32)
        size = rng.uniform(10, 26)
        tail = at - fall * size * rng.uniform(5, 9)
        draw.line([tuple(tail), tuple(at)], fill=110, width=max(2, int(size * 0.35)))
        corners = []
        for corner in range(6):
            angle = corner / 6 * math.tau + rng.uniform(-0.2, 0.2)
            reach = size * rng.uniform(0.75, 1.0)
            corners.append((at[0] + math.cos(angle) * reach, at[1] + math.sin(angle) * reach))
        draw.polygon(corners, fill=235)
    for impact_x in (240, 700):
        impact = (impact_x, 1470)
        for shard in range(9):
            angle = -math.pi + shard / 8 * math.pi + rng.uniform(-0.15, 0.15)
            ice_spike(draw, impact, angle, rng.uniform(40, 80), 12, fill=210)
    sparks(rng, draw, 90, (0, 900, W, H))
    canvas += glow(lines, FROST, core=0.75)
    canvas += glow(cloud.point(lambda v: int(v * 0.6)), FROST_SOFT, core=0.0, strength=0.5)
    save(canvas * calm_top(0.4) * vignette(), "hagelsturm.png")


# --- Wegmarken -------------------------------------------------------------------------------

GOLD = rgb(1.0, 0.68, 0.22)
GOLD_DARK = rgb(0.035, 0.022, 0.01)
TEAL = rgb(0.25, 0.85, 0.8)
CRIMSON = rgb(1.0, 0.18, 0.2)
CRIMSON_DARK = rgb(0.04, 0.008, 0.012)


def bezier(points, steps=200):
    p = [np.array(point, dtype=np.float32) for point in points]
    curve: list = []
    for i in range(steps + 1):
        t = i / steps
        curve.append(
            tuple(
                (1 - t) ** 3 * p[0]
                + 3 * (1 - t) ** 2 * t * p[1]
                + 3 * (1 - t) * t**2 * p[2]
                + t**3 * p[3]
            )
        )
    return curve


def waypoint_path():
    """Pfad: ein leuchtender Weg, der sich von unten in die Ferne windet, mit Wegsteinen."""
    rng = np.random.default_rng(401)
    canvas = base(rng, GOLD, GOLD_DARK)
    lines = blank()
    draw = ImageDraw.Draw(lines)
    curve = bezier([(W * 0.62, H + 40), (W * 0.05, H * 0.72), (W * 0.95, H * 0.38), (W * 0.45, 60)])
    for i in range(len(curve) - 1):
        t = i / len(curve)
        width = int(4 + 26 * (1 - t))
        draw.line([curve[i], curve[i + 1]], fill=int(110 + 100 * (1 - t)), width=width)
    for i in range(0, len(curve), 22):
        x, y = curve[i]
        size = 6 + 12 * (1 - i / len(curve))
        draw.regular_polygon((float(x), float(y), float(size)), 4, rotation=45, fill=255)
    sparks(rng, draw, 220, size=(1.0, 3.0))
    canvas += glow(lines, GOLD, core=0.45, strength=0.85)
    save(canvas * calm_top(0.5) * vignette(), "wegmarke_pfad.png")


def waypoint_keystone():
    """Schlüsselstein: ein Bogen aus Steinen, oben der leuchtende Schlussstein mit Strahlen."""
    rng = np.random.default_rng(402)
    canvas = base(rng, TEAL, rgb(0.01, 0.025, 0.03))
    lines = blank()
    draw = ImageDraw.Draw(lines)
    center = (W / 2, H * 0.92)
    radius_outer, radius_inner = 420.0, 345.0
    stones = 11
    for i in range(stones):
        a0 = math.pi + i / stones * math.pi + 0.02
        a1 = math.pi + (i + 1) / stones * math.pi - 0.02
        quad = [
            (center[0] + math.cos(a0) * radius_inner, center[1] + math.sin(a0) * radius_inner),
            (center[0] + math.cos(a0) * radius_outer, center[1] + math.sin(a0) * radius_outer),
            (center[0] + math.cos(a1) * radius_outer, center[1] + math.sin(a1) * radius_outer),
            (center[0] + math.cos(a1) * radius_inner, center[1] + math.sin(a1) * radius_inner),
        ]
        keystone = i == stones // 2
        draw.polygon(quad, outline=255 if keystone else 150, width=6 if keystone else 3)
        if keystone:
            draw.polygon(quad, fill=150)
    for side in (-1, 1):
        x = center[0] + side * (radius_inner + radius_outer) / 2
        draw.line([(x, center[1]), (x, H + 20)], fill=120, width=40)
    top = (center[0], center[1] - radius_outer + 20)
    rays = blank()
    ray_draw = ImageDraw.Draw(rays)
    for i in range(24):
        angle = i / 24 * math.tau
        ray_draw.line(
            [top, (top[0] + math.cos(angle) * 700, top[1] + math.sin(angle) * 700)],
            fill=70,
            width=6,
        )
    sparks(rng, draw, 160, size=(1.0, 3.0))
    canvas += glow(rays, TEAL, core=0.0, strength=0.5)
    canvas += glow(lines, TEAL, core=0.5, strength=0.8)
    save(canvas * calm_top(0.6) * vignette(), "wegmarke_schluesselstein.png")


def waypoint_pact():
    """Pakt: ein blutroter Siegelkreis mit siebenzackigem Stern und Zeichen, Glut steigt auf."""
    rng = np.random.default_rng(403)
    canvas = base(rng, CRIMSON, CRIMSON_DARK)
    lines = blank()
    draw = ImageDraw.Draw(lines)
    cx, cy = W / 2, H * 0.66
    for radius, width in [(400, 6), (365, 3), (200, 3)]:
        draw.ellipse((cx - radius, cy - radius, cx + radius, cy + radius), outline=255, width=width)
    star = [
        (
            cx + math.cos(-math.pi / 2 + k * 3 * math.tau / 7) * 365,
            cy + math.sin(-math.pi / 2 + k * 3 * math.tau / 7) * 365,
        )
        for k in range(8)
    ]
    draw.line(star, fill=200, width=4)
    for k in range(24):
        angle = k / 24 * math.tau
        x = cx + math.cos(angle) * 383
        y = cy + math.sin(angle) * 383
        size = 9
        if k % 2 == 0:
            draw.line([(x - size, y - size), (x + size, y + size)], fill=230, width=3)
            draw.line([(x - size, y + size), (x + size, y - size)], fill=230, width=3)
        else:
            draw.ellipse((x - 5, y - 5, x + 5, y + 5), fill=230)
    embers = blank()
    ember_draw = ImageDraw.Draw(embers)
    sparks(rng, ember_draw, 260, (0, H * 0.35, W, H), size=(1.0, 3.5))
    canvas += glow(lines, CRIMSON, core=0.4, strength=0.85)
    canvas += glow(embers, rgb(1.0, 0.45, 0.15), core=0.5, strength=0.8)
    save(canvas * calm_top(0.5) * vignette(), "wegmarke_pakt.png")


if __name__ == "__main__":
    thunder_wave()
    static_field()
    storm_cloud()
    ice_wave()
    ice_cloak()
    hail_storm()
    waypoint_path()
    waypoint_keystone()
    waypoint_pact()
