# PRD – Sockel & Prägen (Relikt-Grundsystem)

**Projekt:** TheEndboss – Godot 4.7.2 (GDScript)
**Bereich:** Items (Sockel), Formen-Inventar (Relikte im Lager), Juwelier (Prägen), Dungeon (Relikt-Wirkung)
**Stand:** 19.11.2026 · Version 1.0
**Gilt zusammen mit:** `00_PROJEKT_KONTEXT_TECHNIK.md`, `01_STAND_IMPLEMENTIERT.md`, `CLAUDE.md` im Spielordner (Coding Rules 1–12). Bei Abweichungen gilt der Code.
**Reihe:** Teil 3 von 4 – `PRD_Beute_Fortschrittskette.md` → `PRD_Verbrauchsgueter_Verbannen.md` → **dieses PRD** → `PRD_Relikte_Katalog.md`
**Voraussetzungen:** Beute-PRD (Truhen, Beute-Tabellen) und Verbrauchsgüter-PRD (`RunModifiers`) sind umgesetzt. `PRD_Crafting_Qualitaet_Kunstwerk.md` ist umgesetzt (Qualitätsstufen).

> **Pfade:** Code liegt unter `res://src/...`. Namen und Pfade hier sind Vorschläge – bestehende Strukturen erweitern (vor allem das Muster von Qualität/Kunstwerk: Instanz-Daten im `SaveData`, `ArtworkEffectSet` zu Laufbeginn), Abweichungen in der Zusammenfassung nennen.

---

## 0. Entscheidungen (Daniel, 19.11.2026)

| Thema | Entscheidung |
|---|---|
| Relikte | „Steine“ in den Größen **1×1** und **1×2**. Fallen aus Silber- und Gold-Truhen |
| Verwendung | Relikte werden **auf Items geprägt** und **verschwinden dabei**. Ungeprägt haben sie keine Wirkung |
| Sockel | **Alle Items** bekommen Sockel: **1 Sockel**, ab **Meisterwerk 2 Sockel** |
| 1×2-Relikte | brauchen **2 Sockel** (also ein Item ab Meisterwerk) und sind dafür stärker |
| Wirkung | **Nur im Dungeon**, nur wenn das Item im **aktiven Raster** liegt. Im Bosskampf zählen nur die Item-Werte (faire Bestzeiten) |
| Prägen | beim **Juwelier**, kostet Barren, gibt Juwelier-XP |
| Umprägen | Relikt gegen Kosten von einem Item auf ein anderes umziehen (Wurf bleibt erhalten) |
| Gleiche Relikte | wirken nur **einmal**, es zählt der **beste Wurf** |
| Werte | Relikte haben **gewürfelte Werte** in einem Bereich (z. B. +10 bis +20 %) |

---

## 1. Ziel

1. Ein neues, dauerhaftes Sammel- und Ausbau-Ziel: Relikte finden, gute Würfe jagen, auf die besten Items prägen.
2. Die Qualität bekommt mehr Gewicht: Meisterwerk und Kunstwerk öffnen den zweiten Sockel und damit die großen 1×2-Relikte.
3. Der Juwelier bekommt eine zweite Aufgabe neben Schmuck und Rahmen.
4. Dieses PRD baut das **Grundsystem** mit **drei Test-Relikten**. Die übrigen 15 Relikte kommen in `PRD_Relikte_Katalog.md`.

**Grundprinzip:** Keine Magic Numbers im Code, alle Werte in `.tres` mit deutschem `##`-Kommentar. Zufall nur über übergebenes RNG (Regel 5). Logik und Szenen getrennt (Regel 7).

---

## 2. Vor dem Start – bestehenden Code lesen

