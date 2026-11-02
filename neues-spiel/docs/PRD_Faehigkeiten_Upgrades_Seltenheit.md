# PRD – Fähigkeiten-Upgrades mit Seltenheit, Verschmelzung & Dungeon-Regeln (Godot 4)

**Projekt:** TheEndboss – Godot 4.7 (GDScript)
**Bereich:** Dungeon-Modus – Level-up-Upgrades, Ausrüstungs-Balance im Dungeon, Heilungsreduktion durch den Magier-Strahl, Dungeon-Info-Box
**Grundlage:** `KONZEPT_Faehigkeiten_Upgrades.md` (v2). Bei Widersprüchen gilt **dieses PRD**.
**Voraussetzungen:**
- Dungeon-Modus ist umgesetzt (Auto-Feuer, EXP-Orbs, Level-up-Auswahl, Feuerball als Start-Fähigkeit).
- **Feuermantel** und **Feuerwelle** existieren bereits als Upgrades/Fähigkeiten im Spiel.
- Der **Magier mit Strahl** existiert bereits im Dungeon.
- **Gegner-Drops existieren bereits** (aktuell Kupfererz und Kupferbarren). Die Info-Box liest sie aus dem bestehenden Drop-System.
- PRD „Dungeon-Skalierung“: Für die Info-Box (Abschnitt 11) werden `DungeonDef`, `DungeonDB`, Affixe und Modifikatoren genutzt. **Ist das Skalierungs-PRD noch nicht umgesetzt**, zeigt die Info-Box nur die Bereiche, deren Daten existieren (siehe 11.4). Dieses PRD darf **nicht** auf das Skalierungs-PRD warten.
**Stand:** 02.11.2026 · Version 1.1 (ersetzt 1.0: echte Drops in der Info-Box, Heilungsreduktion durch Magier-Strahl)

---

## 1. Ziel

1. Das Level-up im Dungeon bietet **3 Karten** aus einem Upgrade-Pool. Jede Karte hat eine **Seltenheit**: **Normal**, **Selten**, **Legendär** (plus Sonderform **Verschmelzung**).
2. Upgrades sind **nicht an den Feuerball gebunden**, sondern an **Tags** der Fähigkeiten. Wechselt später die Start-Fähigkeit, funktioniert der Pool weiter.
3. v1 liefert **11 Upgrades + 1 Verschmelzung** (Abschnitt 6–9), darunter die vorhandenen Fähigkeiten Feuermantel und Feuerwelle.
4. **Ausrüstung wirkt im Dungeon, aber gewichtet.** Lebensraub wird gezielt gebremst, und der **Magier-Strahl halbiert die Heilung**, damit Dungeons mit gutem Gear nicht trivial werden (Abschnitt 10).
5. **Transparenz für Spieler:** Eine **Dungeon-Info-Box** zeigt per Hover die Regeln des Dungeons, die Gegner mit ihren Effekten, die Elite-Affixe und die echten Drops (Abschnitt 11).

**Grundprinzip (wie in allen PRDs):** Keine Magic Numbers im Code. Jeder Wert steht in einer **`.tres`-Resource**, ist im **Inspector** bearbeitbar und hat einen deutschen `##`-Doc-Kommentar (Einheit + Beispiel). Ein neues Upgrade = neue `.tres` anlegen, ohne Codeänderung, solange es vorhandene Effekttypen nutzt.

**Vor dem Start:** Bestehenden Code lesen:
- Wie ist das Level-up heute gebaut (Overlay-Szene, Auswahl-Logik, Pause)? Wie sind „Doppelschuss“ und „Cooldown-Reduktion“ abgebildet?
- Wie sind **Feuermantel** und **Feuerwelle** umgesetzt (Szenen, Skripte, Werte, Stufen)? Ihr Verhalten und ihre Optik bleiben erhalten, sie werden nur ins neue System eingehängt.
- Wie berechnet der Dungeon die effektiven Fähigkeitswerte (Charakter-Endwerte + Upgrades)? Wo wird Lebensraub angewendet, wo Regeneration?
- Wie ist der **Magier-Strahl** umgesetzt (Treffer-Erkennung, Trefferintervall)? Dort wird die Heilungsreduktion angehängt (10.3).
- Wie ist das **Drop-System** aufgebaut (wo sind Drop-Tabellen definiert: pro Gegner, pro Dungeon? Chancen, Mengen, Items wie Kupfererz/Kupferbarren)? Die Info-Box liest genau diese Daten (11.3).
- Gibt es bereits `DungeonDef`/`DungeonDB`, Affixe, Modifikatoren (Skalierungs-PRD)?
- Gibt es bereits ein Test-Framework (GUT/gdUnit4)?

**Bestehende Strukturen und Namenskonventionen erweitern statt parallel neu bauen.** Die Namen hier sind Vorschläge. Abweichungen kurz in der Zusammenfassung nennen.

---

## 2. Scope

### In Scope
- Upgrade-Datenmodell als Resources (`UpgradeDef` + Effekt-Resources) inkl. Tags
- Ziehlogik mit Seltenheit, Mitleids-Zähler (Pity), Limits, Verschmelzung, Ersatzkarten – als reine, getestete Funktion
- Level-up-Overlay mit 3 Karten, Seltenheits-Rahmen, Stufenanzeige, Legendär-Effekt
- HUD-Leiste mit allen gewählten Upgrades
- v1-Upgrades: Glühende Macht, Schnellzauber, Weite Flammen, Magnetismus, Glutherz, Feuermantel, Feuerwelle, Mehrfachschuss, Funkenseelen, Phönixasche + Verschmelzung **Feuersturm**
- Migration der bisherigen Optionen „Doppelschuss“ → Mehrfachschuss, „Cooldown-Reduktion 50 %“ → Schnellzauber 10 %
- Dungeon-Gewichtung der Ausrüstungswerte, Lebensraub-Regeln (Gewichtung, Koeffizient pro Fähigkeit, Heil-Obergrenze)
- **Heilungsreduktion „Geisterbrand“:** Treffer durch den Magier-Strahl reduzieren 5 s lang jede Heilung um 50 %, mit HUD-Anzeige
- Dungeon-Info-Box (Hover-Tooltip, anpinnbar) auf Dungeon-Auswahl und Start-Screen, dieselbe Ansicht im Pause-Menü; Drops aus dem bestehenden Drop-System
- Dev-Werkzeuge: Upgrade direkt geben, Level-up auslösen (nur Debug-Build)

### Out of Scope (später, Konzept-Doc)
- Weitere Katalog-Upgrades (Glutspur, Springende Flamme, Entzünden, Meteorschauer, Leichenzünder, Pfeilfresser, Fokus-Haltung, Hitzeschild, Sonnenkern, Spiegelglut, Letzter Funke, Schicksalsfaden) – das System muss sie aber ohne Umbau aufnehmen können
- Weitere Verschmelzungen
- Prozentschaden von Gegnerangriffen
- Elite-Affix „Verderbt“, Modifikator „Blutmond“, Normiert-Modus – nur als Ideen im Konzept (die Heilungsreduktion aus 10.3 ist aber so gebaut, dass ein Affix sie später wiederverwenden kann)
- Ausrüstung mit Dungeon-Effekt (Items, die den Upgrade-Pool verändern)
- Änderungen am Drop-System selbst (neue Items, Chancen, Drop-Skalierung pro Stufe) – die Info-Box liest es nur aus
- Meta-Progression, Speicherung gewählter Upgrades (Upgrades gelten nur im Lauf)

---

