# PRD – Juwelier: Rahmen mit Bonusfeldern im aktiven Inventar (Godot 4)

**Projekt:** TheEndboss – Godot 4.7 (GDScript)
**Bereich:** Crafting (neuer Beruf Juwelier), Formen-Inventar, Charakterwerte
**Voraussetzungen:**
- Formen-Inventar mit aktivem Inventar (zählt in Dungeon und Bosskampf) und inaktivem Lager ist umgesetzt. Items haben Formen aus Feldern und lassen sich drehen.
- Es gibt **keine Ausrüstungsslots mehr**. Die Charakterwerte kommen aus allen Ausrüstungs-Items im aktiven Inventar.
- Item-Config-System (ein Eintrag pro Item inkl. Rezept) und Qualitätsstufen (PRD Talente/Meisterschaft/Qualität) sind umgesetzt.

**Stand:** 04.11.2026 · Version 1.0

---

## 1. Ziel

1. Neuer Beruf **Juwelier** mit eigenem Level und eigener XP-Kurve. Später kommen Talente dazu (in diesem PRD nur vorbereitet).
2. Der Juwelier stellt **Rahmen** her. Ein Rahmen ist ein Item mit eigener Form, das im Inventar Felder belegt und eine Fläche aus **Bonusfeldern** umschließt.
3. Ausrüstungs-Items, die komplett in den Bonusfeldern liegen, bekommen einen **Platzierungsbonus**. Sind alle Bonusfelder belegt, gibt es zusätzlich einen **Vollständigkeitsbonus**.
4. Das Inventar bekommt neben dem Drehen das **Spiegeln** von Items. Das gilt für alle Items, nicht nur für Rahmen.
5. Erster Rahmen: **Kupferner Keilrahmen** mit 9 Bonusfeldern. Der Spieler soll puzzeln müssen, welche Items gemeinsam hineinpassen.

**Grundprinzip (wie in allen PRDs):** Keine Magic Numbers im Code. Jeder Wert steht in einer `.tres`-Resource, ist im Inspector bearbeitbar und hat einen deutschen `##`-Doc-Kommentar (Einheit + Beispiel). Neue Rahmen entstehen durch eine neue `.tres` mit neuem Form-Raster, ohne Codeänderung.

**Vor dem Start:** Bestehenden Code lesen:
- Wie ist das Formen-Inventar aufgebaut (Raster, Größe, Szene, Skript)? Wie werden Item-Formen definiert (Raster, Liste von `Vector2i` …)?
- Wie wird gedreht (Taste, Darstellung, Speicherung der Drehung)? Gibt es eine zentrale Funktion, die die belegten Felder eines Items aus Form + Drehung berechnet? Dort wird das Spiegeln eingehängt.
- Wie werden Items zwischen aktivem Inventar und Lager verschoben, und wie ist das Inventar während Dungeon/Bosskampf gesperrt?
- Wie werden die Charakterwerte aus den Items im aktiven Inventar berechnet? Wo wird der Qualitätsbonus multipliziert? Dort kommt der Rahmenbonus dazu.
- Wie sind Skills (Schmiede, Schmelze) aufgebaut (Skill-Resource, XP-Kurve, Level-Cap, Rezeptliste, Skill-Screen)? Der Juwelier wird nach demselben Muster gebaut.
- Wie ist der Spielstand aufgebaut (`schemaVersion`, Migrationen)?
- Test-Framework (GUT/gdUnit4)?

**Bestehende Strukturen und Namenskonventionen erweitern statt parallel neu bauen.** Die Namen hier sind Vorschläge. Abweichungen kurz in der Zusammenfassung nennen.

---

## 2. Scope

### In Scope
- **Spiegeln** im Formen-Inventar für alle Items (inkl. Speicherung + Migration)
- Neuer Skill **Juwelier** (`jewelcrafting`) mit Level, XP-Kurve, Skill-Screen und Rezeptliste
- Item-Typ **Rahmen** (`FrameDef`) mit Form-Raster aus Rahmenfeldern und Bonusfeldern
- Bonus-Berechnung: Platzierungsbonus und Vollständigkeitsbonus, nur im aktiven Inventar
- Erster Rahmen: Kupferner Keilrahmen
- Darstellung im Inventar: Rahmen, Bonusfelder, Füllstand, Hervorhebung bei vollem Feld, Tooltips
- Dev-Validierung der Rahmenformen, Dev-Werkzeuge, Tests