- **Qualität/Kunstwerk:** `ItemQuality`, `quality_config.tres`, `item_qualities`/`item_artwork_effects` im `SaveData`, `ArtworkEffectSet`, `GameState.get_active_artwork_effects()`, `ItemDestruction`, `save_content_check`, `error_codes.gd`. **Dieses PRD folgt genau diesem Muster.**
- **Formen-Inventar:** Item-Definitionen mit Formen, Instanz-IDs, Lager 12 × 12, aktives Raster 8 × 6, Drehen (R), Spiegeln (F), grün/rote Vorschau.
- **Item-Arten:** Woran erkennt der Code Schmuck, Schmiedeteile, Rahmen, Boss-Items (z. B. Warlock-Beute)?
- **Juwelier-Fenster:** Gruppen (Schmuck/Groß/Klein/Mehrfach), Infobox („i“), Herstell-Moment.
- **Verbessern-Fenster** (Rechtsklick): Upgrade und Zerstören.
- **Boss-Beute ins Lager:** Was passiert heute, wenn das Lager voll ist? Dieselbe Regel gilt für Relikte aus Truhen.
- **Dungeon-Start:** Übergabe von Endwerten, `ArtworkEffectSet` und `RunModifiers`. `AbilityStatCalc` (Schaden je Fähigkeit), Aufsammelradius, Anzahl Karten im Level-up.

---

## 3. Scope

**In Scope:** `RelicDef` + Würfe, Relikt-Instanzen im Lager, Sockel-Regeln für alle Items, Prägen/Umprägen/Leeren beim Juwelier, Wirkung im Dungeon über `RunModifiers`, Anzeige (Lager, Raster, Tooltip, Dungeon-Tab, Startbildschirm, Regeln-Fenster), Truhen-Drops, Spielstand + Migration, Dev-Werkzeuge, **3 Test-Relikte** (Glutsplitter, Magnetstein, Seherauge).

**Out of Scope:** die übrigen 15 Relikte (`PRD_Relikte_Katalog.md`), Relikt-Grafiken (hier gezeichnete Platzhalter), Relikte im Bosskampf, Qualität für die Schmiede (eigener Schalter aus dem Qualitäts-PRD; wird sie eingeschaltet, gilt die Sockel-Regel automatisch auch dort).

---

## 4. Relikte

### 4.1 `RelicDef`

```gdscript
class_name RelicDef
extends Resource

enum Size { ONE_BY_ONE, ONE_BY_TWO }
enum Tier { SELTEN, LEGENDAER, VERFLUCHT }
enum Category { FAEHIGKEIT, KARTEN, BEUTE, FLUCH, BUILD }

@export var id: StringName                         ## z. B. &"glutsplitter"
@export var display_name: String                   ## "Glutsplitter"
## Text mit Platzhaltern {w1}, {w2} … für die gewürfelten Werte (Reihenfolge = rolls)
@export_multiline var description: String
@export var icon: Texture2D                        ## null = gezeichneter Platzhalter (4.5)
@export var size: Size = Size.ONE_BY_ONE
@export var tier: Tier = Tier.SELTEN
@export var category: Category = Category.FAEHIGKEIT
## Gewürfelte Werte dieses Relikts
@export var rolls: Array[RelicRollDef] = []
## Was das Relikt bewirkt (lesen die gewürfelten Werte über roll_index)
@export var effects: Array[RelicEffect] = []
## Relikt wirkt nur, wenn diese Fähigkeit im Lauf aktiv ist (leer = immer). Z. B. &"feuerwelle"
@export var requires_ability: StringName = &""
```

```gdscript
class_name RelicRollDef
extends Resource
@export var label: String = "Schaden"             ## für Tooltip/Debug
@export var min_value: float = 0.10
@export var max_value: float = 0.20
## Rundung des Ergebnisses (0.01 = ganze Prozent bei Anteilen, 1 = ganze Zahlen)
@export var step: float = 0.01
## false, wenn ein kleinerer Wert besser ist (z. B. "jeder n-te Schuss", Fluch-Stärke)
@export var higher_is_better: bool = true
```

- Sockelbedarf: `ONE_BY_ONE` = 1 Sockel, `ONE_BY_TWO` = 2 Sockel (Funktion `RelicDef.socket_cost()`).
- Katalog: `res://src/config/relics/relic_catalog.tres` (Liste aller `RelicDef`), je Relikt eine `.tres` in `res://src/config/relics/defs/`.