## 3. Begriffe

| Begriff | Bedeutung |
|---|---|
| **Upgrade** | Eine Karte im Level-up. Typ: neue Fähigkeit, Verbesserung oder Passiv. |
| **Stufe (Stack)** | Wie oft ein Upgrade in diesem Lauf gewählt wurde (1 … `max_stacks`). Nicht verwechseln mit Dungeon-Stufe (Tier). |
| **Seltenheit** | `NORMAL`, `SELTEN`, `LEGENDAER`, `VERSCHMELZUNG` |
| **Tag** | Eigenschaft einer Fähigkeit: `projektil`, `flaeche`, `feuer`, `aura`, `bewegung` |
| **Start-Fähigkeit** | Die im Spiel gewählte Fähigkeit, mit der der Lauf beginnt (aktuell Feuerball) |
| **Pity** | Zähler: Level-ups ohne angebotene legendäre Karte |
| **Dungeon-Gewichtung** | Faktor, mit dem ein Ausrüstungsbonus im Dungeon zählt |
| **Lebensraub-Koeffizient** | Faktor pro Fähigkeit, wie stark ihre Treffer Lebensraub auslösen |
| **Geisterbrand** | Debuff durch den Magier-Strahl: −50 % Heilung für 5 s |

---

## 4. Datenmodell

### 4.1 Fähigkeiten bekommen Tags

Jede Dungeon-Fähigkeit (Feuerball, Feuermantel, Feuerwelle, Feuersturm, Funken) bekommt in ihrer bestehenden Definition (bzw. einer neuen `AbilityDef`-Resource, falls es noch keine gibt):

```gdscript
## Tags dieser Fähigkeit, z. B. [&"projektil", &"feuer"]
@export var tags: Array[StringName] = []
## Wie stark Treffer dieser Fähigkeit Lebensraub auslösen. 1.0 = voll, 0.1 = 10 %, 0 = gar nicht
@export_range(0.0, 1.0, 0.05) var lifesteal_coefficient: float = 1.0
```

Vorgaben v1:

| Fähigkeit | Tags | Lebensraub-Koeffizient |
|---|---|---|
| Feuerball (inkl. Mehrfachschuss-Projektile) | `projektil`, `feuer` | 1.0 |
| Feuermantel (Ticks) | `aura`, `flaeche`, `feuer` | 0.1 |
| Feuerwelle | `flaeche`, `feuer` | 0.3 |
| Feuersturm – Ticks / Puls | `aura`, `flaeche`, `feuer` | 0.1 / 0.3 |
| Funkenseelen-Funke | `projektil`, `feuer` | 0.0 |
| Phönix-Explosion | `flaeche`, `feuer` | 0.0 |

> Der Funke trägt `projektil`, damit er von *Glühende Macht* profitiert. *Mehrfachschuss* wirkt aber **nur auf Fähigkeiten mit `can_receive_extra_projectiles = true`** (Feuerball ja, Funke nein), sonst gäbe es eine Kettenreaktion an Projektilen. Feld zusätzlich in der Fähigkeitsdefinition, Default `false`, beim Feuerball `true`.

### 4.2 `UpgradeDef`

```gdscript
class_name UpgradeDef
extends Resource

enum Rarity { NORMAL, SELTEN, LEGENDAER, VERSCHMELZUNG }
enum Kind { NEUE_FAEHIGKEIT, VERBESSERUNG, PASSIV }

@export var id: StringName
@export var display_name: String
## Kartentext. Platzhalter {wert} wird durch den Wert der nächsten Stufe ersetzt (siehe 4.4)
@export_multiline var description: String
@export var icon: Texture2D
@export var rarity: Rarity = Rarity.NORMAL
@export var kind: Kind = Kind.VERBESSERUNG
## Max. Wahlen pro Lauf
@export_range(1, 20) var max_stacks: int = 1
## Mind. eine aktive Fähigkeit muss einen dieser Tags haben. Leer = keine Voraussetzung
@export var required_tags: Array[StringName] = []
## Erst ab diesem Spieler-Level im Lauf ziehbar
@export var min_player_level: int = 1
## Relative Häufigkeit innerhalb seiner Seltenheit (2.0 = doppelt so oft wie 1.0)
@export var weight: float = 1.0
## Effekte je Stufe. Index 0 = Stufe 1. Hat das Array weniger Einträge als max_stacks,
## wird der letzte Eintrag für die restlichen Stufen wiederholt.
@export var effects_per_stack: Array[UpgradeEffect] = []

@export_group("Nur Verschmelzung")
## Diese Upgrades müssen auf max_stacks sein. Sie werden durch die Verschmelzung ersetzt.
@export var fusion_requires: Array[UpgradeDef] = []
```

### 4.3 Effekt-Resources

Gemeinsame Basis `UpgradeEffect extends Resource`. v1-Typen:

| Klasse | Felder | Wirkung |
|---|---|---|
| `StatEffect` | `stat: StringName`, `mode: ADD_PERCENT \| MULTIPLY \| ADD_FLAT`, `value: float`, `tag_filter: Array[StringName]` | Ändert einen Laufwert. `stat` ∈ `damage`, `cooldown`, `area`, `pickup_radius`, `hp_regen`, `projectile_speed`. `tag_filter` leer = alle Fähigkeiten. |
| `ExtraProjectilesEffect` | `count: int`, `angle_offset_deg: float`, `damage_multiplier: float` | Zusatzprojektile für Fähigkeiten mit `can_receive_extra_projectiles` |
| `GrantAbilityEffect` | `ability_scene: PackedScene`, `ability_level_data: Resource` | Neue Fähigkeit hinzufügen bzw. ihre Stufe erhöhen |
| `HealEffect` | `percent_of_missing_hp: float` | Sofortheilung beim Wählen |
| `BehaviorEffect` | `behavior_scene: PackedScene`, `params: Resource` | Sonderverhalten als eigener Node (Funkenseelen, Phönixasche, Feuersturm) |

**Rechenregeln:**
- `ADD_PERCENT`: alle Stufen werden **addiert**, dann einmal angewendet (`× (1 + Σ)`). Für Schaden, Fläche, Aufsammelradius – verhindert exponentielles Wachstum.
- `MULTIPLY`: jede Stufe multipliziert (`× value`). Für Cooldown (`value = 0.9` → −10 %).
- Grenzen aus `dungeon_settings.tres` gelten danach: `min_cooldown_multiplier` (Default 0.25), `max_additional_projectiles` (Default 8). Gibt es die Datei noch nicht (Skalierungs-PRD nicht umgesetzt), legt dieses PRD die beiden Felder in `upgrade_pool_config.tres` an und das Skalierungs-PRD übernimmt sie später.
- Die Berechnung der effektiven Fähigkeitswerte bleibt eine **reine Funktion** (bestehende Funktion erweitern, z. B. `AbilityStatCalc.compute(ability, final_stats, run_upgrades, settings)`), unit-getestet.

### 4.4 Kartentext
`description` darf `{wert}` enthalten. Jede Effekt-Resource liefert über `func describe_value(stack: int) -> String` den Anzeigewert (z. B. „+15 %“, „−10 %“). So bleibt der Kartentext automatisch richtig, wenn Daniel einen Wert im Inspector ändert.

### 4.5 `UpgradePoolConfig` (`res://data/dungeon/upgrades/upgrade_pool_config.tres`)

