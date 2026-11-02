# PRD – Talente, Feuerball-Meisterschaft & Crafting-Qualität (Godot 4)

**Projekt:** TheEndboss – Godot 4.7 (GDScript)
**Bereich:** Meta-Progression – Handwerks-Talente (Schmiede/Schmelze), Qualitätsstufen beim Craften inkl. Mitleids-Zähler, Zauber-Meisterschaft für den Feuerball
**Grundlage:** `KONZEPT_Talente_Meisterschaft.md`. Bei Widersprüchen gilt **dieses PRD**.
**Voraussetzungen:**
- Charakter mit Werten & Ausrüstungsslots ist umgesetzt (Stat-Keys, Modifier flat/percent, Endwert-Berechnung).
- Item-Config-System und Schmiede sind umgesetzt (Eisenhut-PRD: ein Eintrag pro Item inkl. Rezept).
- Dungeon-Modus mit Upgrade-System ist umgesetzt (`UpgradeDef`, Effekt-Resources, `UpgradeRoller`, Tags – PRD Fähigkeiten-Upgrades). Ist es **noch nicht** umgesetzt, wird Teil B (Meisterschaft) danach gebaut; Teil A (Crafting) ist unabhängig.
**Stand:** 02.11.2026 · Version 1.0

---

## 1. Ziel

1. **Handwerks-Talente:** Für Schmiede/Schmelze gibt es Talentpunkte aus dem Skill-Level, die in Talente investiert werden (Sparsam, Doppelguss, Meisterwerk).
2. **Qualitätsstufen:** Jedes gecraftete Ausrüstungsteil kann **Gut (+10 %)**, **Meisterhaft (+25 %)** oder **Kunstwerk (+30 %)** werden. Dazu gibt es einen **Mitleids-Zähler** (Standard 10) und einen „Glücksspiel-Moment“ mit Aufblitzen, Pop-up und Sound.
3. **Feuerball-Meisterschaft:** Der Feuerball sammelt Erfahrung durch eigenen Schaden. Mit Meisterschafts-Leveln schaltet man 5 Ränge frei und wählt auf jedem Rang eine Gabelung. Rang 5 **schaltet eine neue Level-up-Karte frei**. Umskillen ist **kostenlos**.
4. Laufende **EP-Anzeige am Ende eines Dungeon-Laufs** und im Bosskampf-Ergebnis.

**Grundprinzip (wie in allen PRDs):** Keine Magic Numbers im Code. Jeder Wert steht in einer **`.tres`-Resource**, ist im **Inspector** bearbeitbar und hat einen deutschen `##`-Doc-Kommentar (Einheit + Beispiel). Neue Talente, Qualitätsstufen oder Meisterschafts-Knoten entstehen durch neue `.tres`-Dateien, ohne Codeänderung, solange sie vorhandene Effekttypen nutzen.

**Vor dem Start:** Bestehenden Code lesen:
- Wie sind Skills (Schmiede, Schmelze) und ihre XP/Level aufgebaut? Sind Schmelzen und Schmieden **getrennte Skills**? (Falls Schmelzen Teil der Schmiede ist: alle Handwerks-Talente in einem Baum „Schmiede“.)
- Wie läuft ein Herstellzyklus (Material abziehen, Ausgabe, XP)? Wo genau entsteht das fertige Item? Dort wird der Qualitätswurf eingehängt.
- Wie speichert das Inventar Items (ID → Menge?) und wie speichern die Ausrüstungsslots das angelegte Item?
- Wie werden Item-Modifier in die Charakter-Endwerte gerechnet?
- Wie ist der Spielstand aufgebaut (`schemaVersion`, Migrationen)?
- Wie ist der Feuerball umgesetzt (Szene, Werte, Treffer, Schaden)? Gibt es ein zentrales Schadens-Signal, an dem sich „Schaden durch Fähigkeit X“ abgreifen lässt?
- Gibt es bereits einen Ergebnis-Screen nach dem Dungeon-Lauf und nach dem Bosskampf?
- Test-Framework (GUT/gdUnit4)?

**Bestehende Strukturen und Namenskonventionen erweitern statt parallel neu bauen.** Die Namen hier sind Vorschläge. Abweichungen kurz in der Zusammenfassung nennen.

---

## 2. Scope

### In Scope
- Talent-Datenmodell (`TalentDef`, `TalentTreeDef`) und Talentpunkte aus Skill-Level
- Handwerks-Talente: **Sparsam** (Schmiede + Schmelze), **Doppelguss** (Schmelze), **Meisterwerk** (Schmiede)
- Qualitätsstufen Normal/Gut/Meisterhaft/Kunstwerk mit Chancen pro Talentrang, Mitleids-Zähler, Optik/Sound
- Inventar und Ausrüstungsslots speichern **Item-ID + Qualität**; Migration alter Spielstände
- Zauber-Meisterschaft für den **Feuerball**: EP, Level, 5 Ränge mit Gabelungen, kostenloses Umskillen, freigeschaltete Level-up-Karte
- Talent-/Meisterschafts-Screen, EP-Anzeige nach Lauf/Bosskampf
- Vorbereitung Normiert-Modus: Schalter, dass Talente dort aktiv bleiben (Abschnitt 11)
- Dev-Werkzeuge