### 4.2 Würfe und Wurf-Qualität

- Jede Relikt-Instanz speichert pro Roll einen **normierten Wert `t` (0–1)**, nicht die Zahl selbst. Angezeigt und verwendet wird `wert = snapped(lerp(min, max, t), step)` (bei `higher_is_better = false` entsprechend umgekehrt: `t = 1` ist der beste Wert).
  - Vorteil: Ändert Daniel später einen Bereich in der `.tres`, passen sich alle vorhandenen Relikte automatisch an – ohne Migration.
- **Wurf-Qualität** einer Instanz = Durchschnitt aller `t` (bei mehreren Rolls). Anzeige im Tooltip als „Wurf 82 %“ plus Farbbalken. Ein perfekter Wurf (≥ 98 %) bekommt einen kleinen Stern.
- Gewürfelt wird **beim Drop** (Lauf-RNG), gleichverteilt. Reine Funktion `RelicRoller.roll_instance(def, rng) -> PackedFloat32Array`.

### 4.3 Effekt-Bausteine

Relikte verändern den Lauf **ausschließlich über `RunModifiers`** (eingeführt im Verbrauchsgüter-PRD) oder über einen Verhaltens-Node. Dieses PRD baut beide Grundklassen.

```gdscript
class_name RelicEffect
extends Resource
## Welcher Roll-Wert benutzt wird (-1 = keiner, fester Wert in value)
@export var roll_index: int = 0
@export var value: float = 0.0
func resolve_value(rolls_t: PackedFloat32Array, def: RelicDef) -> float: ...
```

| Klasse | Felder | Wirkung |
|---|---|---|
| `RelicModifierEffect` | `target: Target` (Enum der `RunModifiers`-Felder), `ability_id: StringName` (nur bei fähigkeitsbezogenen Zielen) | Addiert den Wert auf ein `RunModifiers`-Feld |
| `RelicBehaviorEffect` | `behavior_scene: PackedScene`, `params: Resource` | Fügt dem Lauf einen Verhaltens-Node hinzu (wie `BehaviorEffect` bei den Upgrades). **Wird erst im Katalog-PRD benutzt**, hier nur Grundgerüst + Test |

`RunModifiers` bekommt in diesem PRD diese Felder (Standard neutral):

```gdscript
## Zusätzliche Karten pro Level-up
var extra_choices: int = 0
## Schadensbonus je Fähigkeit, ADD_PERCENT (0.15 = +15 %), Schlüssel = Fähigkeits-ID
var ability_damage_percent: Dictionary[StringName, float] = {}
## Aufsammelradius für EXP-Orbs (und Beute, falls im Feld), ADD_PERCENT
var pickup_radius_percent: float = 0.0
```

- `ability_damage_percent` und `pickup_radius_percent` fließen in **dieselbe** ADD_PERCENT-Summe wie die Upgrades (`AbilityStatCalc`, Upgrade-PRD 4.3): `× (1 + Σ Upgrades + Σ Relikte)`. Keine Multiplikation obendrauf.
- Relikt-Boni sind **Lauf-Boni**, keine Ausrüstungswerte – die Dungeon-Gewichtung (`dungeon_stat_weights.tres`) gilt für sie **nicht**.
- `extra_choices` erhöht `choices_per_level_up` für diesen Lauf. Obergrenze `max_choices_per_level_up` in `UpgradePoolConfig` (neu, Start 6). Das Overlay muss 5–6 Karten darstellen können (kleinere Karten oder zweite Zeile).

### 4.4 Gleiche Relikte

- Sind mehrere Instanzen **derselben `id`** im aktiven Raster geprägt, wirkt nur die mit der **höchsten Wurf-Qualität**. Die anderen werden im Dungeon-Tab als „doppelt – wirkt nicht“ angezeigt.
- **Verschiedene** Relikte mit demselben Ziel (z. B. zwei verschiedene Schadens-Relikte) addieren sich normal.