```gdscript
class_name UpgradePoolConfig
extends Resource
## Alle Upgrades im Pool dieses Spiels (Reihenfolge egal)
@export var upgrades: Array[UpgradeDef] = []
## Karten pro Level-up
@export_range(1, 6) var choices_per_level_up: int = 3

@export_group("Seltenheit – Ziehchancen pro Karte")
## Relative Gewichte, werden auf 100 % normiert
@export var weight_normal: float = 75.0
@export var weight_selten: float = 22.0
@export var weight_legendaer: float = 3.0
## Legendäre Karten erst ab diesem Spieler-Level im Lauf
@export var legendary_min_player_level: int = 5
## Max. gewählte legendäre Upgrades pro Lauf (Verschmelzungen zählen nicht)
@export var max_legendary_per_run: int = 2
## Nach so vielen Level-ups ohne angebotene legendäre Karte ist eine garantiert. 0 = aus
@export var pity_after_level_ups: int = 15

@export_group("Limits")
## Max. gleichzeitig aktive Fähigkeiten inkl. Start-Fähigkeit
@export var max_active_abilities: int = 4
## Verschmelzungs-Karte ist garantiert, sobald die Bedingung erfüllt ist
@export var fusion_guaranteed: bool = true

@export_group("Ersatzkarten (wenn nichts mehr ziehbar ist)")
@export var filler_upgrades: Array[UpgradeDef] = []

@export_group("Darstellung")
@export var color_normal: Color = Color("c8c8c8")
@export var color_selten: Color = Color("6a8cff")
@export var color_legendaer: Color = Color("ffc23d")
@export var color_verschmelzung: Color = Color("ff6a2b")
## Sound beim Erscheinen einer legendären/Verschmelzungs-Karte (leer = kein Sound)
@export var legendary_sound: AudioStream
```

---

## 5. Ziehlogik

Reine, statische Funktion – kein Szenenbaum-Zugriff:

```gdscript
class_name UpgradeRoller
static func roll(state: RunUpgradeState, config: UpgradePoolConfig, rng: RandomNumberGenerator) -> Array[UpgradeDef]
```

`RunUpgradeState` (`RefCounted`): Spieler-Level, gewählte Upgrades mit Stufen, aktive Fähigkeiten + deren Tags, Anzahl gewählter Legendärer, Pity-Zähler, bereits verbrauchte Einmal-Upgrades.

**Ziehbar** ist ein Upgrade, wenn:
- Stufe < `max_stacks`,
- `min_player_level` erreicht,
- `required_tags` erfüllt (mind. eine aktive Fähigkeit hat einen der Tags),
- bei `NEUE_FAEHIGKEIT`, die noch nicht aktiv ist: `max_active_abilities` nicht erreicht,
- es nicht durch eine gewählte Verschmelzung ersetzt wurde,
- bei `LEGENDAER`: Spieler-Level ≥ `legendary_min_player_level` und `max_legendary_per_run` nicht erreicht,
- bei `VERSCHMELZUNG`: alle `fusion_requires` auf `max_stacks`.

**Ablauf:**
```
karten = []
1. Verschmelzung ziehbar und fusion_guaranteed → als erste Karte setzen
2. Pity erreicht (pity_counter ≥ pity_after_level_ups) und ein Legendär ziehbar → eine legendäre Karte setzen
3. Restliche Plätze bis choices_per_level_up:
   a. Seltenheit würfeln (Gewichte; Legendär-Gewicht = 0, wenn kein Legendär ziehbar)
   b. Aus dieser Seltenheit gewichtet ein ziehbares Upgrade wählen, das noch nicht in karten ist
   c. Topf leer → nächstniedrigere Seltenheit versuchen, dann nächsthöhere
   d. Gar nichts ziehbar → Ersatzkarte (filler_upgrades, ohne Duplikat)
4. pity_counter: enthält karten eine LEGENDAER-Karte → 0, sonst +1
```
- Reihenfolge der Karten im Overlay: Verschmelzung/Legendär links, dann Selten, dann Normal.
- Weniger ziehbare Upgrades als Plätze → weniger Karten anzeigen statt Duplikate.
- Alle Zufallsentscheidungen über das **eine** `RandomNumberGenerator` des Laufs (wie im Skalierungs-PRD, Debug-Seed möglich).

**Wählen** (`RunUpgradeState.apply(upgrade)`): Stufe +1, Effekte der neuen Stufe anwenden. Bei Verschmelzung: die `fusion_requires`-Upgrades und ihre Fähigkeits-Nodes entfernen, Verschmelzungs-Fähigkeit hinzufügen (zählt als **ein** Fähigkeitsplatz – es werden also zwei Plätze zu einem).

---

## 6. v1-Upgrades: Normal

Jedes Upgrade = eine `.tres` in `res://data/dungeon/upgrades/`. Alle Werte = Startwerte.

| ID | Name | Typ | Effekt pro Stufe | Max. | Voraussetzung | Kartentext (Vorschlag) |
|---|---|---|---|---|---|---|
| `gluehende_macht` | Glühende Macht | Verbesserung | `StatEffect damage ADD_PERCENT 0.15` | 5 | – | „Alle Fähigkeiten verursachen {wert} Schaden.“ |
| `schnellzauber` | Schnellzauber | Verbesserung | `StatEffect cooldown MULTIPLY 0.90` | 5 | – | „Abklingzeit aller Fähigkeiten {wert}.“ |
| `weite_flammen` | Weite Flammen | Verbesserung | `StatEffect area ADD_PERCENT 0.20`, `tag_filter [flaeche, aura]` | 3 | `flaeche` oder `aura` | „Flächeneffekte werden {wert} größer.“ |
| `magnetismus` | Magnetismus | Passiv | `StatEffect pickup_radius ADD_PERCENT 0.30` | 3 | – | „EXP-Orbs werden aus {wert} größerer Entfernung eingesammelt.“ |
| `glutherz` | Glutherz | Passiv | `HealEffect 0.25` + `StatEffect hp_regen ADD_FLAT 0.2` | 3 | – | „Heilt sofort 25 % deines fehlenden Lebens. +0,2 Leben/s.“ |
| `feuermantel` | Feuermantel | Neue Fähigkeit | `GrantAbilityEffect` (bestehende Feuermantel-Fähigkeit) | 5 | – | Stufe 1: „Ein Flammenring umgibt dich.“ / ab St. 2: Text der Stufe |
| `feuerwelle` | Feuerwelle | Neue Fähigkeit | `GrantAbilityEffect` (bestehende Feuerwelle) | 5 | – | Stufe 1: „Sendet regelmäßig eine Flammenwelle aus.“ |

**Glutherz gibt bewusst kein +max. Leben** (Ausrüstungs-Leben soll sich nicht mit Lauf-Leben stapeln, Abschnitt 10). Die Sofortheilung von Glutherz wird durch *Geisterbrand* (10.3) ebenfalls halbiert.

**Feuermantel & Feuerwelle – Stufen:** Die bestehenden Werte sind Stufe 1. Je Fähigkeit eine Stufen-Resource `ability_levels/feuermantel_levels.tres` mit einem Eintrag pro Stufe (Schaden, Radius, Tickrate bzw. Intervall, Rückstoß). Vorschlag:

| Stufe | Feuermantel | Feuerwelle |
|---|---|---|
| 1 | bestehende Werte | bestehende Werte |
| 2 | Radius +20 % | Schaden +25 % |
| 3 | Schaden +30 % | Intervall −15 % |
| 4 | Tickrate +25 % | Radius +25 % |
| 5 | Gegner im Mantel nehmen +10 % Schaden von allem | zweite Welle 0,4 s nach der ersten |