### Out of Scope (später, siehe Konzept)
- **Dungeon-Effekte für Kunstwerke** (Feld ist vorbereitet, bleibt leer)
- **Funkenfund** (kommt mit der Überarbeitung der Item-Drops)
- Runen-System, Glutsplitter, Runenschmied
- Grimoire / geheime Knoten
- Meisterschaft für weitere Zauber (Feuermantel, Feuerwelle …) – das System muss sie ohne Umbau aufnehmen können
- Talente für weitere Skills
- Normiert-Modus und Rangliste selbst

---

## 3. Begriffe

| Begriff | Bedeutung |
|---|---|
| **Talent** | Dauerhafter Bonus in einem Handwerks-Skill, mit Rängen (1 … `max_rank`) |
| **Talentpunkt** | Wird pro Skill aus dem Skill-Level gewonnen, in Talente dieses Skills investiert |
| **Qualität** | Stufe eines gecrafteten Ausrüstungsteils: `normal`, `good`, `masterwork`, `artwork` |
| **Mitleids-Zähler (Pity)** | Herstellungen ohne mindestens Meisterhaft, pro Skill |
| **Meisterschaft** | Erfahrung + Level eines Zaubers, dauerhaft |
| **Rang** | Stufe im Meisterschaftsbaum, wird bei einem bestimmten Meisterschafts-Level freigeschaltet |
| **Gabelung** | Auswahl einer von 2–3 Optionen auf einem Rang |

---

# Teil A – Handwerks-Talente & Qualität

## 4. Talentpunkte

`res://data/talents/talent_settings.tres`:

```gdscript
class_name TalentSettings
extends Resource
## Alle N Skill-Level gibt es 1 Talentpunkt für diesen Skill (5 = bei Level 5, 10, 15 …)
@export_range(1, 50) var points_every_n_levels: int = 5
## Umskillen der Handwerks-Talente: Kosten (0 = kostenlos). Währung/Item später festlegen.
@export var respec_cost: int = 0
```

- Verfügbare Punkte = `floor(skill_level / points_every_n_levels) − ausgegebene Punkte`. Wird **berechnet**, nicht gespeichert. Gespeichert werden nur die Ränge pro Talent.
- Ändert Daniel `points_every_n_levels` so, dass mehr Punkte ausgegeben als verfügbar sind: beim Laden werden die Talente dieses Skills zurückgesetzt (Punkte zurück), Hinweis in der Konsole.
- Umskillen: Button „Talente zurücksetzen“ pro Skill. Kostet `respec_cost` (Standard 0 = kostenlos). Während einer laufenden Herstellung erlaubt; neue Werte gelten ab dem nächsten Zyklus.

## 5. Talent-Datenmodell

```gdscript
class_name TalentDef
extends Resource
enum EffectType { NO_MATERIAL_CHANCE, DOUBLE_OUTPUT_CHANCE, UNLOCK_QUALITY_ROLL }

@export var id: StringName
@export var display_name: String
## Text mit Platzhalter {wert} (aktueller Rang) und {naechster} (nächster Rang)
@export_multiline var description: String
@export var icon: Texture2D
@export_range(1, 20) var max_rank: int = 5
@export var effect_type: EffectType
## Wert pro Rang, Index 0 = Rang 1. Chancen als Dezimalzahl: 0.04 = 4 %
@export var value_per_rank: PackedFloat32Array = []
## Talent wirkt nur bei Rezepten mit diesem Ausgabetyp (leer = alle). Z. B. [&"equipment"] für Meisterwerk
@export var applies_to_output_types: Array[StringName] = []
```

```gdscript
class_name TalentTreeDef
extends Resource
## Skill-ID, zu dem dieser Baum gehört (z. B. &"smithing", &"smelting")
@export var skill_id: StringName
@export var talents: Array[TalentDef] = []
```

- `value_per_rank` als **Liste pro Rang**, damit jeder Rang einzeln einstellbar ist (keine Formel).
- Hat die Liste weniger Einträge als `max_rank` → letzter Wert gilt weiter, `push_warning()` im Debug-Build.

## 6. Talente v1 (Startwerte)

`res://data/talents/smithing_tree.tres` und `smelting_tree.tres`:

| ID | Skill | Name | Effekt | Rang 1 → 5 | Gilt für |
|---|---|---|---|---|---|
| `smithing_frugal` | Schmiede | Sparsam | Chance, dass für diesen Zyklus kein Material verbraucht wird | 4 / 8 / 12 / 16 / 20 % | alle Rezepte |
| `smithing_masterwork` | Schmiede | Meisterwerk | schaltet den Qualitätswurf frei, Rang bestimmt die Chancen (Abschnitt 7) | Rang 1–5 | nur Ausrüstung |
| `smelting_frugal` | Schmelze | Sparsam | wie oben | 4 / 8 / 12 / 16 / 20 % | alle Rezepte |
| `smelting_double` | Schmelze | Doppelguss | Chance auf doppelte Ausgabemenge | 5 / 10 / 15 / 20 / 25 % | alle Rezepte |