### Out of Scope (später)
- **Juwelier-Talente** (Talentbaum-Datei wird angelegt, bleibt leer)
- **Spezialeffekte** als Vollständigkeitsbonus (z. B. Feuerball +1 Projektil). Das Feld ist vorbereitet und bleibt beim Kupferrahmen leer.
- **Themenrahmen** (Bonus nur für Items mit bestimmtem Tag). Das Feld ist vorbereitet, beim Kupferrahmen ist es leer und gilt damit für alle Ausrüstung.
- Qualitätswurf für Rahmen (kommt mit den Juwelier-Talenten)
- Weitere Rahmen und Rahmenstufen (Eisen, Stahl …), werden nach demselben Muster ergänzt

---

## 3. Begriffe

| Begriff | Bedeutung |
|---|---|
| **Rahmen** | Craftbares Item. Belegt seine Rahmenfelder im Inventar und umschließt Bonusfelder. |
| **Rahmenfeld** (`X`) | Feld, das der Rahmen selbst belegt. Dort kann kein anderes Item liegen. |
| **Bonusfeld** (`O`) | Freies Inventarfeld innerhalb des Rahmens. Dort können andere Items liegen und bekommen den Bonus. |
| **Leer** (`.`) | Feld im Raster, das weder zum Rahmen noch zum Bonus gehört. Bleibt für andere Items frei nutzbar. |
| **Platzierungsbonus** | Bonus für jedes Ausrüstungs-Item, das komplett auf Bonusfeldern liegt |
| **Vollständigkeitsbonus** | Zusätzlicher Bonus, wenn **alle** Bonusfelder eines Rahmens belegt sind |
| **Transformation** | Drehung (0°, 90°, 180°, 270°) plus Spiegelung (ja/nein) eines Items |

---

## 4. Spiegeln im Formen-Inventar

- Jedes platzierte Item speichert zusätzlich zur Drehung `mirrored: bool`.
- **Bedienung:** Während ein Item gezogen wird, spiegelt die Taste **F** es horizontal (an der senkrechten Achse). Drehen bleibt auf der bestehenden Taste. Beide Tasten stehen als Input-Actions in der Projekt-InputMap (`inventory_rotate`, `inventory_mirror`), damit Daniel sie ändern kann. Zusätzlich erscheint ein kleiner Hinweis am gezogenen Item („R drehen · F spiegeln“).
- **Berechnung:** Eine zentrale, reine Funktion liefert die belegten Felder:
  ```gdscript
  ShapeUtil.transform_cells(cells: Array[Vector2i], rotation_steps: int, mirrored: bool) -> Array[Vector2i]
  ```
  Reihenfolge: zuerst spiegeln, dann drehen, danach auf `(0,0)` normalisieren (kleinstes x/y = 0). Die bestehende Drehlogik wird auf diese Funktion umgestellt, damit es nur **eine** Stelle gibt.
- Bei symmetrischen Items ändert Spiegeln sichtbar nichts. Das ist in Ordnung, es braucht keine Sonderbehandlung.
- Das Item-Sprite wird mitgespiegelt (`flip_h`) und mitgedreht, damit Bild und Felder übereinstimmen.
- Schalter in `res://data/inventory/inventory_settings.tres` (bzw. bestehende Inventar-Config erweitern):
  ```gdscript
  ## Spiegeln von Items im Inventar erlaubt
  @export var allow_mirror: bool = true
  ```

---

## 5. Rahmen-Datenmodell

### 5.1 `FrameDef`

Ein Rahmen ist ein normales Item aus der Item-Config (Name, Icon, Rezept …) mit einem zusätzlichen `FrameDef`-Teil. Passt es besser zur bestehenden Item-Config, wird `FrameDef` als eigenes Feld am Item-Eintrag angehängt (`@export var frame: FrameDef`). Ein Item mit `frame != null` ist ein Rahmen.

