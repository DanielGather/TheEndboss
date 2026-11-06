# PRD – Rahmenkatalog: 18 neue Juwelier-Rahmen (Godot 4)

**Projekt:** TheEndboss – Godot 4.7 (GDScript)
**Bereich:** Juwelier / Rahmen mit Bonusfeldern – Inhalte
**Voraussetzung:** `PRD_Juwelier_Rahmen_Bonusfelder.md` ist umgesetzt (`FrameDef`, Form-Raster, `FrameBonusCalc`, Juwelier-Skill, Spiegeln, Validator). Dieses PRD fügt **nur Inhalte** hinzu plus zwei kleine Felder für die Sortierung im Juwelier-Screen. Bei Widersprüchen zu Regeln gilt das Juwelier-PRD, bei Werten dieses PRD.
**Stand:** 04.11.2026 · Version 1.0

---

## 1. Ziel

- 18 neue Rahmen als eigene `.tres`-Dateien, jeweils mit Form-Raster, Rezept und Bonuswerten.
- Die **Anzeigenamen sind genau so zu übernehmen**, wie sie in diesem PRD stehen (z. B. „Kristall“, „T-Stück“, „Schräge Doppelfassung“).
- Alle Rahmen starten mit **denselben Werten** (Abschnitt 2). Daniel passt sie danach einzeln in der jeweiligen `.tres` an. Deshalb bekommt **jeder Rahmen eigene Werte in seiner Datei**, keine gemeinsame Default-Resource, auf die sich alle beziehen.
- Der bestehende **Kupferne Keilrahmen** bleibt unverändert (20 Kupferbarren) und wird nur in die Gruppe „Groß“ einsortiert.

**Vor dem Start:** prüfen, wie `FrameDef`, Item-Einträge und Rezepte nach dem Juwelier-PRD tatsächlich umgesetzt sind (Dateiablage, Feldnamen, Material-ID der Kupferbarren). Die Namen hier sind Vorschläge, bestehende Konventionen gehen vor.

---

## 2. Einheitliche Startwerte (für alle 18 neuen Rahmen)

| Feld | Startwert | Hinweis |
|---|---|---|
| Materialkosten | **10 × Kupferbarren** | Material-ID an Projekt anpassen |
| Herstellzeit | keine | Herstellung sofort per Klick |
| Juwelier-XP | 15 | |
| Benötigtes Juwelier-Level | 1 | Verteilung auf Level später |
| `item_bonus` | **0.10** | +10 % auf alle Werte jedes Items, das komplett auf Bonusfeldern liegt |
| `complete_item_bonus` | **0.10** | weitere +10 %, wenn alle Bonusfelder belegt sind → **insgesamt +20 %** |
| `complete_modifiers` | leer | |
| `complete_effect_id` | leer | |
| `required_item_tags` | leer | gilt für jede Ausrüstung |
| Qualität | immer `normal` | wie im Juwelier-PRD |
| Darstellung | Kupfer-Farben aus dem Keilrahmen übernehmen | `frame_color`, `bonus_cell_color`, `complete_glow_color` |

Beispiel: Eisenhut (+10 Leben, Qualität normal) in einem vollen Rahmen → `10 × 1,0 × 1,20 = 12 Leben`.

---

## 3. Erweiterung `FrameDef` (nur Sortierung)

```gdscript
@export_group("Katalog")
## Gruppe im Juwelier-Screen: &"large" (Groß), &"small" (Klein), &"multi" (Mehrfach)
@export var catalog_group: StringName = &"large"
## Reihenfolge innerhalb der Gruppe (kleiner = weiter oben)
@export var sort_order: int = 0
```

- Der Juwelier-Screen zeigt die Rezepte gruppiert mit Zwischenüberschrift: **Groß**, **Klein**, **Mehrfach**. Innerhalb einer Gruppe nach `sort_order`.
- Gruppennamen für die Anzeige stehen in einer kleinen Resource oder im Juwelier-Screen-Skript als exportiertes Dictionary, nicht fest im Code verteilt.
- Keilrahmen: `catalog_group = &"large"`, `sort_order = 0`.

---

## 4. Rahmenkatalog