**Regeln im Herstellzyklus:**
- **Sparsam:** Bei Start eines Zyklus wird gewürfelt. Bei Erfolg wird **kein** Material abgezogen. Damit ein Zyklus trotzdem nur startet, wenn das Material vorhanden ist, bleibt die bestehende Prüfung „genug Material für 1 Zyklus“ unverändert. Kleine Anzeige „Material gespart!“ am Rezept.
- **Doppelguss:** Bei Abschluss gewürfelt, Ausgabe = `outputAmount × 2`. XP bleiben einfach (kein doppeltes XP).
- **Meisterwerk:** siehe Abschnitt 7. Ohne dieses Talent (Rang 0) gibt es keinen Qualitätswurf, alle Items sind `normal`.
- Alle Würfe über **ein** `RandomNumberGenerator` des Crafting-Systems (Debug-Seed möglich).
- Würfel-Logik als reine Funktion `CraftingRoller.roll_cycle(recipe, talent_ranks, pity_state, configs, rng) -> CycleResult` mit `{material_saved, output_amount, quality, pity_state_after}` + Tests.

## 7. Qualitätsstufen

### 7.1 Konfiguration (`res://data/crafting/quality_config.tres`)

```gdscript
class_name QualityConfig
extends Resource
## Stufen von niedrig nach hoch. Normal muss die erste sein.
@export var tiers: Array[QualityTierDef] = []

@export_group("Mitleids-Zähler")
## Mitleids-Zähler an/aus
@export var pity_enabled: bool = true
## Nach so vielen Herstellungen OHNE mindestens Meisterhaft ist die nächste garantiert mindestens Meisterhaft.
## 10 = Testwert, später z. B. 50 setzen. 0 = aus.
@export var pity_threshold_masterwork: int = 10
## Wie oben, nur für Kunstwerk. 0 = aus (Standard). Z. B. 1000 setzen, wenn gewünscht.
@export var pity_threshold_artwork: int = 0
```

```gdscript
class_name QualityTierDef
extends Resource
## &"normal", &"good", &"masterwork", &"artwork"
@export var id: StringName
## Anzeigename, z. B. "Meisterhaft"
@export var display_name: String
## Bonus auf alle Item-Werte. 0.10 = +10 %
@export var stat_bonus: float = 0.0
## Chance pro Meisterwerk-Rang. Index 0 = Rang 1. 0.02 = 2 %. Bei Normal leer lassen.
@export var chance_per_talent_rank: PackedFloat32Array = []
## Rang dieser Stufe für den Mitleids-Zähler (0 = normal, 1 = gut, 2 = meisterhaft, 3 = kunstwerk)
@export var tier_level: int = 0
@export_group("Darstellung")
@export var frame_color: Color = Color("c8c8c8")
## Sound beim Herstellen (leer = kein Sound)
@export var craft_sound: AudioStream
## Großes Pop-up beim Herstellen (für Kunstwerk)
@export var show_popup: bool = false
## Glanz-Shader auf Icon/Rahmen
@export var shimmer: bool = false
@export_group("Später")
## Dungeon-Effekt, den Items dieser Qualität bekommen (v1 leer, siehe Konzept 6.1)
@export var dungeon_effect_id: StringName = &""
```

### 7.2 Startwerte

| Qualität | `stat_bonus` | Rang 1 | Rang 2 | Rang 3 | Rang 4 | Rang 5 | Farbe | Effekte |
|---|---|---|---|---|---|---|---|---|
| Normal | 0 | Rest | Rest | Rest | Rest | Rest | Grau `c8c8c8` | – |
| Gut | 0.10 | 0.08 | 0.0975 | 0.115 | 0.1325 | 0.15 | Grün `5fd35f` | kurzes Aufblitzen |
| Meisterhaft | 0.25 | 0.02 | 0.0275 | 0.035 | 0.0425 | 0.05 | Violett `9b6bff` | Aufblitzen + Sound |
| Kunstwerk | 0.30 | 0.003 | 0.00475 | 0.0065 | 0.00825 | 0.01 | Gold `ffc23d` | Pop-up + Glanz + eigener Sound |

### 7.3 Ablauf des Qualitätswurfs (bei Abschluss eines Ausrüstungs-Rezepts)

```
1. Meisterwerk-Rang = 0 → Qualität normal, Ende (Pity zählt nicht).
2. Würfeln von der höchsten Stufe abwärts: Kunstwerk (Chance laut Rang) → Meisterhaft → Gut → sonst Normal.
3. Mitleids-Zähler (nur wenn pity_enabled):
   a. pity_threshold_artwork > 0 und artwork_counter + 1 ≥ Schwelle → Ergebnis mindestens Kunstwerk.
   b. pity_threshold_masterwork > 0 und masterwork_counter + 1 ≥ Schwelle → Ergebnis mindestens Meisterhaft.
      (Der normale Wurf in Schritt 2 findet trotzdem statt – wer dabei Kunstwerk würfelt, behält Kunstwerk.)
4. Zähler aktualisieren:
   - Ergebnis ≥ Meisterhaft → masterwork_counter = 0, sonst +1
   - Ergebnis = Kunstwerk → artwork_counter = 0, sonst +1
```