```gdscript
class_name FrameDef
extends Resource

## Form-Raster, eine Zeile pro Eintrag, alle Zeilen gleich lang.
## X = Rahmenfeld (belegt), O = Bonusfeld (frei, gibt Bonus), . = leer
@export var pattern: PackedStringArray = []

@export_group("Platzierungsbonus")
## Bonus auf alle Werte jedes Items, das komplett auf Bonusfeldern liegt. 0.10 = +10 %
@export var item_bonus: float = 0.10

@export_group("Vollständigkeitsbonus")
## Zusätzlicher Bonus auf alle Werte der Items im Rahmen, wenn alle Bonusfelder belegt sind. 0.10 = +10 %
@export var complete_item_bonus: float = 0.10
## Zusätzliche feste Werte für den Charakter, wenn der Rahmen voll ist (z. B. +5 % Krit). Darf leer sein.
@export var complete_modifiers: Array[StatModifier] = []
## Spezialeffekt bei vollem Rahmen (später, v1 leer lassen)
@export var complete_effect_id: StringName = &""

@export_group("Bedingungen (später)")
## Nur Items mit mindestens einem dieser Tags bekommen den Bonus (leer = alle Ausrüstung)
@export var required_item_tags: Array[StringName] = []

@export_group("Darstellung")
## Farbe der Rahmenfelder
@export var frame_color: Color = Color("b87333")
## Leichte Tönung der Bonusfelder
@export var bonus_cell_color: Color = Color(0.72, 0.45, 0.2, 0.18)
## Leuchtfarbe, wenn der Rahmen voll ist
@export var complete_glow_color: Color = Color("ffc23d")
```

- `StatModifier` ist der bestehende Typ (`stat`, `flat`/`percent`, `value`).
- Aus `pattern` werden beim Laden einmal zwei Listen gebildet: `frame_cells` (alle `X`) und `bonus_cells` (alle `O`). Beides als `Array[Vector2i]`.
- **Die Form des Rahmen-Items im Inventar besteht nur aus den `X`-Feldern.** Die `O`-Felder bleiben normale, freie Inventarfelder. Drehen und Spiegeln wirken auf `X` und `O` gemeinsam (`ShapeUtil.transform_cells` auf beide Listen mit derselben Transformation und derselben Normalisierung).

### 5.2 Platzierungsregeln

- Ein Rahmen darf nur abgelegt werden, wenn alle Rahmenfelder **und** alle Bonusfelder innerhalb des Inventarrasters liegen.
- Rahmen dürfen im aktiven Inventar und im Lager liegen. Im Lager wirken sie nicht (Abschnitt 6).
- Rahmen selbst bekommen nie einen Rahmenbonus, auch wenn ein kleiner Rahmen in die Bonusfelder eines großen passen würde.
- Beliebig viele Rahmen im aktiven Inventar sind erlaubt. Ein Item kann nur in einem Rahmen liegen, weil sich Bonusfelder verschiedener Rahmen nicht überschneiden können (sie sind jeweils von Rahmenfeldern umschlossen). Sollte eine Form das doch zulassen, zählt nur der Rahmen mit dem höchsten `item_bonus`.

### 5.3 Dev-Validierung (nur `OS.is_debug_build()`, beim Start)

Deutlich lesbare `push_warning()`, wenn:
- die Zeilen von `pattern` unterschiedlich lang sind oder andere Zeichen als `X`, `O`, `.` enthalten,
- es keine `O`-Felder gibt,
- ein `O`-Feld waagerecht oder senkrecht an ein `.` oder an den Rasterrand grenzt (Rahmen ist **offen**, Items könnten halb drinliegen),
- die Rahmenfelder nicht zusammenhängen (Nachbarschaft waagerecht, senkrecht **und diagonal** zählt),
- Bonuswerte negativ sind.

Das Spiel startet trotzdem. Fehlerhafte Rahmen sind nicht craftbar.

---

## 6. Bonus-Berechnung

### 6.1 Regeln