### 4.5 Relikt im Lager

- Relikte sind Instanzen im **Formen-Inventar**: 1×1 bzw. 1×2, drehbar (R).
- **Nur im Lager erlaubt.** Ins aktive Raster lassen sie sich nicht legen (rote Vorschau, Hinweis „Relikte wirken nur geprägt – präge sie beim Juwelier“).
- Tooltip: Name in Stufenfarbe, Stufe („Selten“, „Legendär“, „Verflucht“), Größe („1 Sockel“ / „2 Sockel“), Beschreibung mit den echten gewürfelten Zahlen und dem möglichen Bereich in Klammern („Feuerball +17 % Schaden (10–20 %)“), Wurf-Qualität, Zeile „Wirkt nur im Dungeon. Wird beim Prägen verbraucht.“, ggf. „Benötigt: Feuerwelle“.
- **Grafik:** gezeichneter Platzhalter – Edelstein-Form (1×1: Sechseck, 1×2: länglicher Kristall), Farbe nach Stufe: Selten `6a8cff`, Legendär `ffc23d`, Verflucht `e0464b`, leichter Glanz. Austauschbar über `RelicDef.icon`. Farben in `RelicVisualConfig`.
- **Lager voll beim Drop:** gleiche Regel wie bei Boss-Beute-Items (vorher lesen). Gibt es keine, landet das Relikt in einer Liste „Noch nicht abgelegt“ im Inventar-Fenster, aus der man es ins Lager zieht. Nichts geht verloren.
- Zerstören eines ungeprägten Relikts über das bestehende Zerstören (Rechtsklick).

---

## 5. Sockel

### 5.1 Regel

```gdscript
class_name SocketConfig
extends Resource
## Sockel je Qualitätsstufe (gilt für alle Items MIT Qualität, aktuell Schmuck)
@export var sockets_by_quality: Dictionary[int, int] = {
    ItemQuality.Tier.NORMAL: 1,
    ItemQuality.Tier.GOOD: 1,
    ItemQuality.Tier.FINE: 1,
    ItemQuality.Tier.MASTERWORK: 2,
    ItemQuality.Tier.ARTWORK: 2,
}
## Sockel für Ausrüstung OHNE Qualität (aktuell Schmiedeteile und Boss-Items)
@export var sockets_without_quality: int = 1
## Sockel für Rahmen
@export var sockets_frames: int = 0
```

- `res://src/config/relics/socket_config.tres`.
- Item-Definitionen bekommen `@export var socket_override: int = -1` (−1 = Regel oben, sonst feste Anzahl für dieses Item).
- **Die Sockelzahl wird nicht gespeichert**, sondern immer aus Item-Art + Qualität berechnet: reine Funktion `SocketRules.count_for(item_def, quality) -> int`. Damit haben **alle bestehenden Items** nach dem Update sofort Sockel, ohne Migration.
- Rahmen haben keine Sockel. **Stand Code 19.11.2026:** Qualität würfelt nur der Juwelier (`quality_enabled_skills = [JEWELCRAFTING]`); Boss-Beute vom Deathknight kann ab Stufe 3 „Gut“ haben. Items **mit** Qualität folgen der Qualitäts-Regel, Items **ohne** bekommen `sockets_without_quality`. Damit tragen **1×2-Relikte aktuell nur Meisterwerk- und Kunstwerk-Items** (praktisch Schmuck). Das ist gewollt – die großen Relikte bleiben etwas Besonderes. Kommt die Schmiede-Qualität (`docs/PRD_Schmiede_Kunstwerke.md`), gilt die Meisterwerk-Regel dort automatisch.

### 5.2 Gespeicherter Inhalt