**Legende der Raster:** `X` = Rahmenfeld (belegt), `O` = Bonusfeld, `.` = leer. Die Raster sind maschinell geprüft: Jeder Rahmen ist geschlossen (kein Bonusfeld grenzt waagerecht oder senkrecht an `.` oder den Rand), die Rahmenfelder hängen zusammen (inkl. diagonal), und jede Form passt ins aktive Inventar (8 × 6).

Die Spalte **Beispiel-Füllung** ist eine geprüfte Belegung, die den Rahmen vollständig füllt (mit Drehen/Spiegeln). Sie dient als Testfall. Verwendete Item-Formen: Brust 2x3, Brust 2x2, Schuh (3 senkrecht + 1 seitlich), 1x2, 1x1.

### Übersicht

| # | Name | ID | Gruppe | Größe | Rahmenfelder | Bonusfelder |
|---|---|---|---|---|---|---|
| 1 | Kristall | `copper_crystal_frame` | Groß | 5 × 6 | 10 | 8 |
| 2 | Treppe | `copper_stairs_frame` | Groß | 6 × 6 | 12 | 10 |
| 3 | Blitz | `copper_lightning_frame` | Groß | 7 × 5 | 12 | 9 |
| 4 | Riegel | `copper_bar_frame` | Groß | 7 × 4 | 13 | 9 |
| 5 | Säulenrahmen | `copper_pillar_frame` | Groß | 7 × 4 | 14 | 9 |
| 6 | Fassung | `copper_setting_frame` | Klein | 3 × 3 | 4 | 1 |
| 7 | Schiene | `copper_rail_frame` | Klein | 4 × 3 | 6 | 2 |
| 8 | Winkel | `copper_angle_frame` | Klein | 4 × 4 | 7 | 3 |
| 9 | Achteck | `copper_octagon_frame` | Klein | 4 × 4 | 8 | 4 |
| 10 | Stiefel | `copper_boot_frame` | Klein | 4 × 5 | 9 | 4 |
| 11 | Stab | `copper_rod_frame` | Klein | 5 × 3 | 8 | 3 |
| 12 | T-Stück | `copper_tee_frame` | Klein | 5 × 4 | 8 | 4 |
| 13 | Zickzack | `copper_zigzag_frame` | Klein | 5 × 4 | 8 | 4 |
| 14 | Kreuz | `copper_cross_frame` | Klein | 5 × 5 | 8 | 5 |
| 15 | Doppelfassung | `copper_double_setting_frame` | Klein | 5 × 3 | 7 | 2 |
| 16 | Dreifachfassung | `copper_triple_setting_frame` | Mehrfach | 7 × 3 | 10 | 3 |
| 17 | Schräge Doppelfassung | `copper_diagonal_double_setting_frame` | Mehrfach | 4 × 4 | 6 | 2 |
| 18 | Brust und Ring | `copper_chest_and_ring_frame` | Mehrfach | 6 × 4 | 11 | 5 |


### Große Rahmen

#### 1. Kristall

- **ID:** `copper_crystal_frame` · **Datei:** `res://data/items/frames/copper_crystal_frame.tres`
- **Gruppe:** `&"large"` · **sort_order:** 1
- **Größe:** 5 × 6 Felder · **Rahmenfelder:** 10 · **Bonusfelder:** 8
- **Beispiel-Füllung:** Schuh + 1x2 + 2 × 1x1

```
..X..
.XOX.
XOOOX
XOOOX
.XOX.
..X..
```

#### 2. Treppe

- **ID:** `copper_stairs_frame` · **Datei:** `res://data/items/frames/copper_stairs_frame.tres`
- **Gruppe:** `&"large"` · **sort_order:** 2
- **Größe:** 6 × 6 Felder · **Rahmenfelder:** 12 · **Bonusfelder:** 10
- **Beispiel-Füllung:** Brust 2x2 + Schuh + 2 × 1x1

```
.XX...
XOOX..
XOOOX.
.XOOOX
..XOOX
...XX.
```

#### 3. Blitz