Kartentext ab Stufe 2 zeigt, was die nächste Stufe bringt (`level_description` je Stufeneintrag).

## 7. v1-Upgrades: Selten

| ID | Name | Typ | Effekt | Max. | Voraussetzung |
|---|---|---|---|---|---|
| `mehrfachschuss` | Mehrfachschuss | Verbesserung | `ExtraProjectilesEffect count 2, angle 30°, damage 1.0` | 2 | eine Fähigkeit mit `can_receive_extra_projectiles` |
| `funkenseelen` | Funkenseelen ★ | Passiv | `BehaviorEffect` (Abschnitt 7.1) | 3 | – |

**Mehrfachschuss Stufe 2:** insgesamt 4 Zusatzprojektile, gleichmäßig verteilt im Fächer ±30° und ±60° (Winkel aus der `.tres`). Ersetzt den bisherigen „Doppelschuss“.

### 7.1 Funkenseelen

Jeder eingesammelte EXP-Orb schießt einen Funken auf den nächsten Gegner.

```gdscript
class_name FunkenseelenParams
extends Resource
## Schaden des Funkens in Anteil des effektiven Start-Fähigkeits-Schadens (0.4 = 40 %)
@export var damage_ratio: float = 0.4
## Funken pro eingesammeltem Orb, je Stufe (Index 0 = Stufe 1)
@export var sparks_per_orb: PackedInt32Array = [1, 2, 2]
## Durchschlag je Stufe (0 = trifft nur ein Ziel)
@export var pierce: PackedInt32Array = [0, 0, 1]
## Fluggeschwindigkeit in px/s
@export var speed_px: float = 600.0
## Max. Zielsuch-Reichweite in px
@export var range_px: float = 500.0
## Max. gleichzeitig fliegende Funken (Performance-Schutz bei vielen Orbs)
@export var max_active_sparks: int = 40
## Optik
@export var spark_color: Color = Color("ffd25a")
@export var trail_length: int = 8
```

- Funke startet am Spieler, sucht das nächste Ziel (bestehende Targeting-Funktion), fliegt mit Schweif (`Line2D` oder kleine `GPUParticles2D`), kurzer heller Blitz am Spieler beim Einsammeln.
- Kein Ziel in Reichweite → kein Funke.
- Krit wirkt, Lebensraub nicht (Koeffizient 0).
- Funken aus dem Pool (Objekt-Pooling), `max_active_sparks` nicht überschreiten.

## 8. v1-Upgrade: Legendär

### 8.1 Phönixasche (`phoenixasche`)

Max. 1, `LEGENDAER`, `BehaviorEffect`.

```gdscript
class_name PhoenixParams
extends Resource
## Leben nach der Wiederbelebung in Anteil des max. Lebens
@export var revive_hp_ratio: float = 0.5
## Unverwundbarkeit nach der Wiederbelebung, in Sekunden
@export var invulnerable_sec: float = 1.5
## Explosionsradius in px
@export var explosion_radius_px: float = 250.0
## Explosionsschaden in Anteil des effektiven Start-Fähigkeits-Schadens (3.0 = 300 %)
@export var explosion_damage_ratio: float = 3.0
## Zeitlupe für die Dauer der Wiederbelebungs-Animation (1 = keine)
@export var slowmo_time_scale: float = 0.4
@export var slowmo_duration_sec: float = 0.6
```

- Fällt das Leben auf 0, stirbt der Spieler **nicht**, solange Phönixasche unverbraucht ist: Zeitlupe, Explosion um den Spieler (Ring + Partikel, Orange/Gold), Leben auf `revive_hp_ratio`, Unverwundbarkeit (Sprite blinkt).
- Die Wiederbelebung ist **keine Heilung** im Sinne von 10.3: Sie wird durch Geisterbrand **nicht** reduziert und entfernt einen aktiven Geisterbrand.
- Danach ist das Upgrade verbraucht: HUD-Icon ausgegraut, Upgrade bleibt im Pool gesperrt.
- Der Tod-Check des Dungeons fragt vor dem Laufende ein Signal/Callback ab (z. B. `player_would_die` → Listener darf abfangen). Kein Sonderfall direkt im Spieler-Skript.

## 9. Verschmelzung: Feuersturm (`feuersturm`)

**Bedingung:** Feuermantel **und** Feuerwelle auf Stufe 5 → Karte garantiert beim nächsten Level-up (Rahmen `color_verschmelzung`, Label „VERSCHMELZUNG“).
**Wirkung:** Ersetzt beide Fähigkeiten durch eine.

```gdscript
class_name FeuersturmParams
extends Resource
@export_group("Wirbel (Dauerschaden)")
## Radius in px (vor area-Upgrades)
@export var radius_px: float = 140.0
## Schaden pro Tick in Anteil des Feuermantel-Schadens auf Stufe 5 (1.5 = 150 %)
@export var tick_damage_ratio: float = 1.5
@export var tick_interval_sec: float = 0.4
## Gegner im Wirbel nehmen so viel mehr Schaden von allem (0.15 = +15 %)
@export var vulnerability_bonus: float = 0.15

@export_group("Puls (Welle)")
@export var pulse_interval_sec: float = 4.0
## Ausdehnung beim Puls, Faktor auf den Radius
@export var pulse_scale: float = 2.5
@export var pulse_out_sec: float = 0.3
@export var pulse_back_sec: float = 0.5
## Pulsschaden in Anteil des Feuerwelle-Schadens auf Stufe 5
@export var pulse_damage_ratio: float = 1.5
## Sog beim Zurückziehen: Gegner werden so viele px zum Spieler gezogen
@export var pull_px: float = 30.0

@export_group("Optik")
@export var visuals: FeuersturmVisuals
```

```gdscript
class_name FeuersturmVisuals
extends Resource
## Bodenring: Textur, additiv, Rotation in Grad/s, Puls der Helligkeit
@export var ring_texture: Texture2D
@export var ring_rotation_deg_per_sec: float = 45.0
@export var ring_alpha: float = 0.55
@export var ring_brightness_pulse: float = 0.15
## Kreisende Flammen
@export var flame_frames: SpriteFrames
@export var flame_count: int = 4
@export var flame_orbit_deg_per_sec: float = 180.0
## Glut-Partikel (Spirale nach innen)
@export var ember_amount: int = 60
@export var ember_gradient: Gradient
@export var ember_orbit_velocity: float = 0.4
@export var ember_radial_accel: float = -40.0
## Puls-Effekte
@export var pulse_screen_shake_px: float = 2.5
@export var pulse_flash_alpha: float = 0.35
## Zeichenreihenfolge: unter Gegner-Projektilen/Strahlen
@export var z_index: int = -1
```

**Optik-Umsetzung:**
- **Bodenring:** `Sprite2D`, `CanvasItemMaterial` mit Blend-Mode *Add*, langsame Rotation, Helligkeit pulsiert leicht.
- **Wirbel-Flammen:** `flame_count` × `AnimatedSprite2D` auf einer Kreisbahn um den Spieler. Vorhandene Feuer-/Feuerball-Frames wiederverwenden, sonst einfache Flammen-Textur. Kein neues Asset-Pack nötig.
- **Glut:** `GPUParticles2D`, Spiralbewegung nach innen (orbit velocity + negative radiale Beschleunigung), Farbverlauf Gelb → Orange → Dunkelrot → transparent.
- **Puls:** `Tween` skaliert Ring + Flammenbahn in `pulse_out_sec` auf `pulse_scale` und zurück; beim Maximum Screen-Shake und additiver Licht-Kreis. Beim Zurückziehen der Sog (`pull_px`, verteilt auf `pulse_back_sec`).
- **Lesbarkeit:** niedrige Deckkraft, `z_index` unter Gegner-Projektilen und dem Magier-Strahl, damit Ausweichen möglich bleibt.
- Fehlt eine Textur/Frames-Resource, erscheint ein einfacher gezeichneter Ersatz (`draw_arc`), damit das Feature ohne Grafik testbar ist.