- `SaveData.item_sockets: Dictionary[String, Array]` – Instanz-ID → Liste der geprägten Relikte in Sockel-Reihenfolge, je Eintrag `{ "relic_id": StringName, "rolls_t": PackedFloat32Array }`. Ein 1×2-Relikt ist **ein** Eintrag und belegt 2 Sockel.
- Prüfung beim Laden: unbekannte Instanz, unbekannte `relic_id`, mehr belegte Sockel als `count_for` erlaubt, Rahmen mit Relikt, `t` außerhalb 0–1 → eigene Fehlercodes in `error_codes.gd`.
- **Weniger Sockel nach Config-Änderung** (z. B. Daniel stellt Meisterwerk auf 1): Überzählige Relikte bleiben gespeichert, wirken aber nicht. Tooltip zeigt sie mit Warnsymbol „passt nicht mehr – umprägen“.

### 5.3 Anzeige an Items

- **Raster und Lager:** kleine Sockel-Punkte unten rechts im Item (leer = Umriss, belegt = gefüllt in Relikt-Stufenfarbe, 1×2 = zwei verbundene Punkte).
- **Tooltip:** Zeile „Sockel: ◆ Glutsplitter (Feuerball +17 %) · ◇ frei“, darunter grau „Relikte wirken nur im Dungeon“.
- **Bosskampf:** keine Anzeige von Relikten (sie wirken dort nicht).

---

## 6. Prägen beim Juwelier

### 6.1 Ablauf

Neuer Reiter **„Prägen“** im Juwelier-Fenster:

1. **Item wählen:** Liste aller Items mit mindestens einem Sockel (aktives Raster und Lager), mit Sockel-Punkten. Filter „nur mit freiem Sockel“.
2. **Relikt wählen:** Liste aller Relikte im Lager (Icon, Name, Wurf-Qualität). Relikte, die nicht passen (1×2 auf Item mit nur einem freien Sockel), sind ausgegraut mit Grund.
3. **Vorschau:** Item vorher/nachher, Kosten, XP.
4. **„Prägen“**: Kosten werden abgezogen, das Relikt verschwindet aus dem Lager, der Eintrag landet in `item_sockets`, Juwelier-XP wird gutgeschrieben. Kurzer Präge-Moment (Item blitzt in der Relikt-Farbe, Sound falls gesetzt).

### 6.2 Belegte Sockel

- **Überprägen:** Ist kein passender Sockel frei, kann der Spieler einen belegten Sockel wählen. Bestätigungsdialog: „Glutsplitter (Wurf 82 %) wird dabei zerstört.“ Danach wie Prägen.
- **Umprägen:** Aus einem belegten Sockel „Umprägen…“ wählen → Ziel-Item wählen (muss genug freie Sockel haben) → Kosten → Relikt zieht mit **unverändertem Wurf** um.
- **Leeren:** Sockel leeren, das Relikt wird zerstört (Bestätigungsdialog). Kostenlos.

### 6.3 Kosten und XP (Startwerte, `relic_imprint_config.tres`)

| Aktion | Selten | Legendär / Verflucht |
|---|---|---|
| Prägen | 5 Kupferbarren · 15 XP | 15 Kupferbarren · 40 XP |
| Umprägen | 10 Kupferbarren · 0 XP | 25 Kupferbarren · 0 XP |
| Leeren | kostenlos | kostenlos |

- Mindest-Juwelier-Level für den Reiter: `min_level = 1` (Config).
- Die Kosten sind als Liste `Array[LootEntryDef]`-ähnlicher Kostenposten angelegt, damit später Eisenbarren o. ä. hinzukommen können, ohne Codeänderung.

### 6.4 Verbessern und Zerstören von Items

- Item-Upgrade (Verbessern-Fenster) ändert nichts an Sockeln.
- **Zerstören eines Items mit Relikten:** Warnung „Dieses Item trägt 2 Relikte. Sie werden mit zerstört.“ mit Hinweis auf Umprägen. `ItemDestruction` entfernt `item_sockets` der Instanz.

### 6.5 Infobox

