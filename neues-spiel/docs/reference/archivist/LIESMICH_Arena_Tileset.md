# Arena-Tileset „Archiv“ für Boss 4 (Der Archivar)

Erzeugt am 25.11.2026 mit `archiv_tiles_generator.py` (Python + Pillow). Alles ist selbst gezeichnet, es wird kein Bild aus einem Asset-Pack verwendet. Farben und Umriss passen zum Tiny RPG Character Asset Pack.

## Format

- **Kachelgröße 16 × 16 px**, Atlas `archiv_tileset.png` mit 16 Spalten × 11 Zeilen (256 × 176 px).
- Pixel-Art: in Godot den Texture-Filter auf **Nearest** stellen.
- **Skalierung:** dieselbe wie bei den Bossen, damit Boden und Figuren gleich große Pixel haben. Bei ×5 (wie beim Seelenhirten) ist eine Kachel 80 Einheiten groß, ein Runenfeld (48 px = 3 × 3 Kacheln) 240 Einheiten. Das ist knapp eine Blink-Weite (250).
- Koordinaten unten als **(Spalte, Zeile)** im Atlas, 0-basiert, so wie Godot `atlas_coords` sie erwartet.
- `archiv_tileset_plan.json` enthält dieselbe Belegung zum Einlesen per Skript.

## Atlas-Belegung

| Zeile | Spalten | Inhalt |
|---|---|---|
| 0 | 0–3 | `boden`: 4 Varianten Steinplatte (zufällig mischen) |
| 0 | 4–5 | `boden_riss`: Platte mit Riss (selten einstreuen, ca. 10 %) |
| 0 | 6–7 | `boden_rune`: Platte mit matter Rune (sehr selten, ca. 3 %) |
| 0 | 8–11 | `abgrund`: 4 Varianten Leere |
| 0 | 12–15 | `abgrund_kante`: Abgrund **direkt unter** einer Bodenplatte, zeigt die Steindicke |
| 1 | 0–15 | `rand_0` bis `rand_15`: Bodenplatte mit ausgebrochenen Kanten, Spalte = Maske (siehe unten) |
| 2 | 0–7 | `bruch`: Platte bricht weg, 8 Bilder (siehe unten) |
| 2 | 8, 10, 12 | `regal_oben`: Bücherregal von vorn, obere Hälfte (3 Varianten) |
| 2 | 9, 11, 13 | `regal_unten`: dazu die untere Hälfte. Im Atlas liegt sie rechts neben ihrer oberen Hälfte, im Spiel gehört sie darunter |
| 2 | 14–15 | `regal_draufsicht`: Regal von oben, für senkrecht laufende Korridorwände |
| 3–6 | je 4 Spalten | `wand_0` bis `wand_15`: Energiewand, 4 Bilder Schimmern nebeneinander |
| 7–10 | je 4 Spalten | `wand_blink_0` bis `wand_blink_15`: **blinkbare** Wand (blau-weiß, gestrichelt) |

### Masken (Rand und Wände)

Eine Zahl von 0 bis 15 aus vier Bits:

| Bit | Wert | Bedeutung bei `rand_*` | Bedeutung bei `wand_*` |
|---|---|---|---|
| Nord | 1 | oben ist Abgrund | Wand geht nach oben weiter |
| Ost | 2 | rechts ist Abgrund | Wand geht nach rechts weiter |
| Süd | 4 | unten ist Abgrund | Wand geht nach unten weiter |
| West | 8 | links ist Abgrund | Wand geht nach links weiter |

Beispiel: Bodenplatte mit Abgrund oben und rechts → 1 + 2 = 3 → `rand_3` = (3, 1).
Wand, die nach links und rechts weiterläuft → 2 + 8 = 10 → `wand_10` ab (8, 5).

**Position im Atlas:**
- `rand_m` liegt bei (m, 1).
- `wand_m` beginnt bei ((m % 4) × 4, 3 + m ÷ 4), die vier Bilder folgen rechts daneben.
- `wand_blink_m` beginnt bei ((m % 4) × 4, 7 + m ÷ 4).

Wände mit Maske 5 (oben–unten) und 10 (links–rechts) sind gerade Stücke. Alle anderen haben in der Mitte einen Emitter-Stein.

### Welche Kachel wohin (Boden)