- **ID:** `copper_lightning_frame` · **Datei:** `res://data/items/frames/copper_lightning_frame.tres`
- **Gruppe:** `&"large"` · **sort_order:** 3
- **Größe:** 7 × 5 Felder · **Rahmenfelder:** 12 · **Bonusfelder:** 9
- **Beispiel-Füllung:** Schuh + 3 × 1x1 + 1x2

```
.XXX...
XOOOX..
.XOOOX.
..XOOOX
...XXX.
```

#### 4. Riegel

- **ID:** `copper_bar_frame` · **Datei:** `res://data/items/frames/copper_bar_frame.tres`
- **Gruppe:** `&"large"` · **sort_order:** 4
- **Größe:** 7 × 4 Felder · **Rahmenfelder:** 13 · **Bonusfelder:** 9
- **Beispiel-Füllung:** Brust 2x3 + 1x2 + 1x1

```
.XXXXX.
XOOOOOX
XOOOOX.
.XXXX..
```

#### 5. Säulenrahmen

- **ID:** `copper_pillar_frame` · **Datei:** `res://data/items/frames/copper_pillar_frame.tres`
- **Gruppe:** `&"large"` · **sort_order:** 5
- **Größe:** 7 × 4 Felder · **Rahmenfelder:** 14 · **Bonusfelder:** 9
- **Beispiel-Füllung:** 2 × Brust 2x2 + 1x1

```
.XX.XX.
XOOXOOX
XOOOOOX
.XXXXX.
```


### Kleine Rahmen

#### 6. Fassung

- **ID:** `copper_setting_frame` · **Datei:** `res://data/items/frames/copper_setting_frame.tres`
- **Gruppe:** `&"small"` · **sort_order:** 1
- **Größe:** 3 × 3 Felder · **Rahmenfelder:** 4 · **Bonusfelder:** 1
- **Beispiel-Füllung:** 1x1

```
.X.
XOX
.X.
```

#### 7. Schiene

- **ID:** `copper_rail_frame` · **Datei:** `res://data/items/frames/copper_rail_frame.tres`
- **Gruppe:** `&"small"` · **sort_order:** 2
- **Größe:** 4 × 3 Felder · **Rahmenfelder:** 6 · **Bonusfelder:** 2
- **Beispiel-Füllung:** 1x2

```
.XX.
XOOX
.XX.
```

#### 8. Winkel

- **ID:** `copper_angle_frame` · **Datei:** `res://data/items/frames/copper_angle_frame.tres`
- **Gruppe:** `&"small"` · **sort_order:** 3
- **Größe:** 4 × 4 Felder · **Rahmenfelder:** 7 · **Bonusfelder:** 3
- **Beispiel-Füllung:** 1x2 + 1x1

```
.X..
XOX.
XOOX
.XX.
```

#### 9. Achteck

- **ID:** `copper_octagon_frame` · **Datei:** `res://data/items/frames/copper_octagon_frame.tres`
- **Gruppe:** `&"small"` · **sort_order:** 4
- **Größe:** 4 × 4 Felder · **Rahmenfelder:** 8 · **Bonusfelder:** 4
- **Beispiel-Füllung:** Brust 2x2

```
.XX.
XOOX
XOOX
.XX.
```

#### 10. Stiefel

- **ID:** `copper_boot_frame` · **Datei:** `res://data/items/frames/copper_boot_frame.tres`
- **Gruppe:** `&"small"` · **sort_order:** 5
- **Größe:** 4 × 5 Felder · **Rahmenfelder:** 9 · **Bonusfelder:** 4
- **Beispiel-Füllung:** Schuh

```
.X..
XOX.
XOX.
XOOX
.XX.
```

#### 11. Stab

- **ID:** `copper_rod_frame` · **Datei:** `res://data/items/frames/copper_rod_frame.tres`
- **Gruppe:** `&"small"` · **sort_order:** 6
- **Größe:** 5 × 3 Felder · **Rahmenfelder:** 8 · **Bonusfelder:** 3
- **Beispiel-Füllung:** 1x2 + 1x1

```
.XXX.
XOOOX
.XXX.
```

#### 12. T-Stück