1. Es zählen nur Rahmen und Items im **aktiven Inventar**. Im Lager gibt es keinen Bonus, auch wenn Items dort in einem Rahmen liegen.
2. Nur **Ausrüstungs-Items** bekommen Bonus. (Materialien liegen ohnehin nicht im Inventar.)
3. Ein Item liegt **im Rahmen**, wenn **alle** seine Felder auf Bonusfeldern dieses Rahmens liegen.
4. Ist `required_item_tags` gesetzt, bekommt nur ein Item mit passendem Tag den Bonus. Belegt ein unpassendes Item Bonusfelder, zählen diese Felder trotzdem für die Vollständigkeit.
5. **Platzierungsbonus:** jedes Item im Rahmen bekommt `item_bonus`.
6. **Vollständig** ist ein Rahmen, wenn jedes Bonusfeld von einem Item belegt ist. Dann bekommen alle Items im Rahmen zusätzlich `complete_item_bonus`, und `complete_modifiers` gehen direkt in die Charakterwerte.
7. **Verrechnung mit Qualität:** pro Modifier des Items
   ```
   wert × (1 + qualitäts_bonus) × (1 + item_bonus + complete_item_bonus)
   ```
   Platzierungs- und Vollständigkeitsbonus werden addiert, die Qualität wird damit multipliziert. Gilt für flat **und** percent.
   Beispiel Eisenhut (+10 Leben), Qualität Meisterhaft (+25 %), im vollen Kupferrahmen (+10 % +10 %): `10 × 1,25 × 1,20 = 15 Leben`.
8. Danach folgt die bestehende Endwert-Berechnung (Summe flat, dann percent, dann Min/Max). Im Dungeon greift wie gewohnt `dungeon_stat_weights.tres`.
9. Die Werte kommen immer aus der Config. Ändert Daniel `item_bonus`, wirkt das sofort auf alle vorhandenen Rahmen.

### 6.2 Umsetzung

Reine Funktion ohne Seiteneffekte, unit-testbar:

```gdscript
FrameBonusCalc.compute(placements: Array[PlacedItem], item_defs) -> FrameBonusResult
```

`FrameBonusResult` enthält:
- `item_multiplier: Dictionary` → pro platziertem Item (Instanz-ID) der Faktor aus Platzierungs- und Vollständigkeitsbonus (1.0 = kein Bonus)
- `global_modifiers: Array[StatModifier]` → alle `complete_modifiers` voller Rahmen
- `frame_status: Dictionary` → pro Rahmen `{filled: int, total: int, complete: bool, items: Array}` für die UI

- Die Charakter-Endwertberechnung ruft `FrameBonusResult` auf und nutzt `item_multiplier` an derselben Stelle, an der der Qualitätsbonus multipliziert wird.
- Neu berechnet wird nur, wenn sich das aktive Inventar ändert (Signal `active_inventory_changed`), nicht pro Frame.
- Die Aufschlüsselung im Werte-Tooltip bekommt eine eigene Quelle: „Rahmen +X“.

---

## 7. Der Kupferne Keilrahmen

| Feld | Wert | Hinweis |
|---|---|---|
| ID | `copper_wedge_frame` | |
| Name | Kupferner Keilrahmen | |
| Beschreibung | Ein unregelmäßiger Rahmen aus Kupfer. Was hineinpasst, wird stärker. | frei änderbar |
| Größe | 6 × 5 Felder | 11 Rahmenfelder, 9 Bonusfelder |
| `item_bonus` | 0.10 | +10 % auf alle Werte der Items im Rahmen |
| `complete_item_bonus` | 0.10 | weitere +10 %, wenn alle 9 Felder belegt sind |
| `complete_modifiers` | leer | Kupfer erhöht nur Werte |
| `complete_effect_id` | leer | |
| `required_item_tags` | leer | gilt für jede Ausrüstung |
| Materialkosten | 20 × Kupferbarren | Material-ID an Projekt anpassen |
| Herstellzeit | keine | Herstellung erfolgt sofort beim Klick (Herstellzeiten sind im Spiel abgeschafft) |
| Juwelier-XP | 15 | |
| Benötigtes Juwelier-Level | 1 | |

**Form-Raster:**

```
.XXX..
XOOOX.
XOOOOX
.XOOX.
..XX..
```

**Beispiel-Füllungen (zum Testen und für die Balance):**
- 2x2-Brust + Schuh (3 Felder senkrecht + 1 Feld, gedreht bzw. gespiegelt) + ein 1x1-Item
- 2x3-Brust (quer) + ein 1x2-Item + ein 1x1-Item