Die Juwelier-Infobox bekommt einen Abschnitt „Prägen“: Sockel-Regel (aus `SocketConfig` erzeugt: „1 Sockel, ab Meisterwerk 2“), Kosten, „Gleiche Relikte wirken nur einmal (bester Wurf)“, „Relikte wirken nur im Dungeon“.

---

## 7. Wirkung im Dungeon

- Zu Laufbeginn baut `GameState` ein **`RelicEffectSet`** (Domain, reine Daten) aus allen Items im **aktiven Raster** – gleiches Muster wie `ArtworkEffectSet`: `GameState.get_active_relics()`.
  - entdoppelt nach `id` (beste Wurf-Qualität, 4.4),
  - markiert Relikte mit `requires_ability` als „wartet“ – sie wirken ab dem Moment, in dem die Fähigkeit im Lauf aktiv wird (bei `RelicModifierEffect` zählt der Bonus dann ab diesem Zeitpunkt).
- `RunModifiersBuilder` addiert die Relikt-Effekte zu den Verbrauchsgütern. Der Dungeon bekommt wie bisher nur `RunModifiers` (+ Verhaltens-Nodes aus `RelicBehaviorEffect`).
- **Boss-Arena:** bekommt kein `RelicEffectSet`.
- Während eines Laufs ändert sich das Set nicht.

### 7.1 Anzeige

- **Dungeon-Startbildschirm, Bereich „Vorbereitung“:** Zeile „Aktive Relikte“ mit Icons (Hover = Tooltip). Doppelte/wartende ausgegraut mit Grund.
- **Dungeon-Tab-Fenster:** Abschnitt „Relikte“ unter den Kunstwerk-Effekten, mit echten Werten.
- **Regeln-Fenster:** neue Seite „Relikte“: Grundregeln (Sockel, Prägen, nur Dungeon, gleiche nur einmal) und alle Relikte aus dem Katalog mit Wertebereich. Erzeugt aus den Resources (Regel 12).
- **Info-Box des Dungeons:** „Deine Werte im Dungeon“ zeigt Relikt-Boni (z. B. „Karten pro Level-up 4 + 1“).

---

## 8. Die drei Test-Relikte

> **Namensänderung:** „Glutkern-Splitter“ heißt **Glutsplitter**, weil es den Kunstwerk-Effekt „Glutkern“ schon gibt.

| ID | Name | Größe | Stufe | Kategorie | Wurf | Effekt |
|---|---|---|---|---|---|---|
| `glutsplitter` | Glutsplitter | 1×1 | Selten | Fähigkeit | +10–20 % (Schritt 1 %) | `RelicModifierEffect` → `ability_damage_percent[&"fireball"]` |
| `magnetstein` | Magnetstein | 1×1 | Selten | Beute | +30–60 % (Schritt 5 %) | `RelicModifierEffect` → `pickup_radius_percent` (EXP-Orbs und Item-Drops, **nicht** Truhen) |
| `seherauge` | Seherauge | **1×2** | Legendär | Karten | fest +1 | `RelicModifierEffect` → `extra_choices` (`roll_index = -1`, `value = 1`) |

Texte: „Feuerball verursacht {w1} mehr Schaden.“ · „EXP-Orbs und Beute werden aus {w1} größerer Entfernung eingesammelt.“ · „Level-ups zeigen eine zusätzliche Karte.“

Damit sind beide Größen, ein Fähigkeits-Bonus, ein globaler Bonus und ein Level-up-Eingriff einmal abgedeckt.

---

## 9. Truhen-Drops

Erweiterung der Truhen aus dem Beute-PRD (zusätzlich zu Material und Verbrauchsgütern):

| Truhe | Relikt |
|---|---|
| Bronze | – |
| Silber | **35 %** ein Relikt aus `relic_pool_rare.tres` |
| Gold | **100 %** ein Relikt: 70 % aus `relic_pool_rare.tres`, 30 % aus `relic_pool_gold.tres` |