- **ID:** `copper_tee_frame` · **Datei:** `res://data/items/frames/copper_tee_frame.tres`
- **Gruppe:** `&"small"` · **sort_order:** 7
- **Größe:** 5 × 4 Felder · **Rahmenfelder:** 8 · **Bonusfelder:** 4
- **Beispiel-Füllung:** 1x2 + 2 × 1x1

```
.XXX.
XOOOX
.XOX.
..X..
```

#### 13. Zickzack

- **ID:** `copper_zigzag_frame` · **Datei:** `res://data/items/frames/copper_zigzag_frame.tres`
- **Gruppe:** `&"small"` · **sort_order:** 8
- **Größe:** 5 × 4 Felder · **Rahmenfelder:** 8 · **Bonusfelder:** 4
- **Beispiel-Füllung:** 2 × 1x2

```
.XX..
XOOX.
.XOOX
..XX.
```

#### 14. Kreuz

- **ID:** `copper_cross_frame` · **Datei:** `res://data/items/frames/copper_cross_frame.tres`
- **Gruppe:** `&"small"` · **sort_order:** 9
- **Größe:** 5 × 5 Felder · **Rahmenfelder:** 8 · **Bonusfelder:** 5
- **Beispiel-Füllung:** 1x2 + 3 × 1x1

```
..X..
.XOX.
XOOOX
.XOX.
..X..
```

#### 15. Doppelfassung

- **ID:** `copper_double_setting_frame` · **Datei:** `res://data/items/frames/copper_double_setting_frame.tres`
- **Gruppe:** `&"small"` · **sort_order:** 10
- **Größe:** 5 × 3 Felder · **Rahmenfelder:** 7 · **Bonusfelder:** 2
- **Beispiel-Füllung:** 2 × 1x1

```
.X.X.
XOXOX
.X.X.
```


### Mehrfachfassungen (mehrere getrennte Bonusfelder)

#### 16. Dreifachfassung

- **ID:** `copper_triple_setting_frame` · **Datei:** `res://data/items/frames/copper_triple_setting_frame.tres`
- **Gruppe:** `&"multi"` · **sort_order:** 1
- **Größe:** 7 × 3 Felder · **Rahmenfelder:** 10 · **Bonusfelder:** 3
- **Beispiel-Füllung:** 3 × 1x1

```
.X.X.X.
XOXOXOX
.X.X.X.
```

#### 17. Schräge Doppelfassung

- **ID:** `copper_diagonal_double_setting_frame` · **Datei:** `res://data/items/frames/copper_diagonal_double_setting_frame.tres`
- **Gruppe:** `&"multi"` · **sort_order:** 2
- **Größe:** 4 × 4 Felder · **Rahmenfelder:** 6 · **Bonusfelder:** 2
- **Beispiel-Füllung:** 2 × 1x1

```
.X..
XOX.
.XOX
..X.
```

#### 18. Brust und Ring

- **ID:** `copper_chest_and_ring_frame` · **Datei:** `res://data/items/frames/copper_chest_and_ring_frame.tres`
- **Gruppe:** `&"multi"` · **sort_order:** 3
- **Größe:** 6 × 4 Felder · **Rahmenfelder:** 11 · **Bonusfelder:** 5
- **Beispiel-Füllung:** Brust 2x2 + 1x1

```
.XX.X.
XOOXOX
XOOXX.
.XX...
```


**Hinweise zu einzelnen Rahmen**
- **Säulenrahmen:** Die Säule in der Mitte ist ein Rahmenfeld und gehört zur Form des Rahmen-Items. Sie hängt diagonal am oberen Rand.
- **Doppelfassung, Dreifachfassung, Schräge Doppelfassung, Brust und Ring:** Ein Rahmen mit mehreren getrennten Bonusflächen. „Voll“ heißt: **alle** `O`-Felder belegt. Das deckt die Regel aus dem Juwelier-PRD bereits ab. Der Validator darf deshalb **nicht** verlangen, dass die Bonusfelder zusammenhängen.
- **Brust und Ring:** In v1 zählt jede Belegung (auch vier 1x1-Items im großen Feld). Eine Pflicht-Belegung pro Bereich ist bewusst nicht vorgesehen.
- **Treppe** braucht die volle Inventarhöhe (6 Zeilen), **Blitz**, **Riegel** und **Säulenrahmen** 7 Spalten. Wird das Inventar kleiner, meldet der Validator das nicht – im Dev-Panel aber prüfen, ob jeder Rahmen in mindestens einer Ausrichtung ins aktive Inventar passt (Abschnitt 6).