Ein Rahmen belegt 11 von ca. 48 Inventarfeldern. Dieser Preis an Platz ist gewollt. Der Bonus muss sich deshalb spürbar lohnen, das wird nach ersten Tests nachjustiert.

---

## 8. Neuer Skill: Juwelier

- Aufbau wie Schmiede/Schmelze: Skill-Resource `res://data/skills/jewelcrafting.tres` mit ID `&"jewelcrafting"`, Anzeigename „Juwelier“, Icon, Level-Cap und XP pro Level als Liste (`PackedInt32Array`, ein Eintrag pro Level, kein Formelwert).
- Startwerte (Platzhalter, nicht übertrieben, analog Holzfällen): Level-Cap 20, XP-Kurve wie bei der Schmiede.
- Rezepte kommen aus der Item-Config: Alle Items mit `recipe.skill = &"jewelcrafting"` erscheinen im Juwelier-Screen.
- **Keine Herstellzeit:** Ein Klick auf „Herstellen“ zieht das Material ab, gibt sofort den Rahmen und die XP. Das entspricht der aktuellen Herstell-Logik der anderen Skills (Herstellzeiten sind abgeschafft). Ein `duration`-Feld im Rezept wird nicht genutzt bzw. nicht angelegt.
- Der Button ist deaktiviert mit Hinweis, wenn Level, Material oder Platz im Lager fehlen („Benötigt Juwelier-Level X“, „Nicht genug Material“, „Kein Platz im Lager“).
- Hergestellte Rahmen landen im **Lager** (inaktives Inventar). Falls das bestehende Inventar neue Items anders einsortiert, wird die bestehende Logik verwendet.
- **Talente vorbereiten:** `res://data/talents/jewelcrafting_tree.tres` wird als leerer `TalentTreeDef` mit `skill_id = &"jewelcrafting"` angelegt. Der Tab „Talente“ erscheint erst, wenn der Baum mindestens ein Talent enthält.
- Rahmen haben in v1 immer Qualität `normal` (kein Qualitätswurf beim Juwelier).
- Eigener Sidebar-Eintrag bzw. Skill-Kachel wie bei den anderen Skills. Feature-Schalter `features.jewelcrafting` (bzw. bestehendes Feature-Flag-System): aus → Skill unsichtbar, Rahmen geben keinen Bonus, Spiel läuft fehlerfrei.

---

## 9. UI

### 9.1 Rahmen im Inventar
- Rahmenfelder in `frame_color` mit Rahmen-Sprite (falls vorhanden, sonst gefüllte Rechtecke mit Rand).
- Bonusfelder bekommen eine leichte Tönung (`bonus_cell_color`), damit man sieht, wo Items hin müssen. Liegen Items darüber, bleibt die Tönung als dünner Rand sichtbar.
- Kleine Anzeige am Rahmen: **„6 / 9“** (belegte / alle Bonusfelder).
- **Voller Rahmen:** Bonusfelder und Rahmen leuchten in `complete_glow_color` (sanftes Pulsieren per `Tween` oder Shader), Anzeige „9 / 9 ✓“, kurzer Sound beim Vervollständigen.
- Im Lager wird der Rahmen gedämpft dargestellt, ohne Füllstand, mit Hinweis im Tooltip „Wirkt nur im aktiven Inventar“.

### 9.2 Ziehen und Ablegen
- Beim Ziehen eines Items über einen Rahmen: Bonusfelder, auf denen das Item **komplett** liegen würde, leuchten grün. Liegt es nur teilweise darauf, gibt es keine grüne Vorschau.
- Beim Ziehen eines Rahmens werden seine Bonusfelder als Vorschau mitgezeigt. Ungültige Position (Feld belegt, außerhalb des Rasters) rot.
- Spiegeln (F) und Drehen funktionieren beim Ziehen von Rahmen genauso wie bei anderen Items.

### 9.3 Tooltips
- **Rahmen:** Name, Bonusfelder („9 Felder“), Platzierungsbonus („+10 % auf Items im Rahmen“), Vollständigkeitsbonus („Voll: weitere +10 %“), aktueller Stand („6 / 9 belegt“), Kosten (in der Rezeptkarte).
- **Item im Rahmen:** zusätzliche Zeile „Kupferner Keilrahmen: +10 %“ bzw. „+20 % (voll)“. Die Werte im Tooltip enthalten den Bonus.
- **Charakterwerte:** Aufschlüsselung mit eigener Zeile „Rahmen +X“.