---

## 10. Ausrüstung & Heilung im Dungeon

### 10.1 Dungeon-Gewichtung (`res://data/dungeon/global/dungeon_stat_weights.tres`)

```gdscript
class_name DungeonStatWeights
extends Resource
## Faktor, mit dem der AUSRÜSTUNGSBONUS eines Werts im Dungeon zählt. 1.0 = voll, 0.5 = halb.
## Basiswerte des Charakters zählen immer voll.
@export var weights: Dictionary[StringName, float] = {
    &"max_hp": 1.0,
    &"hp_regen": 0.5,
    &"attack_damage": 1.0,
    &"move_speed": 0.5,
    &"crit_chance": 1.0,
    &"crit_damage": 1.0,
    &"lifesteal": 0.5,
    &"cooldown_reduction": 0.5,
}
```

**Formel je Wert:** `dungeon_wert = basis + (endwert_mit_ausrüstung − basis) × gewicht`, danach Min/Max des Werts.
- Umsetzung als reine Funktion `DungeonStatCalc.apply_weights(base_stats, final_stats, weights) -> Dictionary` + Tests.
- Diese Werte nutzt der Dungeon ab Laufstart **anstelle** der normalen Endwerte. Gespeicherte Charakterwerte werden nicht verändert.
- Fehlt ein Wert im Dictionary → Faktor 1.0. Unbekannte Schlüssel → `push_error()`.
- Ist das Skalierungs-PRD umgesetzt: pro Dungeon/Stufe über die Override-Hierarchie überschreibbar (Pfad `stat_weights.<wert>`). Die Power-Berechnung (`PlayerPower`) nutzt die gewichteten Werte.

### 10.2 Lebensraub-Regeln (`res://data/dungeon/global/lifesteal_rules.tres`)

```gdscript
class_name LifestealRules
extends Resource
## Lebensraub an/aus im Dungeon
@export var enabled: bool = true
## Max. Heilung durch Lebensraub pro Sekunde, in Anteil des max. Lebens (0.02 = 2 %)
@export_range(0.0, 1.0, 0.005) var max_heal_per_sec_ratio: float = 0.02
```

**Heilung pro Treffer:**
```
heilung = verursachter_schaden × dungeon_lifesteal (10.1) × lifesteal_coefficient der Fähigkeit (4.1)
```
- Heilung zieht von einem **Heilbudget** ab, das jede Sekunde auf `max_hp × max_heal_per_sec_ratio` aufgefüllt wird (gleitend: Budget wächst kontinuierlich mit `delta`, Obergrenze = 1 Sekunde Budget). Ist das Budget leer, heilt Lebensraub nicht.
- Nur Lebensraub nutzt das Budget. Regeneration, Glutherz und Phönixasche sind davon unabhängig.
- Nie über `max_hp`.
- Reine Funktion `LifestealCalc.heal_for_hit(damage, lifesteal, coefficient, budget) -> {heal, budget_left}` + Tests.
- Optional über Modifikatoren pro Dungeon änderbar (z. B. `enabled = false` als späterer „Blutmond“).

### 10.3 Geisterbrand – Heilungsreduktion durch den Magier-Strahl

Wird der Spieler vom **Magier-Strahl** getroffen, bekommt er den Debuff **Geisterbrand**: Jede Heilung ist für eine Zeit um 50 % reduziert. Das kontert gezielt Lebensraub- und Regenerations-Builds und macht den Magier zur Priorität.

**Zentrale Heil-Schnittstelle (Pflicht):** Alle Heilquellen im Dungeon laufen ab jetzt über **eine** Funktion am Spieler bzw. einer Spieler-Komponente, z. B.:

```gdscript
## Einzige Stelle, an der der Spieler im Dungeon Leben zurückbekommt.
## source: &"lifesteal", &"regen", &"upgrade", … (für Statistik/Debug)
func heal(amount: float, source: StringName) -> float   # gibt die tatsächliche Heilung zurück
```

Lebensraub (nach Budget, 10.2), Regeneration und Glutherz rufen nur noch diese Funktion auf. Die Funktion wendet alle aktiven Heilungsmodifikatoren an. **Keine** Heilung darf `current_hp` direkt erhöhen.

**Debuff-System (klein, erweiterbar):**

```gdscript
class_name HealingReductionDef
extends Resource
## Anzeigename im HUD und in der Info-Box
@export var display_name: String = "Geisterbrand"
## Beschreibung für die Info-Box. Platzhalter {prozent}, {dauer}
@export_multiline var description: String = "Treffer durch den Strahl des Magiers reduzieren {dauer} lang jede Heilung um {prozent}."
@export var icon: Texture2D
## Heilungsreduktion: 0.5 = −50 %
@export_range(0.0, 1.0, 0.05) var reduction: float = 0.5
## Dauer in Sekunden
@export var duration_sec: float = 5.0
## Erneuter Treffer: Dauer wird auf duration_sec zurückgesetzt (nicht addiert)
@export var refresh_on_hit: bool = true
## Mehrere Quellen derselben Art stapeln sich NICHT – es gilt die stärkste Reduktion
@export var stack_id: StringName = &"healing_reduction"
## Farbton für den Spieler-Sprite, solange der Debuff aktiv ist
@export var tint_color: Color = Color("8fd0ff")
```

- Datei: `res://data/dungeon/debuffs/geisterbrand.tres`.
- Die Magier-Definition bekommt ein Feld `@export var on_hit_debuff: HealingReductionDef` und setzt es auf `geisterbrand.tres`. Ausgelöst wird es **bei jedem Schadenstreffer des Strahls** (bestehendes Trefferintervall des Strahls, nicht pro Frame).
- **Gleiche `stack_id`:** Es gilt immer die **stärkste** aktive Reduktion, kein Addieren (zwei Quellen mit −50 % ergeben nicht −100 %). Dadurch kann später ein Elite-Affix „Verderbt“ dieselbe Resource-Art nutzen, ohne dass Heilung ganz auf 0 fällt.
- **Rechnung:** `tatsächliche_heilung = amount × (1 − stärkste_aktive_reduktion)`.
- **Gilt für:** Lebensraub, Regeneration, Glutherz-Sofortheilung, spätere Heil-Upgrades. **Gilt nicht für:** Phönixasche-Wiederbelebung (entfernt den Debuff), Ersatzkarte „Heilung“ beim Level-up (bewusste Belohnung, ungebremst).
- Beim Lebensraub zuerst das Heilbudget (10.2), dann die Reduktion anwenden. Das Budget wird nur um die **tatsächliche** Heilung reduziert.
- Debuff wird beim Laufende und bei der Phönix-Wiederbelebung entfernt.
- Reine Funktion `HealingCalc.apply(amount, active_reductions) -> float` + Tests.