- Pools sind `LootTableDef`s mit `weighted`-Einträgen (Gewicht je Relikt, Start 1). In diesem PRD: Rare-Pool = Glutsplitter, Magnetstein; Gold-Pool = Seherauge. Das Katalog-PRD füllt die Pools.
- `LootGrant.grant(results)` bekommt die Kategorie **Relikt** (ID steht im `relic_catalog`): Sie erzeugt eine neue Instanz mit Wurf (4.2) und legt sie ins Lager (4.5).
- Im Truhen-Öffnungs-Moment erscheint das Relikt als größeres Icon mit Stufenfarbe; Legendär/Verflucht spielen `rare_drop` und leuchten.
- Die Info-Box des Dungeons zeigt bei den Truhen „kann Relikte enthalten“.

---

## 10. Spielstand

- Neu: `relic_rolls: Dictionary[String, PackedFloat32Array]` (Instanz-ID eines **ungeprägten** Relikts → Würfe), `item_sockets` (5.2).
- Relikt-Instanzen im Lager nutzen die bestehende Instanz-/Positions-Struktur des Formen-Inventars.
- Schema-Version +1, Migration idempotent: leere Dictionaries.
- Ladeprüfung siehe 5.2, zusätzlich: Relikt-Instanz im aktiven Raster → Fehlercode (wird beim Laden ins Lager verschoben, falls Platz, sonst in „Noch nicht abgelegt“).

---

## 11. Dev-Werkzeuge (nur Debug-Build)

- Debug-Item-Geber: Relikt X mit Wurf (Regler 0–100 %) ins Lager.
- Juwelier: „Prägen ohne Kosten“-Schalter.
- „Alle Sockel leeren“ für ein gewähltes Item.
- Dungeon-Tab: Debug-Zeile mit den rohen `RunModifiers`-Werten.

---

## 12. Tests (GUT, headless)

- `RelicRoller`: `t` in 0–1; Wert = `lerp` + `step`; `higher_is_better = false` dreht um; fester Seed = gleiches Ergebnis; Bereichsänderung in der Config ändert den angezeigten Wert ohne Migration.
- `SocketRules.count_for`: Normal/Gut/Erlesen 1, Meisterwerk/Kunstwerk 2, ohne Qualität 1, Rahmen 0, `socket_override` gewinnt.
- Prägen: 1×1 in freien Sockel; 1×2 nur bei 2 freien Sockeln; Kosten und XP; Relikt verschwindet aus dem Lager; Überprägen zerstört das alte; Umprägen behält den Wurf und verlangt genug Sockel am Ziel; Leeren zerstört.
- Zerstören eines Items entfernt seine Sockel-Einträge.
- `RelicEffectSet`: nur aktives Raster; Lager zählt nicht; gleiche `id` → nur bester Wurf; verschiedene Relikte addieren; `requires_ability` wartet.
- `RunModifiersBuilder`: Relikte + Verbrauchsgüter addieren; Glutsplitter landet in derselben ADD_PERCENT-Summe wie Glühende Macht (Beispiel: +15 % Upgrade + 17 % Relikt = × 1,32); Dungeon-Gewichtung wird **nicht** auf Relikt-Boni angewendet; Seherauge erhöht die Karten, `max_choices_per_level_up` begrenzt.
- Boss-Arena erhält keine Relikt-Effekte.
- Relikt ins aktive Raster legen ist nicht möglich.
- Truhen: Silber 35 %, Gold 100 % mit 70/30 (statistisch mit festem Seed, ±2 %).
- Spielstand: Migration, jeder Ablehnungsfall, überzählige Relikte nach Config-Änderung wirken nicht.

---

## 13. Abnahmekriterien