Für jede Zelle der Arena, die Boden ist:
1. Maske aus den vier Nachbarn bilden (Nachbar ist Abgrund → Bit setzen).
2. Maske 0 → eine der `boden`-Varianten (selten `boden_riss` oder `boden_rune`), sonst `rand_<Maske>`.

Für jede Zelle, die Abgrund ist:
- Ist die Zelle **darüber** Boden → `abgrund_kante`, sonst `abgrund`.

Das lässt sich als Godot-Terrain „Match Sides“ einrichten. Einfacher und leichter zu warten ist ein kleines Skript, das die Arena aus einem Boden-Raster (`Array[bool]`) setzt und beim Wegbrechen die betroffene Zelle **und ihre vier Nachbarn** neu berechnet.

## Animationen in Godot

- **Energiewände:** im TileSet für jede Wandkachel `animation_frames_count = 4`, `animation_columns = 4`, Dauer ca. 0,12 s je Bild. Die vier Bilder liegen schon nebeneinander.
- **Bruch** (Zeile 2, Spalten 0–7, auch einzeln als `Boden_Bruch.png`): 0 heil, 1–2 Risse, **3 Warnung (goldene Risse)**, 4–5 Platte zerfällt und fällt, 6 Krümel, 7 Abgrund. Am besten als `AnimatedSprite2D` über der Kachel abspielen und am Ende die Zelle auf Abgrund setzen. Bild 3 ist die Ansage für den Spieler, dort sollte die Warnzeit liegen.
- **Neu zusammensetzen** (Phase 2): dieselbe Animation rückwärts abspielen.

## Mechanik-Objekte (einzeilige Sheets, wie die Figuren)

| Datei | Bildgröße | Bilder | Verwendung |
|---|---|---|---|
| `Runenfeld_Ruhe.png` | 48 × 48 | 1 | Feld ist aus (matte Rune) |
| `Runenfeld_Leuchten.png` | 48 × 48 | 4 | Feld wird in der Folge gezeigt (Schleife oder einmal) |
| `Runenfeld_Explosion.png` | 48 × 48 | 7 | 1 Lichtblitz, 2–4 Lichtsäule + Ring, 5–6 Ausglühen, **7 verbrannt** (bleibt bis zum Ende der Folge liegen) |
| `Laterne_Aus.png` | 16 × 32 | 1 | Dunkelheit-Phase: Laterne ist aus |
| `Laterne_An.png` | 16 × 32 | 3 | Laterne brennt (flackert); Lichtkreis per `PointLight2D` dazu |
| `Kristall_Ruhe.png` | 16 × 32 | 4 | Kristall für „Zeichen merken“, Glanz wandert |
| `Kristall_Zerbrechen.png` | 16 × 32 | 5 | 1 Aufblitzen, 2 Risse, 3–5 Splitter fallen |
| `Zeichen.png` | 16 × 16 | 6 | Sonne, Mond, Auge, Schlüssel, Dreieck, Spirale. Über dem Kopf des Bosses und über den Kristallen |
| `Siegel_Aktiv.png` | 32 × 32 | 4 | Siegel in Zwischenphase 1, Runenpunkte drehen sich |
| `Siegel_Treffer.png` | 32 × 32 | 2 | weißes Aufblitzen bei jedem Treffer |
| `Siegel_Gebrochen.png` | 32 × 32 | 5 | 1–2 Risse, 3–5 Scherben fliegen auseinander |

Alle Effekte, die über das Bild hinausgehen (Lichtkreise, Partikel, Kamerawackeln), sollen wie beim Warlock in Godot entstehen.

## Lesbarkeit (wichtig für einen schweren Boss)

- **Hellgold = Gefahr.** Der Boden enthält nur mattes Gold (dunkles Braun-Orange). Helles Gold kommt nur bei Runenfeldern, Wänden und Bruch-Warnung vor.
- **Blau-weiß = passierbar per Blink.** Die normalen Energiewände sind gold, die blinkbaren blau-weiß und gestrichelt.
- Abgrund ist fast schwarz und hebt sich klar vom Boden ab.

## Neu erzeugen

`python archiv_tiles_generator.py <Ausgabeordner>` (braucht Python 3 mit `pillow` und `numpy`). Farben, Kachelgröße und Zeichen stehen oben im Skript.