**Sichtbarkeit im Lauf:**
- **HUD:** Debuff-Icon neben dem Lebensbalken mit ablaufendem Kreis (Restzeit) und „−50 %“. Der Lebensbalken bekommt währenddessen einen bläulichen Rand.
- **Spieler-Sprite:** leichter Farbton `tint_color` (z. B. `modulate` überblenden), damit man es auch ohne Blick aufs HUD merkt.
- **Heilzahlen** (falls schwebende Zahlen existieren): reduzierte Heilung in gedämpfter Farbe.
- Erster Treffer pro Lauf: kurzer Hinweistext über dem Spieler „Geisterbrand: Heilung −50 %“ (abschaltbar per `show_first_hit_hint` in der `.tres`, Default an).

---

## 11. Dungeon-Info-Box (Regeln, Gegner, Affixe, Drops)

### 11.1 Wo
- **Dungeon-Auswahl:** ⓘ-Symbol auf jeder Dungeon-Karte.
- **Start-Screen:** ⓘ-Symbol neben dem Dungeon-Namen. Inhalt bezieht sich auf die **gewählte Stufe** und aktualisiert sich bei Stufenwechsel.
- **Pause-Menü im Lauf:** Tab/Button „Dungeon-Regeln“ mit derselben Ansicht (damit man nachlesen kann, was ein Elite oder der Magier gerade macht).

### 11.2 Verhalten
- **Hover** über ⓘ zeigt die Box als eigenen Tooltip (`Control._make_custom_tooltip()` mit eigener Szene, kein reiner Text-Tooltip).
- **Klick** auf ⓘ pinnt die Box als Panel an (scrollbar, Schließen-Button, `Esc` schließt). Grund: Tooltips verschwinden, sobald man die Maus bewegt – zum Lesen langer Listen ungeeignet.
- Eine Szene `dungeon_info_panel.tscn` für alle drei Orte, gefüttert mit `(dungeon, tier)`.

### 11.3 Inhalt (alles automatisch aus Resources/bestehenden Daten erzeugt, kein fester Text im Code)

**1. Regeln dieses Dungeons**
- Endbedingung, z. B. „Überlebe 5:00 Minuten“ / „Besiege den Boss“ / „Endlos“
- Aktive Modifikatoren: Icon, Name, `description` (aus `DungeonModifierDef`)
- **Deine Werte im Dungeon:** Tabelle der Werte, deren Gewichtung ≠ 1.0, mit dem eigenen Charakter gerechnet, z. B.
  `Lebensraub   10 % → 5 % im Dungeon`
  `Bewegungstempo  260 → 230 im Dungeon`
- **Heilung:** Sätze aus `lifesteal_rules.tres`, den Koeffizienten und den Debuffs der Gegner im Pool erzeugt, z. B.:
  „Lebensraub heilt höchstens 2 % deines Lebens pro Sekunde. Flächenschaden (Feuermantel, Feuerwelle) heilt nur teilweise.“
  „Geisterbrand: Treffer durch den Strahl des Magiers reduzieren 5 s lang jede Heilung um 50 %.“
  Ist Lebensraub aus: „In diesem Dungeon wirkt kein Lebensraub.“

**2. Gegner & Elite-Affixe**
- Gegner aus dem Pool der Stufe: Name + Icon (erstes Frame des Sprites), „ab Minute X“ falls zeitversetzt, und – falls vorhanden – ihr besonderer Effekt in einer Zeile (aus `on_hit_debuff.description`, z. B. beim Magier der Geisterbrand-Satz).
- Elite-Chance (gerundet, z. B. „ca. 4 % – steigt mit der Zeit“) und Anzahl Affixe auf dieser Stufe
- Liste aller Affixe, die auf dieser Stufe vorkommen können (`min_tier` beachtet): Farbpunkt (Outline-Farbe), Name, Beschreibung
- `AffixDef` bekommt dafür ein neues Feld `@export_multiline var description: String` (z. B. Explosiv: „Explodiert kurz nach dem Tod. Halte Abstand, wenn der roter Kreis erscheint.“). Platzhalter `{radius}`, `{schaden}` werden aus den Affix-Werten befüllt.

**3. Drops**
- Quelle sind die **bestehenden Drop-Tabellen** (aktuell Kupfererz und Kupferbarren). Keine zweite, doppelt gepflegte Liste.
- Je Item: Icon, Name, Häufigkeit, Menge, und welche Gegner es droppen, z. B.
  `Kupfererz – häufig (ca. 25 %), 1–2 Stück – alle Gegner`
  `Kupferbarren – selten (ca. 5 %), 1 Stück – nur Elites`
- **Häufigkeits-Wort** aus der Chance über einstellbare Schwellen in `res://data/dungeon/ui/drop_display_config.tres`:
```gdscript
class_name DropDisplayConfig
extends Resource
## Ab dieser Chance (0–1) gilt ein Drop als "häufig"
@export var common_from: float = 0.20
## Ab dieser Chance als "gelegentlich", darunter "selten"
@export var uncommon_from: float = 0.05
## Zusätzlich die gerundete Prozentzahl anzeigen
@export var show_percent: bool = true
## Gleiche Items mehrerer Gegner zu einer Zeile zusammenfassen
@export var merge_same_items: bool = true
```
- Hängen Drop-Chancen oder -Mengen von der Dungeon-Stufe ab (z. B. über `reward_multiplier` aus dem Skalierungs-PRD), werden die Werte **für die gewählte Stufe** angezeigt. Zusätzlich die Zeile „Belohnung auf dieser Stufe: ×1,6“, falls `reward_multiplier` existiert.
- Immer zusätzlich: „EXP-Orbs (jeder Gegner)“.
- Ist das bestehende Drop-System anders aufgebaut als hier angenommen (z. B. Drops pro Dungeon statt pro Gegner), passt sich die Anzeige an dessen Struktur an. Benötigt die Anzeige eine kleine Lese-Funktion im Drop-System (z. B. `get_drop_table_for(enemy_id) -> Array`), diese ergänzen, die Drop-Logik selbst nicht ändern.

**4. (Optional, einklappbar) Mögliche Upgrades**
- Liste aller Upgrades im Pool, gruppiert nach Seltenheit, mit Icon und Name. Hilft neuen Spielern, Builds zu planen. Default eingeklappt.

### 11.4 Fallback ohne Skalierungs-PRD
Existiert noch kein `DungeonDef`/Affix-/Modifikator-System, zeigt die Box: Endbedingung, „Deine Werte im Dungeon“, Heilungs-Regeln (inkl. Geisterbrand), Gegner aus der bestehenden Wellen-Config, Drops und Upgrades. Die Abschnitte Modifikatoren und Affixe werden ausgeblendet, nicht leer angezeigt.

### 11.5 Darstellung
- Schlicht, im bestehenden UI-Theme, max. ca. 420 px breit, Abschnitts-Überschriften, Icons 16–24 px.
- Werte, die schlechter als normal sind (z. B. halbierter Lebensraub, Geisterbrand), in gedämpftem Orange, Verbesserungen in Grün.
- Alle Texte deutsch und aus Resources/bestehenden Daten – neue Affixe, Modifikatoren, Debuffs oder Drops erscheinen automatisch.

---

## 12. Level-up-Overlay & HUD

### 12.1 Overlay
- 3 Karten nebeneinander (bei 4 – später *Schicksalsfaden* – ebenso).
- Karte: Rahmen in Seltenheitsfarbe, Seltenheits-Label oben („SELTEN“), Icon, Name, „NEU“ bzw. „Stufe 2 → 3“, Kartentext (aus 4.4).
- Legendär/Verschmelzung: Schimmer-Shader über den Rahmen (einfacher `ShaderMaterial` mit wandernder Glanzlinie), Karte fährt mit kurzem `Tween` ein, `legendary_sound`.
- Auswahl per Mausklick oder Tasten 1/2/3. Spiel pausiert währenddessen (bestehend).
- Kurze Sperre (0,3 s, einstellbar) nach dem Erscheinen gegen versehentliche Klicks.