1. Jedes Item zeigt seine Sockel: 1 Sockel, Meisterwerk und Kunstwerk 2, Rahmen keine. Bestehende Items haben nach dem Update sofort Sockel.
2. Silber- und Gold-Truhen geben Relikte laut Tabelle; sie liegen mit gewürfeltem Wert im Lager, als 1×1- oder 1×2-Stein, drehbar, nicht ins aktive Raster legbar.
3. Der Tooltip eines Relikts zeigt Stufe, Größe, gewürfelten Wert mit Bereich und Wurf-Qualität.
4. Beim Juwelier lassen sich Relikte prägen (Kosten, XP, Relikt verschwindet), überprägen (altes zerstört, mit Warnung), umprägen (Wurf bleibt) und leeren.
5. Ein 1×2-Relikt passt nur auf ein Item mit zwei freien Sockeln.
6. Geprägte Relikte wirken im Dungeon, wenn das Item im aktiven Raster liegt – im Lager und im Bosskampf nicht.
7. Glutsplitter erhöht den Feuerball-Schaden, Magnetstein den Aufsammelradius, Seherauge die Kartenzahl im Level-up – sichtbar im Spiel und im Dungeon-Tab.
8. Zwei gleiche Relikte wirken einmal (bester Wurf), der Rest ist als „doppelt“ markiert.
9. Zerstören eines Items warnt vor geprägten Relikten und entfernt sie.
10. Regeln-Fenster und Juwelier-Infobox erklären Sockel, Prägen und Relikte mit Zahlen aus den Configs.
11. Alle Werte in `.tres`, alte Spielstände laden fehlerfrei, `tools/check.ps1` grün.

---

## 14. Etappen für Claude Code

Nach jeder Etappe `tools/check.ps1` grün, Commit, kurzer Bericht, **Stopp**. Logik und Szenen in getrennten Commits.

| # | Etappe | Inhalt | Prüfpunkt im Spiel |
|---|---|---|---|
| 1 | **Daten** | `RelicDef`, `RelicRollDef`, `RelicEffect`-Klassen, Katalog, `SocketConfig`, `SocketRules`, `RelicRoller`, Spielstand + Migration + Ladeprüfung | Alter Spielstand lädt, nichts sichtbar verändert |
| 2 | **Relikte im Lager** | Instanzen, Formen, Platzhalter-Grafik, Tooltip, Sperre fürs aktive Raster, Dev-Geber | Relikte per Dev-Geber ins Lager, drehen, Tooltip prüfen |
| 3 | **Sockel an Items** | Sockel-Punkte in Raster/Lager, Tooltip-Zeilen | Meisterwerk-Ring zeigt 2 Sockel, Kupferhut 1, Rahmen 0 |
| 4 | **Prägen** | Juwelier-Reiter, Prägen/Überprägen/Umprägen/Leeren, Kosten/XP, Zerstören-Warnung, Infobox | Glutsplitter auf Ring prägen, umprägen, leeren |
| 5 | **Wirkung** | `RelicEffectSet`, `RunModifiers`-Felder, Anbindung `AbilityStatCalc`/Aufsammelradius/Kartenzahl, 3 Test-Relikte, Anzeigen (Start, Tab, Regeln) | Feuerball trifft härter, Radius größer, 5 Karten mit Seherauge |
| 6 | **Truhen & Abschluss** | Relikt-Pools, Truhen-Drops, Öffnungs-Moment, Patchnotes, `01_STAND_IMPLEMENTIERT.md` | Silber-/Gold-Truhen per Dev-Werkzeug öffnen, Relikte erscheinen |

---

## 15. Offen / später

- Echte Relikt-Grafiken (Edelstein-Sprites in drei Farben, zwei Größen).
- Qualität für die Schmiede einschalten → Schmiedeteile bekommen ebenfalls 2 Sockel ab Meisterwerk.
- Boss-Items: aktuell 1 Sockel. Falls Boss-Items später ein eigenes Verbesserungs-System bekommen, kann es Sockel freischalten (`socket_override`).
- Relikte im Bosskampf: bewusst nein (faire Bestzeiten). Falls gewünscht, eigener Schalter pro Relikt.
- Begrenzung, wie oft ein Item im aktiven Raster liegen darf (offen aus dem Seelenhirte-PRD) – betrifft Relikte nicht direkt, weil gleiche Relikte ohnehin nur einmal wirken.