---

## 5. Umsetzung

1. `FrameDef` um `catalog_group` und `sort_order` erweitern, Keilrahmen einsortieren.
2. 18 `.tres`-Dateien unter `res://data/items/frames/` anlegen, jeweils mit Item-Eintrag (Name, Beschreibung, Icon-Platzhalter), Rezept (Abschnitt 2), `FrameDef` mit Raster und Bonuswerten.
3. Beschreibungstexte: kurzer Platzhalter je Rahmen, z. B. „Ein Kupferrahmen mit X Bonusfeldern.“ (X automatisch aus dem Raster in der Anzeige, nicht im Text fest).
4. Icon: bis es Grafiken gibt, wird das Icon aus dem Raster gezeichnet (kleine Vorschau wie auf der Rezeptkarte, `frame_pattern_preview.tscn` wiederverwenden).
5. Juwelier-Screen: Gruppierung nach `catalog_group`.

Kein neuer Logik-Code nötig. Alles andere (Platzieren, Drehen, Spiegeln, Bonus, Leuchten) kommt aus dem Juwelier-PRD.

---

## 6. Dev-Werkzeuge

- Bestehender Button „Rahmen ins Lager legen“ listet alle 19 Rahmen gruppiert.
- Neuer Button **„Alle Rahmen prüfen“**: Für jeden Rahmen in der Konsole Name, Rahmen-/Bonusfelder und ob er in mindestens einer Ausrichtung (4 Drehungen × gespiegelt/nicht gespiegelt) ins aktive Inventar passt.

---

## 7. Tests (GUT bzw. vorhandenes Framework, headless)

- Für jeden der 18 Rahmen: Parser liefert die Anzahl Rahmen- und Bonusfelder aus der Übersichtstabelle.
- Für jeden der 18 Rahmen: Validator meldet keine Warnung.
- Für jeden der 18 Rahmen: Die Beispiel-Füllung lässt sich legen und ergibt `complete = true`, alle Items darin Faktor 1,20. Ein Item weniger → `complete = false`, Faktor 1,10.
- Alle 18 Rahmen haben Kosten 10 Kupferbarren, 15 XP, Level 1, `item_bonus` 0.10, `complete_item_bonus` 0.10.
- Keilrahmen unverändert (20 Kupferbarren).
- Doppelfassung: nur eine Fassung belegt → nicht voll; beide belegt → voll.

---

## 8. Akzeptanzkriterien

1. Im Juwelier-Screen stehen alle 18 neuen Rahmen plus Keilrahmen, gruppiert nach Groß / Klein / Mehrfach, mit genau den Namen aus diesem PRD.
2. Jeder der 18 neuen Rahmen kostet 10 Kupferbarren (Keilrahmen weiter 20), gibt 15 XP, braucht Level 1 und wird sofort hergestellt.
3. Jeder Rahmen lässt sich im aktiven Inventar ablegen, drehen und spiegeln; Form und Bonusfelder entsprechen dem Raster.
4. Jedes Item komplett im Rahmen bekommt +10 %, bei vollem Rahmen +20 %.
5. Jede Beispiel-Füllung aus Abschnitt 4 füllt ihren Rahmen vollständig.
6. Jeder Wert ist pro Rahmen in seiner eigenen `.tres` änderbar, ohne andere Rahmen zu beeinflussen.
7. Projekt startet ohne Fehler/neue Warnungen, alle Tests laufen headless grün.

---

## 9. Offene Punkte / später

- Kosten, XP, Level und Boni pro Rahmen nach und nach anpassen (Daniel)
- Verteilung der Rahmen auf Juwelier-Level
- Höhere Materialstufen (Eisen, Stahl …) der Formen und Spezialeffekte
- Eigene Icons/Sprites je Rahmen
- Pflicht-Belegung pro Bereich (z. B. bei „Brust und Ring“), falls gewünscht