### 12.2 HUD
- Leiste am Bildschirmrand: Icon je gewähltem Upgrade, kleine Stufenzahl, Rahmen in Seltenheitsfarbe. Verbrauchte Upgrades (Phönixasche) ausgegraut.
- Debuff-Anzeige (Geisterbrand) neben dem Lebensbalken, siehe 10.3.
- Hover über ein Icon (bei Pause) zeigt Name und aktuellen Effekt.

---

## 13. Migration bestehender Upgrades

| Bisher | Neu |
|---|---|
| Doppelschuss (+2 Projektile ±30°, beliebig oft) | `mehrfachschuss` (Selten, max. 2) |
| Cooldown-Reduktion 50 % | `schnellzauber` (Normal, −10 % je Stufe, max. 5) |
| Feuermantel / Feuerwelle (bestehende Upgrades) | `feuermantel` / `feuerwelle` (Normal, Neue Fähigkeit, Stufen 1–5) |
| Heilung, die `current_hp` direkt erhöht (Lebensraub, Regeneration) | läuft über `heal()` (10.3) |

Die alte Upgrade-Config/Struktur wird entfernt bzw. vollständig auf `UpgradeDef` umgestellt. Keine zwei parallelen Systeme.

---

## 14. Dev-Werkzeuge (nur `OS.is_debug_build()`)

- Im Dungeon Taste **F7**: Dev-Panel mit Dropdown aller Upgrades + Button „Geben“ (umgeht die Ziehlogik, beachtet aber `max_stacks`) und Button „Level-up auslösen“.
- Checkbox „Nur Legendär ziehen“ zum Testen von Karten-Optik und Sound.
- Button „Geisterbrand auslösen“ zum Testen der Heilungsreduktion und der HUD-Anzeige.
- Anzeige des Pity-Zählers und des aktuellen Lebensraub-Heilbudgets.

---

## 15. Dateistruktur (Vorschlag – an Projektkonvention anpassen)

```
res://data/dungeon/upgrades/
  upgrade_pool_config.tres        ← Karten, Ziehchancen, Pity, Limits, Farben (HIER Pool einstellen)
  gluehende_macht.tres  schnellzauber.tres  weite_flammen.tres  magnetismus.tres  glutherz.tres
  feuermantel.tres  feuerwelle.tres  mehrfachschuss.tres  funkenseelen.tres  phoenixasche.tres
  feuersturm.tres
  filler_heilung.tres  filler_exp.tres
  params/                         ← FunkenseelenParams, PhoenixParams, FeuersturmParams, FeuersturmVisuals
  ability_levels/                 ← Stufen von Feuermantel / Feuerwelle
res://data/dungeon/global/
  dungeon_stat_weights.tres       ← Gewichtung der Ausrüstung im Dungeon
  lifesteal_rules.tres            ← Lebensraub-Obergrenze
res://data/dungeon/debuffs/
  geisterbrand.tres               ← Heilungsreduktion durch den Magier-Strahl (HIER −50 % / 5 s einstellen)
res://data/dungeon/ui/
  drop_display_config.tres        ← Schwellen für "häufig/gelegentlich/selten"

res://features/dungeon/upgrades/
  resources/   upgrade_def.gd, upgrade_effect.gd, stat_effect.gd, extra_projectiles_effect.gd,
               grant_ability_effect.gd, heal_effect.gd, behavior_effect.gd, upgrade_pool_config.gd, *_params.gd
  logic/       upgrade_roller.gd, run_upgrade_state.gd, ability_stat_calc.gd (bzw. bestehende erweitern),
               dungeon_stat_calc.gd, lifesteal_calc.gd, healing_calc.gd
  behaviors/   funkenseelen.tscn/.gd, phoenixasche.tscn/.gd
  abilities/   feuersturm.tscn/.gd
  ui/          level_up_overlay (bestehende Szene erweitern), upgrade_card.tscn, upgrade_hud_bar.tscn,
               debuff_indicator.tscn, dungeon_info_panel.tscn/.gd, dev_upgrade_panel.tscn
res://features/dungeon/debuffs/
  healing_reduction_def.gd, player_debuffs.gd (Komponente am Spieler: aktive Debuffs, Restzeiten)
res://tests/dungeon/upgrades/
```

---

## 16. Tests (GUT bzw. vorhandenes Framework, headless lauffähig)

- `UpgradeRoller.roll`: liefert 3 Karten ohne Duplikate; beachtet `max_stacks`, `required_tags`, `min_player_level`, `max_active_abilities`; keine Legendären vor `legendary_min_player_level`; `max_legendary_per_run`; Pity garantiert nach N Level-ups und setzt zurück; Verschmelzung garantiert, sobald beide Voraussetzungen auf Max.; Ersatzkarten, wenn nichts ziehbar; gleicher Seed → gleiches Ergebnis.
- Statistischer Test: 10 000 Würfe mit festem Seed → Seltenheitsverteilung innerhalb ±2 % der Gewichte (ohne Pity).
- `ADD_PERCENT` addiert, `MULTIPLY` multipliziert, Cooldown-Untergrenze und Projektil-Maximum greifen.
- `DungeonStatCalc.apply_weights`: Basiswerte unverändert, nur Ausrüstungsanteil gewichtet, Min/Max eingehalten.
- `LifestealCalc`: Koeffizient wirkt, Budget begrenzt, nie über max. Leben.
- `HealingCalc.apply`: −50 % bei aktivem Geisterbrand; zwei Reduktionen mit gleicher `stack_id` → nur die stärkste; nach Ablauf wieder volle Heilung; Lebensraub-Budget wird nur um die tatsächliche Heilung reduziert.
- Verschmelzung ersetzt beide Upgrades und belegt nur einen Fähigkeitsplatz.
- Drop-Anzeige: Chance → richtiges Häufigkeits-Wort laut `DropDisplayConfig`; gleiche Items mehrerer Gegner werden zusammengefasst.

---

## 17. Akzeptanzkriterien

**Ziehen & Karten**
1. Jedes Level-up zeigt 3 Karten (Wert in `upgrade_pool_config.tres` änderbar) ohne Duplikate, mit korrektem Seltenheits-Rahmen, Label, Icon, Stufe und automatisch befülltem Kartentext.
2. Upgrades auf Maximalstufe werden nicht mehr angeboten; Upgrades ohne erfüllte Tag-Voraussetzung ebenfalls nicht.
3. Legendäre Karten erscheinen frühestens ab Spieler-Level 5 und höchstens 2 werden pro Lauf gewählt. Nach 15 Level-ups ohne legendäre Karte erscheint garantiert eine (sofern ziehbar).
4. Legendäre und Verschmelzungs-Karten haben Schimmer-Effekt und (falls gesetzt) Sound.
5. Mehr als 4 aktive Fähigkeiten sind nicht möglich; danach erscheinen keine neuen Fähigkeiten mehr.
6. Ist nichts mehr ziehbar, erscheinen Ersatzkarten (Heilung / EXP).
7. Auswahl per Klick und Tasten 1–3, Spiel pausiert, kurze Klicksperre nach Erscheinen.