- Bei Doppelguss/`outputAmount > 1` wird **pro Stück** gewürfelt und der Zähler pro Stück fortgeschrieben.
- Zähler **pro Skill**, im Spielstand gespeichert.
- Die Summe der Chancen eines Rangs darf 100 % nicht übersteigen. Sonst `push_error()` im Debug-Build, Werte werden normiert.

### 7.4 Wirkung auf die Item-Werte

- Jeder Modifier des Items wird multipliziert: `wert × (1 + stat_bonus)` – bei flat **und** percent. Beispiel Eisenhut (+10 Leben, +0,25 Regen): Kunstwerk = +13 Leben, +0,325 Regen.
- Die Multiplikation passiert in der bestehenden Endwert-Berechnung (Charakter), nicht im Item. Die Werte kommen weiter nur aus der Item-Config; ändert Daniel `stat_bonus`, wirkt das sofort auf alle vorhandenen Items.
- Rundung nur in der Anzeige (deutsches Format, max. 2 Nachkommastellen).
- Im Dungeon greift danach wie gewohnt `dungeon_stat_weights.tres`.

## 8. Speicherung & Migration

- **Inventar:** Eintrag pro Kombination aus Item-ID und Qualität. Vorschlag: Schlüssel als kleine Struktur `{item_id, quality}` bzw. String `"iron_hat|masterwork"`, je nachdem, was zum bestehenden Inventar passt. Nicht-Ausrüstungs-Items (Erz, Barren) haben immer `normal` und werden wie bisher angezeigt.
- **Ausrüstungsslot:** speichert Item-ID **und** Qualität.
- **Talente:** pro Skill `{talent_id: rang}`.
- **Pity:** pro Skill `{masterwork_counter, artwork_counter}`.
- **Migration** (`schemaVersion` +1, idempotent): alle vorhandenen Inventar-Einträge und angelegten Items bekommen `normal`. Keine Talente, Zähler 0.

## 9. UI Teil A

### 9.1 Talent-Bereich im Skill-Screen
- Neuer Tab/Button **„Talente“** im Schmiede- und Schmelze-Screen.
- Kopfzeile: „Talentpunkte: 2 verfügbar · nächster Punkt bei Level 15“.
- Pro Talent eine Karte: Icon, Name, Rang „2 / 5“, Text mit aktuellem und nächstem Wert („8 % → 12 %“), Button **„+“** (deaktiviert ohne Punkte oder bei Max.-Rang).
- Button „Talente zurücksetzen“ (zeigt „kostenlos“, solange `respec_cost = 0`).

### 9.2 Rezeptkarte (Ausrüstung)
- Zusätzlich ein Block **„Qualität“** (nur sichtbar ab Meisterwerk Rang 1):
```
Qualität:  Gut 8 %  ·  Meisterhaft 2 %  ·  Kunstwerk 0,3 %
Garantiert Meisterhaft in 4 Herstellungen
```
- Ohne Meisterwerk-Talent: dezenter Hinweis „Lerne *Meisterwerk*, um bessere Qualität zu craften.“

### 9.3 Herstell-Moment
- **Gut/Meisterhaft:** Item-Icon an der Rezeptkarte blitzt in der Qualitätsfarbe auf, schwebender Text „Meisterhaft!“, Sound laut `craft_sound`.
- **Kunstwerk:** Pop-up in der Bildschirmmitte (Item-Icon groß, Gold-Rahmen mit Glanz-Shader, Name „Eisenhut – Kunstwerk“, Werte), Sound, Schließen per Klick/`Esc`. Pop-up pausiert **nichts** (Idle läuft weiter).
- Mehrere Ereignisse kurz hintereinander werden gesammelt, damit nicht 5 Pop-ups gleichzeitig erscheinen.

### 9.4 Inventar, Tooltip, Ausrüstungsslot
- Rahmen in Qualitätsfarbe, Name mit Qualität in Klammern („Eisenhut (Meisterhaft)“), Kunstwerk mit Glanz.
- Tooltip zeigt Werte inklusive Bonus und den Bonus selbst: „+12,5 Leben (inkl. +25 % Meisterhaft)“.
- Im Item-Picker des Slots sind gleiche Items nach Qualität sortiert (beste oben).

---

# Teil B – Zauber-Meisterschaft (Feuerball)

## 10. Meisterschafts-Erfahrung

### 10.1 Konfiguration (`res://data/talents/mastery/spell_mastery_settings.tres`)

```gdscript
class_name SpellMasterySettings
extends Resource
## EP pro Schadenspunkt, den der Zauber selbst verursacht (0.1 = 1 EP pro 10 Schaden)
@export var xp_per_damage: float = 0.1
## Zusätzliche EP pro Kill durch diesen Zauber
@export var xp_per_kill: float = 2.0
## Zusätzliche EP pro Kill eines Elites
@export var xp_per_elite_kill: float = 15.0
## EP-Multiplikator je Dungeon-Stufe (Index 0 = Stufe 1). Fehlt die Stufe → letzter Wert
@export var tier_xp_multiplier: PackedFloat32Array = [1.0, 1.25, 1.5, 1.75, 2.0]
## EP-Multiplikator im Bosskampf
@export var boss_fight_xp_multiplier: float = 1.0
## Benötigte EP pro Meisterschafts-Level. Index 0 = von Level 0 auf 1
@export var xp_per_level: PackedInt32Array = [200, 400, 700, 1100, 1600, 2200, 2900, 3700, 4600, 5600]
## Mastery-Effekte wirken auch im Bosskampf
@export var active_in_boss_fight: bool = true
## Umskillen der Gabelungen: Kosten (0 = kostenlos)
@export var respec_cost: int = 0
```