### 9.4 Rezeptkarte Juwelier
Wie die Schmiede-Rezeptkarte (Kosten mit Bestand, XP, Level, ohne Dauer), zusätzlich eine kleine Vorschau des Form-Rasters (Rahmenfelder farbig, Bonusfelder getönt), damit man vor dem Craften sieht, was man bekommt.

---

## 10. Speicherung & Migration

- **Platzierte Items** speichern zusätzlich `mirrored: bool` (neben Item-ID, Qualität, Position, Drehung).
- Rahmen werden wie jedes andere Item gespeichert. Bonuswerte und Füllstand werden **nie** gespeichert, sondern immer berechnet.
- **Juwelier:** XP und Level wie die anderen Skills; Talente `{}`.
- **Migration** (`schemaVersion` +1, idempotent): alle platzierten Items bekommen `mirrored = false`, Juwelier startet bei Level 1 mit 0 XP.

---

## 11. Dev-Werkzeuge (nur `OS.is_debug_build()`)

Im bestehenden Dev-Panel (bzw. F8 im Skill-Screen):
- „Rahmen ins Lager legen“ (Dropdown aller Rahmen)
- Juwelier-Level setzen, XP geben
- Overlay im Inventar an/aus: zeigt pro Feld, zu welchem Rahmen es gehört und welchen Faktor jedes Item gerade bekommt
- Konsolenausgabe von `FrameBonusResult` auf Knopfdruck

---

## 12. Dateistruktur (Vorschlag, an Projektkonvention anpassen)

```
res://data/items/frames/
  copper_wedge_frame.tres        ← Kupferner Keilrahmen (HIER Form, Boni, Kosten einstellen)
res://data/skills/
  jewelcrafting.tres             ← Juwelier: Level-Cap, XP-Kurve (HIER einstellen)
res://data/talents/
  jewelcrafting_tree.tres        ← leer, für spätere Talente
res://data/inventory/
  inventory_settings.tres        ← allow_mirror (bestehende Inventar-Config erweitern)

res://features/jewelcrafting/
  resources/   frame_def.gd
  logic/       frame_bonus_calc.gd, frame_validator.gd
  ui/          jewelcrafting_screen.tscn, frame_overlay.tscn, frame_pattern_preview.tscn
res://features/inventory/
  logic/       shape_util.gd     ← transform_cells (Drehen + Spiegeln), bestehende Logik umstellen
res://tests/jewelcrafting/
res://tests/inventory/
```

---

## 13. Tests (GUT bzw. vorhandenes Framework, headless)

- `ShapeUtil.transform_cells`: Spiegeln + Drehen für L-Form (Schuh), 2x3 und den Keilrahmen; viermal drehen ergibt die Ausgangsform; zweimal spiegeln ergibt die Ausgangsform; Normalisierung auf `(0,0)`.
- `FrameDef`-Parser: Keilrahmen → 11 Rahmenfelder, 9 Bonusfelder.
- Validator: offener Rahmen, ungleiche Zeilen, fehlende `O`-Felder werden gemeldet; Keilrahmen ist gültig.
- `FrameBonusCalc`:
  - Item komplett auf Bonusfeldern → Faktor 1,10; Item daneben → 1,0
  - Beispiel-Füllung 1 (2x2 + Schuh + 1x1) → Rahmen voll, alle drei Items Faktor 1,20
  - Beispiel-Füllung 2 (2x3 + 1x2 + 1x1) → Rahmen voll
  - 8 von 9 Feldern belegt → nicht voll, Faktor 1,10
  - Rahmen im Lager → kein Bonus
  - `complete_modifiers` erscheinen nur bei vollem Rahmen in `global_modifiers`
  - Mit `required_item_tags`: unpassendes Item bekommt keinen Bonus, zählt aber für die Vollständigkeit
- Endwerte: Eisenhut Meisterhaft im vollen Keilrahmen → 15 Leben.
- Migration: alter Spielstand → `mirrored = false`, idempotent.

---

## 14. Akzeptanzkriterien