**Upgrades**
8. Glühende Macht, Schnellzauber, Weite Flammen, Magnetismus wirken wie beschrieben, auch auf Feuermantel/Feuerwelle/Funken, soweit die Tags passen.
9. Glutherz heilt sofort 25 % des fehlenden Lebens und erhöht die Regeneration; es erhöht **nicht** das max. Leben.
10. Feuermantel und Feuerwelle verhalten sich auf Stufe 1 wie vor dem Umbau; Stufen 2–5 wirken laut Stufen-Resource.
11. Mehrfachschuss erzeugt 2 bzw. 4 Zusatzprojektile mit vollem Schaden, nur für Fähigkeiten mit `can_receive_extra_projectiles`; Funken erzeugen nie Zusatzprojektile.
12. Funkenseelen: jeder eingesammelte Orb erzeugt Funken laut Stufe, die das nächste Ziel treffen; kein Funke ohne Ziel; `max_active_sparks` wird eingehalten.
13. Phönixasche verhindert den ersten Tod im Lauf (Zeitlupe, Explosion, 50 % Leben, Unverwundbarkeit), entfernt Geisterbrand, ist danach verbraucht und im HUD ausgegraut.
14. Sind Feuermantel und Feuerwelle auf Stufe 5, erscheint beim nächsten Level-up garantiert „Feuersturm“. Nach der Wahl sind beide Fähigkeiten durch den Feuersturm ersetzt (ein Fähigkeitsplatz).
15. Feuersturm zeigt Bodenring, kreisende Flammen, Glut-Partikel und Puls mit Sog und leichtem Screen-Shake; Gegner im Wirbel nehmen +15 % Schaden. Ohne Grafik-Resources funktioniert er mit gezeichnetem Ersatz.

**Ausrüstung & Heilung**
16. Im Dungeon zählen Ausrüstungsboni gemäß `dungeon_stat_weights.tres`; Basiswerte zählen voll; gespeicherte Charakterwerte bleiben unverändert.
17. Lebensraub heilt pro Treffer `Schaden × gewichteter Lebensraub × Koeffizient` und nie mehr als 2 % max. Leben pro Sekunde; Funken und Phönix-Explosion heilen nicht.
18. Alle Heilquellen im Dungeon laufen über die zentrale `heal()`-Funktion; keine Stelle erhöht `current_hp` direkt.
19. Ein Schadenstreffer des Magier-Strahls löst Geisterbrand aus: 5 s lang −50 % auf Lebensraub, Regeneration und Glutherz-Heilung; ein erneuter Treffer setzt die Dauer zurück; mehrere Reduktionen stapeln sich nicht über die stärkste hinaus. Die Ersatzkarte „Heilung“ und die Phönix-Wiederbelebung werden nicht reduziert.
20. Geisterbrand ist im HUD (Icon mit Restzeit, „−50 %“, bläulicher Lebensbalken-Rand) und am Spieler-Sprite (Farbton) sichtbar; beim ersten Treffer pro Lauf erscheint ein kurzer Hinweistext. Reduktion, Dauer und Optik sind in `geisterbrand.tres` einstellbar.

**Info-Box**
21. Auf Dungeon-Auswahl und Start-Screen zeigt Hover über ⓘ die Info-Box; Klick pinnt sie an, `Esc` schließt. Im Pause-Menü ist dieselbe Ansicht erreichbar.
22. Die Box zeigt Endbedingung, Modifikatoren, „Deine Werte im Dungeon“ (mit dem eigenen Charakter gerechnet), die Heilungs-Regeln inkl. Geisterbrand, die Gegner mit ihrem besonderen Effekt, Elite-Chance und mögliche Affixe der gewählten Stufe mit Beschreibung.
23. Die Box zeigt die **echten Drops aus dem bestehenden Drop-System** (aktuell Kupfererz, Kupferbarren) mit Häufigkeit, Menge und Quelle, für die gewählte Stufe, plus EXP-Orbs. Ein neues Drop-Item erscheint ohne Änderung an der Info-Box.
24. Alle Texte der Box kommen aus Resources bzw. bestehenden Daten; ein neues Affix, ein neuer Modifikator oder ein neuer Gegner-Debuff erscheint ohne Codeänderung.
25. Ohne umgesetztes Skalierungs-PRD erscheint die Box ohne die Abschnitte Modifikatoren/Affixe und ohne Fehler.

**Technik**
26. Jeder Zahlenwert aus diesem PRD ist in einer `.tres` im Inspector änderbar (mit deutschem Tooltip) und wirkt im nächsten Lauf ohne Codeänderung.
27. Ein neues Upgrade, das nur vorhandene Effekttypen nutzt, lässt sich durch Duplizieren einer `.tres` und Eintragen in `upgrade_pool_config.tres` hinzufügen.
28. Das alte Upgrade-System ist vollständig ersetzt (keine zwei parallelen Systeme). Die Drop-Logik selbst ist unverändert.
29. Dev-Panel (F7) funktioniert nur im Debug-Build.
30. Mit 150 Gegnern, Feuersturm und vielen Funken bleibt das Spiel flüssig (Pooling, geteilte Materialien).
31. Projekt startet ohne Fehler/neue Warnungen, alle Tests laufen headless grün.

---

## 18. Umsetzungsreihenfolge

1. Code lesen (Abschnitt „Vor dem Start“), Test-Framework prüfen/einrichten
2. Resources: `UpgradeDef`, Effekt-Klassen, `UpgradePoolConfig`, Tags + Koeffizient an den Fähigkeiten
3. `RunUpgradeState`, `UpgradeRoller` + Tests
4. Effekt-Anwendung in der Fähigkeitswert-Berechnung (ADD_PERCENT/MULTIPLY, Limits) + Tests
5. Migration: Doppelschuss, Cooldown-Reduktion, Feuermantel, Feuerwelle auf das neue System; Stufen-Resources
6. Level-up-Overlay (3 Karten, Seltenheit, Schimmer) + HUD-Leiste
7. Zentrale `heal()`-Funktion, alle bestehenden Heilquellen umstellen
8. Normale Upgrades + Glutherz
9. Mehrfachschuss, Funkenseelen
10. Phönixasche (Tod-Abfang-Signal)
11. Feuersturm inkl. Optik
12. `DungeonStatWeights`, `LifestealRules` + Tests, Anbindung an Treffer-Logik
13. Geisterbrand: Debuff-Komponente, `HealingCalc` + Tests, Anbindung an den Magier-Strahl, HUD-/Sprite-Anzeige
14. Dungeon-Info-Box (Tooltip, Pin, Pause-Menü), `AffixDef.description`, Drop-Anzeige aus dem bestehenden Drop-System
15. Dev-Panel
16. Performance-Pass, Akzeptanzkriterien durchgehen

---

## 19. Offene Punkte / später

- Prozentschaden von Gegnerangriffen (z. B. Strahl macht zusätzlich X % des max. Lebens) – aktuell nicht geplant, Geisterbrand übernimmt die Rolle „Konter gegen Tank-/Heil-Builds“.
- Weitere Katalog-Upgrades und Verschmelzungen aus dem Konzept.
- Elite-Affix „Verderbt“ (nutzt dieselbe `HealingReductionDef`), Modifikator „Blutmond“ (kein Lebensraub, mehr EXP), Normiert-Modus für faire Ranglisten.
- Ausrüstung mit Dungeon-Effekt (Items verändern den Upgrade-Pool).
- Drop-Skalierung pro Dungeon-Stufe und neue Drop-Items (eigenes PRD; die Info-Box zeigt sie dann automatisch).
- Statistik: welche Upgrades gewählt wurden, wie oft Geisterbrand aktiv war (PRD „Statistik & Bestzeiten“).
- Startwerte aller Zahlen nach ersten Testläufen nachbalancieren.