- Max. Meisterschafts-Level = Länge von `xp_per_level`. Danach sammeln sich keine EP mehr (Anzeige „Max.“).
- **Nur der Zauber selbst** zählt: Schaden von Feuerball-Projektilen inkl. Mehrfachschuss-Projektilen und Effekten aus seinem Meisterschaftsbaum (Explosion, Splitter, Brennen, Pfütze). Funkenseelen, Feuermantel usw. zählen für ihre eigene Meisterschaft (später), nicht für den Feuerball.
- Umsetzung: Jeder Schadens-Treffer trägt eine `source_ability_id`. Ein `MasteryTracker` (pro Lauf/Bosskampf) summiert Schaden und Kills je Fähigkeit; Gutschrift am **Ende** von Lauf/Bosskampf (auch bei Tod, auch bei Abbruch über das Pause-Menü). Kein Speichern pro Treffer.
- EP-Berechnung als reine Funktion `MasteryCalc.xp_for_run(stats, settings, tier, is_boss_fight) -> Dictionary[StringName, int]` + Tests.

### 10.2 Ränge

`res://data/talents/mastery/fireball_mastery.tres` (`SpellMasteryTreeDef`):

```gdscript
class_name SpellMasteryTreeDef
extends Resource
## Fähigkeit, zu der dieser Baum gehört (z. B. &"fireball")
@export var ability_id: StringName
@export var display_name: String
## Optik des Baums (Glyphe), siehe 12.2
@export var glyph_layout: MasteryGlyphLayout
@export var ranks: Array[MasteryRankDef] = []
```

```gdscript
class_name MasteryRankDef
extends Resource
## Benötigtes Meisterschafts-Level für diesen Rang
@export var required_mastery_level: int = 2
## 2–3 Optionen. Bei genau 1 Option wird sie automatisch gewählt (Rang 5)
@export var options: Array[MasteryNodeDef] = []
```

```gdscript
class_name MasteryNodeDef
extends Resource
@export var id: StringName
@export var display_name: String
@export_multiline var description: String
@export var icon: Texture2D
## Wirkung – nutzt die bestehenden Upgrade-Effekte (StatEffect, BehaviorEffect …)
@export var effects: Array[UpgradeEffect] = []
## Nur auf Rang 5: welche Level-up-Karte dieser Knoten freischaltet,
## abhängig von der gewählten Option auf requires_choice_of_rank
@export var unlocks_cards: Dictionary[StringName, UpgradeDef] = {}
@export var requires_choice_of_rank: int = 0
```

- Die Effekte **wiederverwenden** die Effekt-Resources aus dem Upgrade-PRD. Sie werden zu Laufbeginn als dauerhafte Modifikatoren mit Quelle `mastery` in die Fähigkeitswert-Berechnung gegeben, **vor** den Lauf-Upgrades. Rechenregeln (ADD_PERCENT addiert, MULTIPLY multipliziert, Limits) gelten unverändert.
- Fehlende Effekttypen für die Rang-2-bis-4-Optionen werden als neue `BehaviorEffect`-Szenen gebaut (siehe 10.3).

### 10.3 Feuerball-Baum v1 (Startwerte)

| Rang | Ab Level | Option A | Option B | Option C |
|---|---|---|---|---|
| 1 | 1 | **Glutkraft:** `StatEffect damage ADD_PERCENT 0.10` (nur Feuerball) | **Windfeuer:** `StatEffect projectile_speed ADD_PERCENT 0.15` (nur Feuerball) | – |
| 2 | 3 | **Aufprall:** kleine Explosion beim Treffer (Radius 40 px, 30 % Schaden) | **Durchschlag:** durchdringt 1 Gegner | – |
| 3 | 5 | **Brand:** Gegner brennen 3 s (15 % Schaden pro s) | **Bumerang:** Feuerball fliegt nach max. Reichweite zum Spieler zurück und trifft erneut (Rückweg 60 % Schaden) | – |
| 4 ⭐ | 7 | **Sonnenfeuer:** Feuerball ×2,5 Größe, durchdringt alle, −40 % Tempo, Cooldown ×1,5 | **Splitterglut:** zerfällt beim ersten Treffer in 5 Splitter (je 35 % Schaden) | **Glutsamen:** hinterlässt beim Treffer eine Feuerpfütze (2 s, Radius 50 px, 20 % Schaden pro 0,5 s) |
| 5 | 10 | **Meisterkarte:** schaltet abhängig von Rang 4 eine neue **Selten**-Karte im Level-up-Pool frei (siehe unten) | | |