**Spiegeln**
1. Beim Ziehen spiegelt F jedes Item; Bild und belegte Felder stimmen überein. Drehen funktioniert wie bisher. Gespiegelte Items bleiben nach Neustart gespiegelt.
2. Mit `allow_mirror = false` ist Spiegeln deaktiviert.

**Juwelier**
3. Es gibt den Skill „Juwelier“ mit Level, XP-Balken und Rezeptliste; Level-Cap und XP-Kurve sind in `jewelcrafting.tres` einstellbar.
4. Der Kupferne Keilrahmen lässt sich mit 20 Kupferbarren sofort per Klick herstellen; Material wird abgezogen, 15 XP gutgeschrieben, der Rahmen liegt danach im Lager. Ohne Material, Level oder Platz im Lager ist der Button deaktiviert mit Hinweis.
5. Die Rezeptkarte zeigt Kosten, XP, Level und eine Vorschau der Rahmenform.

**Rahmen & Bonus**
6. Der Rahmen lässt sich im aktiven Inventar ablegen, drehen und spiegeln; er belegt nur seine 11 Rahmenfelder, die 9 Bonusfelder bleiben frei.
7. Ein Ausrüstungs-Item komplett in den Bonusfeldern bekommt +10 % auf alle Werte; sichtbar im Tooltip und in den Charakterwerten.
8. Sind alle 9 Bonusfelder belegt, bekommen die Items darin insgesamt +20 %, der Rahmen leuchtet, die Anzeige zeigt „9 / 9“.
9. Beide Beispiel-Füllungen aus Abschnitt 7 lassen sich legen und ergeben einen vollen Rahmen.
10. Im Lager gibt ein Rahmen keinen Bonus, Items dürfen dort trotzdem darin liegen.
11. Rahmen- und Qualitätsbonus werden wie in 6.1 verrechnet und wirken im Dungeon und im Bosskampf.
12. Ein neuer Rahmen lässt sich nur durch eine neue `.tres` mit eigenem Raster anlegen, ohne Codeänderung; die Dev-Validierung meldet offene oder fehlerhafte Formen verständlich.

**Technik**
13. Jeder Zahlenwert aus diesem PRD ist in einer `.tres` im Inspector änderbar (mit deutschem Tooltip).
14. Mit `features.jewelcrafting = false` sind Juwelier und Rahmenbonus aus, das Spiel läuft fehlerfrei.
15. Ein alter Spielstand lädt fehlerfrei.
16. Projekt startet ohne Fehler/neue Warnungen, alle Tests laufen headless grün.

---

## 15. Umsetzungsreihenfolge

1. Code lesen (Abschnitt „Vor dem Start“), Test-Framework prüfen
2. `ShapeUtil.transform_cells`, bestehende Drehlogik darauf umstellen, Spiegeln (Taste, Sprite, Speicherung, Migration) + Tests → **hier einzeln testbar**
3. `FrameDef` + Parser + Validator + Tests, `copper_wedge_frame.tres`
4. Rahmen als Item im Inventar (nur `X`-Felder belegen, Platzierungsregeln)
5. `FrameBonusCalc` + Tests, Einbau in die Charakter-Endwertberechnung
6. UI im Inventar: Tönung, Füllstand, Leuchten, Ziehvorschau, Tooltips
7. Skill Juwelier: Resource, Screen, Rezeptkarte mit Formvorschau, Herstellung ins Lager
8. Feature-Schalter, Dev-Werkzeuge, leerer Talentbaum
9. Akzeptanzkriterien durchgehen

---

## 16. Offene Punkte / später

- Inventargröße bestätigen (angenommen: 8 Spalten × 6 Zeilen). Wird bei Bedarf angepasst.
- Balancing: Kosten, XP und Bonushöhe des Kupferrahmens nach ersten Tests
- Juwelier-Talente (z. B. größere Boni, Qualitätswurf für Rahmen, günstigere Rahmen)
- Höhere Rahmenstufen (Eisen, Stahl …) mit Spezialeffekten als Vollständigkeitsbonus
- Themenrahmen über `required_item_tags` (z. B. Feuerrahmen für Feuer-Items)
- Weitere Formen mit unterschiedlichen Lochformen, passend zu bestimmten Itemformen