Rang-5-Karten (je eine `UpgradeDef`, Seltenheit **Selten**, max. 2 Stufen, Vorschlag):

| Rang-4-Wahl | Karte | Effekt Stufe 1 / Stufe 2 |
|---|---|---|
| Sonnenfeuer | **Korona** | Der Sonnenfeuerball zieht einen Flammenschweif, der 1 s brennt / Schweif 2 s, +25 % Schaden |
| Splitterglut | **Splitterregen** | Splitter zerfallen bei Treffer noch einmal in 2 / in 3 |
| Glutsamen | **Flächenbrand** | Pfützen +50 % Radius / Pfützen, die sich berühren, verschmelzen und halten 1 s länger |

- Alle Zahlen stehen in den Params-Resources der Behaviors (`res://data/talents/mastery/params/…`).
- Rang-5-Karten werden nur in den Pool aufgenommen, wenn der passende Knoten aktiv ist. Dafür bekommt `UpgradeDef` ein Feld `@export var required_mastery_node: StringName = &""` (leer = immer im Pool). `UpgradeRoller` prüft es über den `RunUpgradeState`, der zu Laufbeginn die aktiven Meisterschafts-Knoten erhält.
- Lebensraub-Koeffizienten der neuen Schadensquellen (Explosion, Splitter, Brand, Pfütze, Korona-Schweif): je eigener Wert in der Params-Resource, Startwert 0,3 (Splitter 0,5, Brand/Pfütze 0,1).
- Die neuen Schadensquellen tragen `source_ability_id = &"fireball"` und zählen damit für die Feuerball-Meisterschaft.

### 10.4 Wählen & Umskillen
- Ein Rang ist **freigeschaltet**, sobald `required_mastery_level` erreicht ist. Bis eine Option gewählt ist, wirkt der Rang nicht. Hinweis-Punkt am Menü „Neue Wahl verfügbar“.
- Wahl per Klick auf eine Option. **Ändern jederzeit außerhalb von Dungeon und Bosskampf, kostenlos** (`respec_cost = 0`). Kein Bestätigungsdialog nötig, nur bei Rang 4 ein kurzer Hinweis, dass sich damit auch die Rang-5-Karte ändert.
- Während eines Laufs/Bosskampfs ist der Baum gesperrt (Anzeige ja, Ändern nein).
- Gespeichert: `{ability_id: {xp, level, choices: {rang: node_id}}}`.

## 11. Normiert-Modus (Vorbereitung für später)

In `res://data/talents/talent_settings.tres` zusätzlich:

```gdscript
@export_group("Normiert-Modus (später, Rangliste)")
## Zauber-Meisterschaft bleibt im Normiert-Modus aktiv (Standard: ja – Spielwissen statt Stärke)
@export var mastery_active_in_normalized_mode: bool = true
## Qualitäts-Boni von Items im Normiert-Modus (Standard: aus, weil dort Ausrüstung ohnehin ignoriert wird)
@export var quality_active_in_normalized_mode: bool = false
```

- Es gibt noch keinen Normiert-Modus. Die Felder werden angelegt und an **einer** Stelle abgefragt (`MetaProgression.is_mastery_active(context)`), damit der spätere Modus nur einen Kontext-Wert setzen muss.
- Für die Rangliste später: Die Meisterschafts-Wahl eines Laufs wird im Lauf-Ergebnis mitgespeichert (`run_result.mastery_choices`), damit sie dort anzeigbar ist. Daten nur mitschreiben, keine UI.

## 12. UI Teil B

### 12.1 Ergebnis-Screen (Dungeon & Bosskampf)
- Neuer Abschnitt **„Meisterschaft“**: pro Zauber mit EP > 0 eine Zeile mit Icon, Name, Level, Balken.
- Der Balken füllt sich animiert (`Tween`, ca. 1 s) von altem auf neuen Stand, darüber „+1.240 EP“. Bei Level-up: Glow, Sound, Text „Meisterschaft 5!“; wird dabei ein Rang freigeschaltet: „Neuer Rang verfügbar!“ mit Button „Zur Meisterschaft“.
- Mehrere Level-ups in einem Lauf: Balken läuft mehrfach durch.

### 12.2 Meisterschafts-Screen (Glyphe)
- Erreichbar über das Charakter-Menü (Tab „Meisterschaft“) und über den Button im Ergebnis-Screen.
- Links Liste der Zauber (v1 nur Feuerball, weitere ausgegraut „bald verfügbar“), rechts der Baum.
- **Glyphe:** Knoten liegen auf Positionen aus `MasteryGlyphLayout` (Resource mit `Array[Vector2]` pro Rang/Option + Linienverbindungen + optionale Hintergrund-Textur). Für den Feuerball eine Flammenform. Positionen frei im Inspector verschiebbar.
- Zustände: gesperrt (dunkel, Schloss, „ab Level 7“) · freigeschaltet, nicht gewählt (leicht pulsierend) · gewählt (leuchtet in Feuerfarbe, Verbindungslinie zum vorigen Rang glüht) · nicht gewählte Alternative (gedämpft).
- Hover über einen Knoten: Name, Beschreibung, konkrete Werte.
- Oben: Meisterschafts-Level, EP-Balken, „nächster Rang bei Level X“.
- Fehlt eine Hintergrund-Textur, werden Linien und Kreise gezeichnet (`draw_line`/`draw_circle`), damit es ohne Grafik testbar ist.

---

## 13. Dev-Werkzeuge (nur `OS.is_debug_build()`)

- **Crafting (F8 im Skill-Screen):** Talentpunkte geben, Talente zurücksetzen, nächste Qualität erzwingen (Dropdown), Mitleids-Zähler anzeigen/zurücksetzen, „100× herstellen simulieren“ mit Ausgabe der Qualitätsverteilung in der Konsole.
- **Meisterschaft (F7-Panel im Dungeon erweitern + Button im Meisterschafts-Screen):** EP geben, Level setzen, alle Ränge freischalten, Meisterschaft zurücksetzen.

## 14. Dateistruktur (Vorschlag – an Projektkonvention anpassen)

```
res://data/talents/
  talent_settings.tres            ← Punkte pro Level, Umskill-Kosten, Normiert-Modus (HIER einstellen)
  smithing_tree.tres              ← Talente Schmiede
  smelting_tree.tres              ← Talente Schmelze
  talents/                        ← einzelne TalentDef-.tres
  mastery/
    spell_mastery_settings.tres   ← EP-Werte, EP-Kurve (HIER einstellen)
    fireball_mastery.tres         ← Feuerball-Baum
    fireball_glyph_layout.tres    ← Knotenpositionen der Glyphe
    nodes/                        ← MasteryNodeDef-.tres
    params/                       ← Params der neuen Behaviors (Explosion, Splitter, Pfütze …)
res://data/crafting/
  quality_config.tres             ← Qualitätsstufen, Chancen, Mitleids-Zähler (HIER einstellen)
  quality/                        ← QualityTierDef-.tres (normal, good, masterwork, artwork)
res://data/dungeon/upgrades/
  korona.tres  splitterregen.tres  flaechenbrand.tres   ← Rang-5-Karten

res://features/talents/
  resources/   talent_def.gd, talent_tree_def.gd, talent_settings.gd, spell_mastery_*.gd, mastery_*_def.gd
  logic/       talent_state.gd, crafting_roller.gd, mastery_tracker.gd, mastery_calc.gd, meta_progression.gd
  behaviors/   fireball_impact_explosion, fireball_pierce, fireball_burn, fireball_boomerang,
               fireball_sunfire, fireball_shatter, fireball_ember_seed (.tscn/.gd)
  ui/          talent_panel.tscn, talent_card.tscn, quality_popup.tscn, mastery_screen.tscn,
               mastery_glyph.tscn, mastery_result_row.tscn, dev_crafting_panel.tscn
res://features/crafting/quality/
  quality_config.gd, quality_tier_def.gd, quality_calc.gd
res://tests/talents/
```

## 15. Tests (GUT bzw. vorhandenes Framework, headless)

- Talentpunkte: Level 4 → 0, Level 5 → 1, Level 14 → 2; Ausgeben/Zurücksetzen; zu viele ausgegebene Punkte nach Config-Änderung → Reset.
- `CraftingRoller`: Sparsam spart Material mit erwarteter Häufigkeit; Doppelguss verdoppelt Ausgabe, nicht die XP; ohne Meisterwerk immer `normal`.
- Qualitätswurf: 100 000 Würfe mit festem Seed (Pity aus) → Verteilung je Rang innerhalb ±0,3 Prozentpunkte der Config.
- Pity: Schwelle 10 → spätestens die 10. Herstellung ist mind. Meisterhaft; Zähler wird bei Meisterhaft/Kunstwerk zurückgesetzt; Kunstwerk-Schwelle 0 = aus; Wurf auf Kunstwerk bleibt bei Pity-Treffer möglich; pro Stück bei `outputAmount > 1`.
- Werteberechnung: Eisenhut Normal/Gut/Meisterhaft/Kunstwerk → 10 / 11 / 12,5 / 13 Leben; Änderung von `stat_bonus` wirkt auf vorhandene Items.
- Migration: alter Spielstand → alle Items `normal`, idempotent.
- `MasteryCalc`: Schaden/Kills → EP inkl. Stufen- und Boss-Multiplikator; Level-ups über mehrere Schwellen; Max.-Level stoppt EP.
- Nur `source_ability_id = fireball` zählt für den Feuerball.
- `UpgradeRoller`: Karte mit `required_mastery_node` nur im Pool, wenn der Knoten aktiv ist; nach Umskillen von Rang 4 die jeweils andere Karte.
- Gleicher Seed → gleiches Ergebnis (Crafting und Lauf).

## 16. Akzeptanzkriterien

**Handwerks-Talente**
1. Schmiede und Schmelze zeigen einen Tab „Talente“ mit verfügbaren Punkten (1 pro 5 Skill-Level, einstellbar) und den Talenten mit Rang, aktuellem und nächstem Wert.
2. Sparsam, Doppelguss und Meisterwerk wirken wie beschrieben; „Material gespart!“ wird angezeigt.
3. Talente lassen sich kostenlos zurücksetzen; Punkte stehen danach wieder zur Verfügung.

**Qualität**
4. Ohne Meisterwerk-Talent entstehen nur normale Items. Ab Rang 1 entstehen Items in Gut / Meisterhaft / Kunstwerk mit den Chancen aus `quality_config.tres`; die Rezeptkarte zeigt die aktuellen Chancen.
5. Gut gibt +10 %, Meisterhaft +25 %, Kunstwerk +30 % auf alle Werte des Items; sichtbar in Tooltip, Slot und Charakterwerten.
6. Nach 10 Herstellungen ohne mindestens Meisterhaft ist die nächste garantiert mindestens Meisterhaft; die Rezeptkarte zeigt „Garantiert Meisterhaft in X Herstellungen“. Schwellen und An/Aus sind in `quality_config.tres` einstellbar, eine Kunstwerk-Schwelle (z. B. 1000) lässt sich setzen.
7. Gut/Meisterhaft blitzen in ihrer Farbe auf, Kunstwerk zeigt ein Pop-up mit Glanz und Sound; viele Ereignisse hintereinander erzeugen keinen Pop-up-Stau.
8. Inventar und Item-Picker zeigen Qualität per Rahmenfarbe und Namen, gleiche Items unterschiedlicher Qualität stehen getrennt, beste oben.
9. Ein alter Spielstand lädt fehlerfrei, alle vorhandenen Items sind „Normal“.

**Meisterschaft**
10. Nach einem Dungeon-Lauf und einem Bosskampf zeigt der Ergebnis-Screen die Feuerball-EP mit animiertem Balken; Level-ups und neue Ränge werden hervorgehoben.
11. Der Meisterschafts-Screen zeigt den Feuerball-Baum als Glyphe mit gesperrten, freien, gewählten und nicht gewählten Knoten; Ränge werden bei Level 1/3/5/7/10 frei (einstellbar).
12. Gewählte Optionen wirken im nächsten Lauf (und im Bosskampf, falls `active_in_boss_fight`). Alle sieben Optionen der Ränge 1–4 sind spielbar.
13. Mit Rang 5 erscheint im Level-up-Pool die passende Meisterkarte (Korona, Splitterregen oder Flächenbrand), die anderen beiden nicht.
14. Umskillen ist außerhalb von Lauf/Bosskampf jederzeit kostenlos möglich; im Lauf ist der Baum gesperrt.
15. EP gibt es nur für Schaden/Kills des Feuerballs (inkl. seiner Meisterschafts-Effekte), Gutschrift auch bei Tod oder Abbruch.

**Technik**
16. Jeder Zahlenwert aus diesem PRD ist in einer `.tres` im Inspector änderbar (mit deutschem Tooltip) und wirkt ohne Codeänderung.
17. Ein neues Talent oder ein neuer Meisterschafts-Knoten mit vorhandenen Effekttypen lässt sich per `.tres` hinzufügen.
18. Die Normiert-Modus-Schalter existieren und werden an genau einer Stelle (`MetaProgression`) abgefragt.
19. Dev-Panels funktionieren nur im Debug-Build.
20. Projekt startet ohne Fehler/neue Warnungen, alle Tests laufen headless grün.

## 17. Umsetzungsreihenfolge

1. Code lesen (Abschnitt „Vor dem Start“), Test-Framework prüfen
2. **Teil A:** Resources `TalentDef`, `TalentTreeDef`, `TalentSettings`, `QualityConfig`, `QualityTierDef` + `.tres` mit Startwerten
3. Spielstand: Item-ID + Qualität in Inventar/Slots, Talente, Pity, Migration + Tests
4. `CraftingRoller` (Sparsam, Doppelguss, Qualität, Pity) + Tests, Einbau in den Herstellzyklus
5. Qualitäts-Bonus in der Endwert-Berechnung + Tests
6. UI Teil A: Talent-Tab, Rezeptkarte, Herstell-Moment/Pop-up, Inventar/Tooltip
7. Dev-Crafting-Panel → **Teil A ist hier einzeln spielbar und testbar**
8. **Teil B:** `source_ability_id` an allen Schadenstreffern, `MasteryTracker`, `MasteryCalc` + Tests
9. Resources Meisterschaft, Feuerball-Baum, Anbindung an die Fähigkeitswert-Berechnung
10. Behaviors Rang 2–4 (Explosion, Durchschlag, Brand, Bumerang, Sonnenfeuer, Splitterglut, Glutsamen)
11. Rang-5-Karten + `required_mastery_node` im `UpgradeRoller`
12. Ergebnis-Screen-Abschnitt, Meisterschafts-Screen mit Glyphe
13. Normiert-Modus-Schalter, Dev-Werkzeuge, Akzeptanzkriterien durchgehen

## 18. Offene Punkte / später

- Dungeon-Effekte für Kunstwerke (Konzept 6.1)
- Funkenfund mit der Überarbeitung der Item-Drops
- Runen-System, Grimoire, Meisterschaft weiterer Zauber
- Balancing aller Startwerte nach ersten Tests (insbesondere EP-Kurve und Pity-Schwelle – 10 ist ein Testwert)
