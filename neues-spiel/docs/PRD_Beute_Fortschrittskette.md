# PRD – Beute & Fortschrittskette: Beute-Tabellen, Schatz-Goblin, Truhen, Eisen-Teaser, Eisen-Schmiede, Dungeon-Freischaltung

**Projekt:** TheEndboss – Godot 4.7.2 (GDScript)
**Bereich:** Dungeon-Beute (Krypta), Boss-Beute (Material), Lauf-Ende, Schmiede, Dungeon-Auswahl
**Stand:** 19.11.2026 · Version 1.2 (Truhe liegt im Feld und muss eingesammelt werden, Grafik `schatztruhe.png`; Abschnitt 4 an das vorhandene Drop-System angepasst)
**Reihe:** Teil 1 von 4 – **dieses PRD** → `PRD_Verbrauchsgueter_Verbannen.md` → `PRD_Sockel_Praegen.md` → `PRD_Relikte_Katalog.md`
**Gilt zusammen mit:** `00_PROJEKT_KONTEXT_TECHNIK.md`, `01_STAND_IMPLEMENTIERT.md` und der `CLAUDE.md` im Spielordner (Coding Rules 1–12). Bei Abweichungen gilt der Code.
**Bezug:** `PRD_Faehigkeiten_Upgrades_Seltenheit.md` (Drop-Anzeige in der Info-Box, `legendary_sound`), `PRD_Dungeon_Skalierung.md` (`DungeonDef`, Stufen, `reward_multiplier`), `PRD_Account_Meilensteine.md` (Kills), `PRD_Sound_System.md`, `PRD_Boss3_Seelenhirte.md` (leere Beutetabelle).

> **Pfade:** Laut Boss3-PRD liegt der Code unter `res://src/...` (`domain`, `config`, `features`, `ui`). Alle Pfade in diesem PRD sind Vorschläge in dieser Struktur – an die echte Projektkonvention anpassen, Abweichungen in der Zusammenfassung nennen.

---

## 0. Entscheidungen (Daniel, 19.11.2026)

| Thema | Entscheidung |
|---|---|
| Weg zu Eisen | **Kombination:** Die Krypta bleibt der Start-Dungeon und bekommt einen **kleinen, seltenen Eisen-Anteil** (Teaser). Die Haupt-Eisenquelle wird ein **zweiter Dungeon**, den ein Boss freischaltet. Der zweite Dungeon selbst ist ein **eigenes PRD** – hier wird nur das Freischalt-System gebaut. |
| Beute generisch | Beute läuft künftig über **Beute-Tabellen als `.tres` pro Dungeon und Quelle** (normal, Elite, Schatz-Goblin, Truhe, Boss). Ein neuer Dungeon = neue Tabellen, kein neuer Code. |
| Schatz-Goblin | Ja. Seltener, goldener Goblin, der wegläuft und bei Erfolg einen Jackpot gibt. **Sprite ist vorbereitet** (Abschnitt 12). |
| Truhen | Ja. Elites droppen selten eine Truhe (Bronze/Silber/Gold). Die Truhe **liegt im Feld und muss eingesammelt werden** (hinlaufen, kein Magnet). Geöffnet wird **am Lauf-Ende mit Öffnungs-Moment**. Grafik: `res://assets/items/schatztruhe.png`. |
| Truhen-Highlight | Neben Material bekommt jede Truhe einen Highlight-Platz: **Verbrauchsgüter** (Würfelmarke, Bannsiegel, Startfunke) in allen Truhen, **Relikte** in Silber und Gold. Beides kommt in den Folge-PRDs; dieses PRD liefert nur Material. |
| Bestehende Materialien | Kupfererz, Kupferbarren, **Glut, Geisteressenz, Knochen** bleiben, ihre heutigen Drops werden **1:1** in die Tabellen übernommen. |
| Eisen-Verwendung | Gleichzeitig kommen **5 Eisen-Teile in der Schmiede**, damit der neue Drop sofort eine Verwendung hat. |
| Mithril | **nicht** in diesem PRD (kommt mit Dungeon 3). Die Tabellen können es später ohne Umbau aufnehmen. |
| Boss als Tor | Vorschlag: **Warlock → schaltet Dungeon 2 frei**, Deathknight → Dungeon 3, Seelenhirte = Endgame-Prüfung. Die Zuordnung steht nur in Daten (`unlock_condition`), nicht im Code. |
| Kein Echtgeld | Zufallsbelohnungen sind nie kaufbar. |

---

## 1. Ziel

1. **Beute wird spannend:** Neben dem Grundrauschen (Kupfer, Glut, Geisteressenz, Knochen) gibt es **seltene Momente** – Schatz-Goblin, Truhen, erstes Eisenerz –, auf die man hinspielt.
2. **Die Fortschrittskette nach Kupfer beginnt:** Eisenerz taucht selten in der Krypta auf, Eisenbarren lassen sich schmelzen (gibt es schon), und die Schmiede stellt Eisenteile her.
3. **Die Struktur für weitere Dungeons steht:** Beute-Tabellen und Freischalt-Bedingungen sind Daten. Dungeon 2 braucht danach nur noch Gegner, Optik und Tabellen.
4. **Nichts geht verloren:** Beim Tod im Dungeon bleibt alle Beute erhalten, auch Truhen (bestehender Grundsatz).

**Grundprinzip (wie in allen PRDs):** Keine Magic Numbers im Code. Jeder Wert steht in einer `.tres`-Resource, ist im Inspector bearbeitbar und hat einen deutschen `##`-Doc-Kommentar (Einheit + Beispiel). Zufall **nur** über einen übergebenen `RandomNumberGenerator` (Regel 5: kein `randf()` in der Domain), damit alles mit festem Seed testbar ist.

---

## 2. Vor dem Start – bestehenden Code lesen

- `CLAUDE.md`, `docs/migration/PATTERNS.md`, `docs/sprites.md`, `docs/asset-lizenzen.md`.
- **Drop-System heute:** Wo werden Kupfererz, Kupferbarren, Glut, Geisteressenz, Knochen gewürfelt (pro Gegnertyp? pro Dungeon? Elite-Zuschlag?), mit welchen Chancen und Mengen? Wie werden Drops eingesammelt (Pickup im Feld oder direkt gutgeschrieben)? Wo landen sie (seit den Taschen: am Laufende in passende Taschen, dann ins Lager, Überschuss geht verloren)? Wie liest die Info-Box sie (`get_drop_table_for(...)` o. ä.)?
- **Gegner:** Gibt es bereits einen normalen **Goblin** als Gegner (im Balancing tauchen „Goblin 26 EXP“ auf)? Wenn ja: welches Sprite nutzt er? Der Schatz-Goblin ist **gold** umgefärbt und muss sich davon klar unterscheiden (Abschnitt 12).
- **Elites:** Wo wird der Tod eines Elites gemeldet (Signal)? Wie bekommen Elites ihre Affixe?
- **Stufen/Skalierung:** Wie skalieren Gegner-Leben und Belohnung pro Stufe (`DungeonDef`, `reward_multiplier`)?
- **Lauf-Ende:** Welche Szene zeigt das Ergebnis eines Laufs, wo wird gespeichert (`record_combat_totals` o. ä.)?
- **Boss-Beute:** Wie ist die Warlock-Beute („Auswahl aus 10 Warlock-Items“) und die leere `soul_shepherd_loot.tres` aufgebaut? Material-Beute für Bosse kommt **zusätzlich**, die Item-Auswahl bleibt unverändert.
- **Schmiede:** Wie sind die 5 Kupferteile definiert (Item-Resources, Formen, Werte, Rezepte, Zusatzmaterialien)? **Achtung:** `iron_hat` ist heute der **Kupferhut** – diese ID nicht ändern (Spielstände).
- **Schmelze:** Eisen (ab Lvl 10) existiert als Rezept – prüfen, dass Eisenerz → Eisenbarren funktioniert.
- **Sound:** Gibt es schon den Audio-Manager aus `PRD_Sound_System.md`? `UpgradePoolConfig.legendary_sound` existiert, ist aber nirgends gesetzt.
- Test-Framework (GUT) und `tools/check.ps1`.

**Bestehende Strukturen und Namenskonventionen erweitern statt parallel neu bauen.**

---

## 3. Scope

### In Scope
- Generisches Beute-Tabellen-System + Migration aller heutigen Drops (Abschnitt 4)
- Pech-Ausgleich (Pity) als wiederverwendbarer Zähler (Abschnitt 5)
- Eisen-Teaser in der Krypta (Abschnitt 6)
- Schatz-Goblin inkl. Sprite-Einbindung (Abschnitt 7, 12)
- Truhen mit Öffnungs-Moment am Lauf-Ende (Abschnitt 8)
- Lauf-Ende-Beuteübersicht (Abschnitt 9)
- Beute-Sounds inkl. `legendary_sound` (Abschnitt 10)
- 5 Eisenteile in der Schmiede (Abschnitt 11)
- Material-Beute-Tabellen für die drei Bosse (Abschnitt 4.5)
- Freischalt-Bedingungen für Dungeons + gesperrte Anzeige in der Dungeon-Auswahl (Abschnitt 13)
- Spielstand-Erweiterung + Migration, Dev-Werkzeuge, Tests

### Out of Scope (später)
- **Dungeon 2** („Mine“ o. ä.): Gegner, Optik, Director-Kurve, eigene Tabellen → eigenes PRD
- Eisen im **Juwelier** (Eisen-Rahmen, Eisen-Schmuck) → eigenes PRD
- Mithril-Drops, Dungeon 3
- Neue Items als Boss-Beute (Seelenhirte) → eigenes PRD
- Tägliche Herausforderung, Sammelbuch, Erfolge
- Verbrauchsgüter und Relikte in Truhen (Folge-PRDs, siehe 8.2)
- Eigene Bilder je Truhen-Stufe oder geöffnete Truhe (vorerst ein Bild für alle, Abschnitt 8.1b)

---

## 4. Beute-Tabellen (generisch)

### 4.0 Ist-Stand im Code (gelesen 19.11.2026) – darauf aufbauen

- **Gegner-Drops gibt es schon pro Gegner:** `EnemyDef.drops: Array[ItemDropDef]`, gewürfelt von `EnemyDrops.roll(drops, rng, loot_multiplier, chance_bonus_points)` (zwei Würfe je Eintrag, Ergebnis `RolledItemDrop`). `loot_multiplier` kommt aus den Modifikatoren, `chance_bonus_points` aus der Stufe (`DungeonDef.get_drop_chance_bonus_points`).
- **Drops liegen im Feld:** `ItemDropField` (Domain) + `item_drops_view.gd` (Szene). Bewegung über `LootPickup`/`LootMotion` (Pop-Sprung, Schweben, Magnet ab `ItemDropLootConfig.pickup_radius_px`), eingesammelt erst beim Erreichen der Figur. Bilder aus `ItemIconConfig`, Icons 24 × 24 px unter `res://assets/items/`.
- **Folge für dieses PRD:** **Keine** zweite Gegner-Drop-Logik bauen. `ItemDropDef` wird um die neuen Felder erweitert (`min_tier`, `max_tier`, `pity_key`), `EnemyDrops` bleibt der Würfler für Gegner. `LootTableDef` (4.1) und `LootRoller` (4.2) werden **nur für die neuen Quellen** gebaut (Elite-Zusatz, Schatz-Goblin, Truhen, Boss-Material) und verwenden `ItemDropDef` als Eintragstyp, wo es passt. Die Mengen-Skalierung übernimmt die vorhandene `EnemyDrops.scale_quantity`. Abschnitt 4.3 (Migration) entfällt damit weitgehend: Die heutigen Drops bleiben, wo sie sind.
- Namen in 4.1/4.2 sind Vorschläge – wo es ein vorhandenes Gegenstück gibt, gewinnt das vorhandene.

### 4.1 Resources

```gdscript
class_name LootEntryDef
extends Resource
## Material-ID wie im Material-System, z. B. &"copper_ore", &"iron_ore", &"glut"
@export var item_id: StringName
## Chance 0–1 bei Modus "unabhängig". Beispiel: 0.25 = 25 %
@export_range(0.0, 1.0) var chance: float = 1.0
## Gewicht bei Modus "Auswahl" (nur relativ zu den anderen Einträgen der Gruppe)
@export var weight: float = 1.0
## Menge, gleichverteilt zwischen min und max (inklusive)
@export var min_amount: int = 1
@export var max_amount: int = 1
## Ab welcher Dungeon-Stufe dieser Eintrag aktiv ist (1 = immer)
@export var min_tier: int = 1
## Bis zu welcher Stufe (0 = unbegrenzt)
@export var max_tier: int = 0
## Optionaler Pity-Schlüssel (Abschnitt 5). Leer = kein Pech-Ausgleich
@export var pity_key: StringName = &""
## Wird die Menge mit dem reward_multiplier der Stufe multipliziert? (aufgerundet)
@export var scales_with_reward_multiplier: bool = true
```

```gdscript
class_name LootTableDef
extends Resource
## Immer enthalten (chance wird ignoriert)
@export var guaranteed: Array[LootEntryDef] = []
## Jeder Eintrag würfelt seine eigene chance
@export var independent: Array[LootEntryDef] = []
## Aus dieser Gruppe werden pick_count Einträge nach weight gezogen (ohne Zurücklegen)
@export var weighted: Array[LootEntryDef] = []
@export var pick_count: int = 0
```

```gdscript
class_name DungeonLootConfig
extends Resource
## Beute je Gegnertyp (Schlüssel = enemy_id). Fehlt ein Gegner, gilt default_enemy_table
@export var enemy_tables: Dictionary[StringName, LootTableDef] = {}
@export var default_enemy_table: LootTableDef
## Zusätzliche Tabelle, die bei Elites ZUSÄTZLICH gewürfelt wird
@export var elite_bonus_table: LootTableDef
@export var schatz_goblin_table: LootTableDef
## Truhen-Inhalte je Truhen-Stufe
@export var chest_tables: Dictionary[StringName, LootTableDef] = {}   # &"bronze", &"silver", &"gold"
```

- Jeder Dungeon bekommt **eine** `DungeonLootConfig`, referenziert aus seiner `DungeonDef` (`@export var loot: DungeonLootConfig`).
- Krypta: `res://src/config/loot/crypt/crypt_loot.tres` plus die Tabellen als eigene `.tres` daneben (Inspector-freundlich).

### 4.2 Würfeln (reine Funktion)

`LootRoller.roll(table: LootTableDef, tier: int, reward_multiplier: float, pity: PityState, rng: RandomNumberGenerator) -> Array[LootResult]`

- Reihenfolge: `guaranteed` → `independent` → `weighted`. Einträge außerhalb von `min_tier`/`max_tier` werden übersprungen.
- Gleiche `item_id`s werden im Ergebnis zusammengefasst.
- Die Gutschrift läuft über **eine** Funktion `LootGrant.grant(results)`, die die Kategorie einer `item_id` über ihren Katalog bestimmt. In diesem PRD gibt es nur Material. Verbrauchsgüter und Relikte hängen sich in den Folge-PRDs als weitere Kategorien an – deshalb diese eine Stelle, keine verstreute Gutschrift.
- `LootResult` = `{ item_id, amount, is_rare }` – `is_rare` ist `true`, wenn der Eintrag eine Chance < `LootFeedbackConfig.rare_threshold` hat oder einen `pity_key` trägt (für Sound/Optik, Abschnitt 10).
- Deterministisch bei festem Seed, keine Nodes, kein globaler Zufall.

### 4.3 Migration der heutigen Drops

- Alle heutigen Drops (Kupfererz, Kupferbarren, Glut, Geisteressenz, Knochen) werden **mit identischen Chancen und Mengen** in die Krypta-Tabellen übertragen. Das Spielgefühl ändert sich durch die Migration **nicht**.
- Test: Mit festem Seed und 100.000 simulierten Kills pro Gegnertyp liegt die Ausbeute je Material innerhalb von ±2 % der alten Logik.
- Die alte Drop-Logik wird danach entfernt – **keine zwei parallelen Systeme**.
- Die Info-Box (`PRD_Faehigkeiten_Upgrades_Seltenheit.md`, 11.3) liest ab jetzt aus `DungeonLootConfig`. Neue Einträge (Eisenerz, Schatz-Goblin, Truhen) erscheinen dort automatisch. Truhen und Schatz-Goblin bekommen je eine eigene Zeile („Schatz-Goblin – selten, ca. 1 von 3 Läufen“).

### 4.4 Einsammeln

- Normale Gegner- und Elite-Drops werden **so eingesammelt wie heute** (gleiche Pickup- bzw. Gutschrift-Logik).
- Ablage wie heute: Material landet am Laufende in passenden Taschen (Erzbeutel zuerst), dann im Lager, als Stapel. Eisenerz und Eisenbarren nutzen dieselbe Stapel-Logik wie Kupfer (Stapelgrößen in ihren Item-Definitionen prüfen). Was nicht mehr passt, geht nach der heutigen Regel verloren („Lager voll …“) – daran ändert dieses PRD nichts.

### 4.5 Boss-Material-Beute

- Jeder Boss bekommt zusätzlich zur bestehenden Item-Beute eine Material-Tabelle: `warlock_material_loot.tres`, `deathknight_material_loot.tres`, `soul_shepherd_material_loot.tres`.
- Gewürfelt **nur bei Sieg**, angezeigt im bestehenden Ergebnisfenster unter der Item-Auswahl.
- Die bestehende Warlock-Item-Auswahl und die leere Item-Beute des Seelenhirten bleiben **unverändert**.

**Startwerte:**

| Boss | Garantiert | Unabhängig |
|---|---|---|
| Warlock | Kupferbarren 10–15, Glut 3–5 | Eisenerz 2–3 (30 %) |
| Deathknight | Kupferbarren 12–18, Knochen 4–6 | Eisenerz 3–5 (40 %) |
| Seelenhirte | Kupferbarren 15–20, Geisteressenz 4–6 | Eisenerz 4–6 (50 %) |

---

## 5. Pech-Ausgleich (Pity)

Wiederverwendbar für alles Seltene in diesem PRD (gleiche Idee wie die Meisterwerk-Garantie und die Seltenheits-Pity im Level-up – vorhandene Umsetzung prüfen und **wiederverwenden**, falls generisch genug).

```gdscript
class_name PityRuleDef
extends Resource
@export var key: StringName                 ## z. B. &"crypt_iron_elite"
## Nach so vielen Versuchen ohne Treffer ist der nächste Versuch garantiert
@export var guarantee_after: int = 60
## Bleibt der Zähler über Läufe hinweg erhalten? (true = im Spielstand)
@export var persistent: bool = true
```

- `PityState` hält `key → Fehlversuche`. Ein Treffer setzt den Zähler auf 0.
- Alle Regeln in `res://src/config/loot/pity_rules.tres`.
- **Startwerte:**

| Schlüssel | Wofür | Garantie nach |
|---|---|---|
| `crypt_iron_elite` | Eisenerz von Elites (Krypta, ab Stufe 3) | 60 Elites ohne Eisen |
| `schatz_goblin_spawn` | Schatz-Goblin erscheint | 6 Läufe ohne Goblin (ab `min_tier`) |
| `chest_gold` | Gold-Truhe | 25 Truhen ohne Gold |

---

## 6. Eisen-Teaser in der Krypta

Ziel: Eisen **sehen und wollen**, aber nicht ernsthaft farmen können. Die Krypta bleibt der Kupfer-Dungeon.

| Quelle | Eisenerz | Bedingung |
|---|---|---|
| Elite (Zusatz-Tabelle) | 1 Stück, **3 %** | ab Krypta-Stufe 3, Pity `crypt_iron_elite` |
| Schatz-Goblin | 2–4 Stück, 50 % | jede Stufe |
| Truhe Bronze / Silber / Gold | 1 (5 %) / 1–2 (25 %) / 2–4 (60 %) | Bronze erst ab Stufe 3 |
| Bosse | siehe 4.5 | nur bei Sieg |

- **Erstes Eisenerz:** Beim allerersten Eisenerz im Spielstand erscheint ein einmaliger Hinweis im Lauf-Ende-Fenster: „Eisenerz gefunden! Schmelze es ab Schmelze-Level 10 zu Eisenbarren.“ (Text in `LootFeedbackConfig`, Flag im Spielstand.)
- Richtwert fürs Balancing: Ein Spieler, der die Krypta auf Stufe 3+ spielt, findet grob **3–6 Eisenerz pro Stunde**. Für ein Eisenteil braucht er mehrere Stunden – das ist Absicht, Dungeon 2 liefert später deutlich mehr.

---

## 7. Schatz-Goblin

### 7.1 Erscheinen

```gdscript
class_name SchatzGoblinConfig
extends Resource
@export var enabled: bool = true
## Ab dieser Dungeon-Stufe kann er erscheinen
@export var min_tier: int = 1
## Erste Prüfung nach Laufbeginn (Sekunden)
@export var first_check_s: float = 60.0
## Danach alle X Sekunden eine Prüfung
@export var check_interval_s: float = 30.0
## Chance pro Prüfung (0–1)
@export_range(0.0, 1.0) var spawn_chance: float = 0.05
## Keine Prüfung mehr in den letzten X Sekunden eines normalen Laufs
@export var no_spawn_last_s: float = 20.0
## Höchstens so viele pro Lauf (im Endlos-Modus: pro angefangene 5 Minuten)
@export var max_per_run: int = 1
## Der erste Goblin überhaupt ist im n-ten Lauf garantiert (0 = aus). Macht das System früh sichtbar
@export var first_goblin_guaranteed_run: int = 2
```

- Mit den Startwerten: 8 Prüfungen × 5 % ≈ **34 % pro 5-Minuten-Lauf**, plus Pity (6 Läufe) und der garantierte erste Goblin im 2. Lauf.
- Spawn-Ort: am Arenarand, möglichst weit vom Spieler (feste Map ohne Kamera-Verfolgung, er ist also immer sichtbar).
- Kein Spawn während Level-up-Pause, Bosskampf oder Horden-Ereignis-Start (erst nach dessen Ende prüfen).

### 7.2 Auftritt

- Ansage-Text oben mittig: **„Ein Schatz-Goblin ist aufgetaucht!“** (Text, Farbe, Dauer in `SchatzGoblinVisualConfig`).
- Sound `goblin_spawn` (Abschnitt 10).
- Der Goblin spielt `idle` für `taunt_s` (0,8 s) und ist dabei schon treffbar, dann beginnt die Flucht.
- **Goldene Spur:** `CPUParticles2D` mit goldenen Funken hinter ihm, optional ein pulsierender Glanz (`modulate`-Tween oder einfacher Shader, `use_shader`-Schalter wie bei den Boss-Effekten). Alle Werte in `SchatzGoblinVisualConfig`.

### 7.3 Verhalten

```gdscript
class_name SchatzGoblinBehaviorConfig
extends Resource
## Lauftempo in px/s (zum Vergleich: nackter Charakter läuft 400)
@export var move_speed: float = 330.0
## Alle X Sekunden neues Fluchtziel
@export var retarget_interval_s: float = 1.2
## Mindestabstand des Fluchtziels zum Arenarand (px), damit er nicht in Ecken festsitzt
@export var edge_margin_px: float = 80.0
## Zufällige Abweichung des Fluchtziels (px), damit er nicht vorhersehbar läuft
@export var target_jitter_px: float = 120.0
## Nach so vielen Sekunden entkommt er
@export var lifetime_s: float = 15.0
## Dauer der Entkommen-Animation (nicht mehr treffbar)
@export var escape_duration_s: float = 1.0
## Leben = Leben eines normalen Skeletts derselben Stufe × Faktor
@export var hp_factor_vs_skeleton: float = 25.0
## Bei jedem Verlust von X % Leben fällt ein kleiner Spritzer Beute
@export_range(0.0, 1.0) var spill_every_hp_fraction: float = 0.2
@export var spill_table: LootTableDef            ## Start: Kupferbarren 1 (garantiert)
## EXP beim Tod = EXP eines Elites × Faktor
@export var exp_factor_vs_elite: float = 3.0
```

- Fluchtziel: Punkt in der Arena, der möglichst weit vom Spieler entfernt ist (unter Beachtung von `edge_margin_px`) plus `target_jitter_px` Zufall. Läuft **durch** andere Gegner hindurch (keine Separation).
- **Kein Angriff, kein Kontaktschaden.** Er bekommt **nie** Elite-Affixe, Modifikatoren wie „Schwarm“ oder „Teilend“ verdoppeln oder teilen ihn **nicht**.
- Rückstoß und Verlangsamung wirken normal, falls vorhanden (macht ihn erwischbar).
- Nach `lifetime_s`: Entkommen-Animation (kurzer Gold-Blitz, Ausblenden), Text **„Entkommen!“**, Sound `goblin_escape`. Die Spritzer, die bis dahin gefallen sind, bleiben.
- Leben skaliert mit der Stufe über das Skelett derselben Stufe – so bleibt er auf jeder Stufe ungefähr gleich schwer.

### 7.4 Tod und Jackpot

- Death-Animation, großer Gold-Funkenstoß, Sound `rare_drop`, Text „Schatz-Goblin erlegt!“.
- Beute aus `schatz_goblin_table` (**Startwerte**):
  - garantiert: Kupferbarren 15–25, **1 Truhe Silber** (zu 15 % stattdessen Gold – über die `weighted`-Gruppe mit `pick_count = 1`). Die Truhe fällt wie bei Elites **ins Feld** und muss eingesammelt werden (8.1).
  - unabhängig: Glut 3–6 (60 %), Geisteressenz 2–4 (60 %), Knochen 4–8 (60 %), Eisenerz 2–4 (50 %)
- Zählt als **ein Kill** (Meilensteine, Statistik).

### 7.5 Statistik

`AccountStats` bekommt `schatz_goblins_seen`, `schatz_goblins_killed`, `schatz_goblins_escaped` (Anzeige im Profil, eine Zeile).

---

## 8. Truhen

### 8.1 Drop

```gdscript
class_name ChestConfig
extends Resource
## Chance, dass ein Elite eine Truhe hinterlässt (0–1)
@export_range(0.0, 1.0) var elite_chest_chance: float = 0.04
## Höchstens so viele Truhen pro Lauf aus Elites (Schatz-Goblin zählt nicht mit)
@export var max_elite_chests_per_run: int = 3
## Gewichte der Truhen-Stufen
@export var weight_bronze: float = 70.0
@export var weight_silver: float = 25.0
@export var weight_gold: float = 5.0
## Pro Dungeon-Stufe über 1 wird so viel Gewicht von Bronze zu Gold verschoben
@export var gold_shift_per_tier: float = 1.0
```

- **Stufe und Inhalt werden beim Erscheinen gewürfelt** (Lauf-RNG). Das Öffnen am Ende ist **nur Darstellung** – deterministisch und testbar.
- Pity (`chest_gold`) und `max_elite_chests_per_run` zählen **erschienene** Truhen, nicht eingesammelte.

### 8.1a Die Truhe im Feld – der Spieler muss sie einsammeln

Die Truhe fällt beim Elite-Tod (bzw. Schatz-Goblin-Tod) als **Objekt ins Feld**. Sie kommt **nicht** von selbst zum Spieler: Er muss hinlaufen – auch mitten durch die Horde. Das ist der Reiz.

```gdscript
class_name ChestPickupConfig
extends Resource
@export_group("Bild")
## Bild der Truhe im Feld und im Öffnungs-Moment
@export var texture: Texture2D                       ## res://assets/items/schatztruhe.png
## Anzeigehöhe im Feld in Einheiten (Item-Icons sind 24 × 1,5 = 36)
@export var display_size_px: float = 44.0
@export_group("Aufnahme")
## Abstand zur Figur, ab dem die Truhe eingesammelt ist (kein Magnet)
@export var collect_radius_px: float = 26.0
## Magnetismus, Magnetstein und andere Aufsammel-Boni wirken auf Truhen NICHT
@export var ignores_pickup_bonuses: bool = true
@export_group("Lebensdauer")
## Nach so vielen Sekunden verschwindet die Truhe (0 = bleibt bis Laufende)
@export var lifetime_s: float = 0.0
## In den letzten X Sekunden blinkt sie immer schneller
@export var blink_last_s: float = 5.0
## Bei Sieg (Zeit abgelaufen) werden liegende Truhen automatisch eingesammelt
@export var auto_collect_on_victory: bool = false
@export_group("Hervorhebung je Truhen-Stufe")
## Leuchtfarbe unter der Truhe und Farbe des Ansage-Texts
@export var glow_bronze: Color = Color("cd7f32")
@export var glow_silver: Color = Color("c8d2dc")
@export var glow_gold: Color = Color("ffd34d")
## Größe und Puls des Leuchtens
@export var glow_radius_px: float = 34.0
@export var glow_pulse_period_ms: float = 1100.0
## Lichtsäule über Gold-Truhen (gut sichtbar im Gewimmel)
@export var gold_light_beam: bool = true
@export_group("Bewegung")
## Pop-Sprung und Schweben wie bei Items (Magnet-Werte werden ignoriert)
@export var motion: LootMotionConfig
```

- **Domain:** eigenes `ChestField` neben `ItemDropField` (gleiches Muster: `spawn`, `advance(delta_ms, player_position, config) -> Array[RolledChest]`). Bewegung über `LootPickup` mit `pop`/`bob`, aber ohne Übergang in den Magnet-Zustand: eingesammelt, sobald die Figur `collect_radius_px` erreicht. Lebensdauer läuft ab Landung.
- **Szene:** `chests_view.gd` analog zu `item_drops_view.gd`. Unter der Truhe ein pulsierender Leuchtkreis in Stufenfarbe (additiv, `z_index` unter Gegnern), bei Gold zusätzlich eine schmale Lichtsäule. Eine Truhe nutzt **dasselbe Bild für alle Stufen** – die Stufe zeigt das Leuchten, nicht ein Umfärben des Bildes.
- **Erscheinen:** Text „Truhe!“ in Stufenfarbe über dem Elite, kurzer Sound (`sound_chest_drop`, darf `null` sein).
- **Einsammeln:** Truhe fliegt kurz zum HUD-Zähler (Tween 0,3 s), Sound `sound_chest_collect`, der Truhen-Zähler im HUD zählt hoch. Erst **jetzt** gehört die Truhe dem Spieler und wird ins Laufergebnis übernommen.
- **Liegen bleiben (Entscheidung Daniel, 19.11.2026):** Truhen bleiben **den ganzen Lauf** liegen (`lifetime_s = 0`). Die Zeitgrenze bleibt nur als Option in der Config (> 0 = verschwindet nach X s mit Blinken und Text „Truhe verloren“). Nicht eingesammelte Truhen bei Tod oder Laufende sind verloren (außer `auto_collect_on_victory`).
- **Beim Tod im Dungeon** bleiben alle **eingesammelten** Truhen erhalten (Grundsatz „keine Beute verloren“ gilt für Eingesammeltes).
- Die Lauf-Statistik zählt „Truhen: 3 eingesammelt, 1 verloren“.

### 8.1b Grafik `schatztruhe.png`

- Liegt unter `res://assets/items/schatztruhe.png`: **ein Einzelbild, 1254 × 1254 px**, Pixel-Art-Stil, transparenter Rand (Inhalt etwa x 41–1222, y 152–1183).
- Für das Feld eine **verkleinerte Kopie** `res://assets/items/schatztruhe_64.png` erzeugen (auf den Inhalt zuschneiden, auf 64 × 64 px skalieren, Original nicht verändern) und in `ChestPickupConfig.texture` eintragen. Im Öffnungs-Moment am Lauf-Ende (8.3) das **Original** groß zeigen (ca. 128–160 px).
- Import-Filter so wählen, dass die Truhe neben den 24-px-Icons scharf wirkt (testen: Nearest auf der 64-px-Kopie vs. Linear mit Mipmaps). Ergebnis in der Zusammenfassung nennen.
- In `docs/sprites.md` und `docs/asset-lizenzen.md` eintragen (Quelle von Daniel erfragen, falls nicht bekannt).
- Optional später: eigene Bilder für Silber/Gold oder ein geöffnetes Bild für den Öffnungs-Moment – dann nur `texture` je Stufe tauschen.

### 8.2 Inhalte (Startwerte)

| Truhe | Garantiert | Auswahl | Unabhängig |
|---|---|---|---|
| **Bronze** | Kupferbarren 3–6 | 1 aus Glut/Geisteressenz/Knochen, je 1–3 | Eisenerz 1 (5 %, ab Stufe 3) |
| **Silber** | Kupferbarren 6–10 | 2 aus Glut/Geisteressenz/Knochen, je 2–4 | Eisenerz 1–2 (25 %) |
| **Gold** | Kupferbarren 10–16, Glut 2–5, Geisteressenz 2–5, Knochen 2–5 | – | Eisenerz 2–4 (60 %) |

**Highlight-Platz (Folge-PRDs):** Verbrauchsgüter in allen Truhen (`PRD_Verbrauchsgueter_Verbannen.md`, Abschnitt 8), Relikte in Silber 35 % und Gold 100 % (`PRD_Sockel_Praegen.md`, Abschnitt 9). Die Truhen-Tabellen müssen deshalb **mehrere Gruppen** würfeln können – entweder mehrere `LootTableDef` je Truhe oder mehrere `weighted`-Gruppen. Claude Code entscheidet in Etappe 5 und nennt die Lösung in der Zusammenfassung.

### 8.3 Öffnen am Lauf-Ende

- Das Lauf-Ende-Fenster (Abschnitt 9) zeigt zuerst die eingesammelten Truhen in einer Reihe (Original-Bild `schatztruhe.png` groß, Leuchten in Stufenfarbe dahinter).
- Pro Truhe: Wackeln (`Tween`, `shake_s` 0,5 s) → Aufspringen → die Inhalte fliegen als Icons mit Menge heraus und sammeln sich in der Beuteliste. Nächste Truhe nach `delay_between_s` (0,3 s). Gold-Truhen wackeln länger und leuchten.
- Seltene Inhalte (`is_rare`) blitzen in Seltenheitsfarbe und spielen `rare_drop`.
- **Überspringen:** Klick oder Leertaste öffnet alle restlichen Truhen sofort.
- Alle Zeiten in `ChestRevealConfig`.

### 8.4 Speichern

Die gesamte Beute des Laufs (inkl. Truhen-Inhalte) wird **vor** dem Öffnungs-Moment gutgeschrieben und gespeichert.

### 8.5 Grafik

Bild: `schatztruhe.png` (siehe 8.1b) im Feld und im Öffnungs-Moment. Fehlt das Bild, zeichnet Godot einen einfachen Ersatz (Rechteck mit Deckel in Stufenfarbe), damit alles ohne Grafik testbar bleibt.

---

## 9. Lauf-Ende-Beuteübersicht

Erweiterung des bestehenden Lauf-Ende-Fensters, keine neue Szene, falls vermeidbar:

1. Truhen öffnen (Abschnitt 8.3)
2. **Beuteliste:** alle Materialien des Laufs mit Icon und Menge, sortiert nach Seltenheit; Quelle als kleines Symbol (Gegner / Elite / Goblin / Truhe)
3. Schatz-Goblin-Ergebnis, falls einer da war: „erlegt“ oder „entkommen“
4. Falls `PRD_Account_Meilensteine.md` umgesetzt ist: „Noch X Kills bis zum nächsten Meilenstein“ (Fortschrittsbalken). Sonst wird die Zeile ausgeblendet.
5. Einmal-Hinweis „Erstes Eisenerz“ (Abschnitt 6)

---

## 10. Beute-Feedback & Sound

```gdscript
class_name LootFeedbackConfig
extends Resource
## Einträge unter dieser Chance gelten als "selten" (Blitz + Sound)
@export_range(0.0, 1.0) var rare_threshold: float = 0.10
@export var sound_goblin_spawn: AudioStream
@export var sound_goblin_escape: AudioStream
@export var sound_chest_open: AudioStream
@export var sound_chest_drop: AudioStream
@export var sound_chest_collect: AudioStream
@export var sound_rare_drop: AudioStream
@export var first_iron_hint_text: String = "Eisenerz gefunden! Schmelze es ab Schmelze-Level 10 zu Eisenbarren."
```

- **`UpgradePoolConfig.legendary_sound` wird endlich gesetzt** (passender Sound aus `SoundEffekte/_Auswahl_Spiel_Godot`, Gruppe UI oder Zauber). Derselbe Sound darf für `sound_rare_drop` verwendet werden.
- Sounds aus der vorhandenen Auswahl wählen und nach `res://assets/audio/` kopieren (nur die verwendeten, nicht den ganzen Ordner). Vorschlag in der Zusammenfassung nennen, Daniel entscheidet.
- Gibt es schon den Audio-Manager aus `PRD_Sound_System.md`, läuft alles darüber (Bus „SFX“). Sonst einfacher `AudioStreamPlayer` – später ohne Codeänderung umhängbar. Jeder Sound darf `null` sein (dann still, kein Fehler).

---

## 11. Eisenteile in der Schmiede

### 11.1 Items

Fünf Eisenteile analog zu den fünf Kupferteilen – **gleiche Formen** wie das jeweilige Kupfer-Gegenstück, damit Spieler ihr Raster nicht umbauen müssen.

| Neue ID (Vorschlag) | Anzeige | Gegenstück | Schmiede-Lvl |
|---|---|---|---|
| `iron_helmet` | Eisenhelm | Kupferhut (`iron_hat`!) | 10 |
| `iron_shoulders` | Eisenschultern | Kupferschultern | 11 |
| `iron_gloves` | Eisenhandschuhe | Kupferhandschuhe | 12 |
| `iron_greaves` | Eisenbeinschienen | Kupferbeinschienen | 13 |
| `iron_boots` | Eisenstiefel | Kupferstiefel | 14 |

- **`iron_hat` bleibt der Kupferhut** (Spielstand-Kompatibilität). Die Eisen-IDs dürfen nicht mit `iron_hat` kollidieren. Falls das Projekt ein anderes Namensschema hat, daran anpassen.
- **Werte:** je Wert = Kupfer-Gegenstück × **1,5** (gerundet wie bei den Kupferteilen), **einmalig ausgerechnet und als feste Zahlen in die Item-`.tres` geschrieben** – nicht zur Laufzeit berechnet. Daniel stellt danach jedes Teil einzeln nach.
- Gegen die **Balancing-Leiter** (`docs/PRD_Balancing_Leiter.md`) prüfen und das Ergebnis in der Zusammenfassung nennen (liegt ein volles Eisenset im Budget?).

### 11.2 Rezepte

- Kosten: **gleiche Barrenzahl wie das Kupfer-Gegenstück, aber in Eisenbarren**, plus die Zusatzmaterialien des Kupfer-Gegenstücks **verdoppelt** (Glut/Geisteressenz/Knochen – je nachdem, was das Kupferrezept heute nutzt).
- XP: Kupfer-XP × 1,6 (Startwert, in den Rezepten).
- Sofortige Herstellung wie alle Rezepte (keine Herstellzeit).
- Upgrade/Zerstören über das bestehende Verbessern-Fenster, ohne Sonderlogik.
- Level-up-Meldung der Schmiede nennt neue Rezepte (wie beim Juwelier).

### 11.3 Schmiede-Level

Schmiede-Cap ist 20. Prüfen, ob die XP-Kurve Level 10–14 mit Kupfer-Rezepten realistisch erreichbar macht. Falls nein: in der Zusammenfassung melden, **nicht** eigenmächtig die Kurve ändern.

---

## 12. Assets: Schatz-Goblin-Sprite (vorbereitet)

**Liegt bereits im Projekt (19.11.2026):** `res://assets/enemies/loot_goblin/` (drei PNGs). Kopie mit `loot_goblin_frames.tres` zusätzlich in Google Drive unter `G:\Meine Ablage\WebGame\EnemySprites\LootGoblin\`.

**Quelle:** „Tiny RPG Character Asset Pack 01 v2.0 – Full 22 Characters“, Figur **Orc** (der kleine grüne Orc mit Axt – das Pack hat keinen eigenen Goblin). **Bearbeitung:** Hautfarbe per Paletten-Tausch von Grün auf Gold umgefärbt (6 Grüntöne → 6 Goldtöne), sonst Pixel für Pixel unverändert. Form wie überall im Projekt: eine Zeile, Bilder 100 × 100 px, Figur schaut nach rechts, nach links wird gespiegelt. Bewusst ohne Hurt-Animation.

| Datei | Bilder | Clip |
|---|---|---|
| `loot_goblin_walk.png` | 8 | `walk`: 1–8, 10 fps, Schleife – Flucht |
| `loot_goblin_idle.png` | 6 | `idle`: 1–6, 8 fps, Schleife – Auftritt/Verspotten (7.2) |
| `loot_goblin_death.png` | 4 | `death`: 1–4, 10 fps, einmal |
| `loot_goblin_frames.tres` | – | fertige `SpriteFrames` mit diesen drei Clips |

**Aufgabe:**
1. Die drei PNGs liegen schon unter `res://assets/enemies/loot_goblin/`. Godot erzeugt die `.import`-Dateien beim nächsten Öffnen (Filter **Nearest** wie bei den anderen Pixel-Sprites); sie gehören mit ins Repository.
2. Die Clips werden **nach Projektmuster per Code aus den Sheets** gebaut (wie `shield_bearer_look.gd` / `sprite_sheet_math.gd`). Die `.tres` aus dem Drive wird dafür nicht gebraucht.
3. `docs/sprites.md` und `docs/asset-lizenzen.md` ergänzen (Quelle, Umfärbung, Lizenz wie das Original-Pack).
4. Falls es einen normalen Goblin-Gegner mit dem grünen Orc-Sprite gibt: Der Schatz-Goblin ist durch Gold, Funkenspur und Ansage klar unterscheidbar. Zusätzlich darf er per Config 10–20 % größer skaliert werden (`scale` in `SchatzGoblinVisualConfig`, Start 1,15).

---

## 13. Dungeon-Freischaltung

```gdscript
class_name UnlockConditionDef
extends Resource
enum Kind { NONE, BOSS_DEFEATED, DUNGEON_TIER_REACHED }
@export var kind: Kind = Kind.NONE
## Bei BOSS_DEFEATED: boss_id aus boss_roster.tres, z. B. &"warlock"
@export var boss_id: StringName = &""
## Bei DUNGEON_TIER_REACHED: Dungeon und Stufe
@export var dungeon_id: StringName = &""
@export var tier: int = 1
## Anzeige im gesperrten Zustand, z. B. "Besiege den Warlock"
@export var locked_text: String = ""
```

- `DungeonDef` bekommt `@export var unlock_condition: UnlockConditionDef` (`null` = frei). Krypta: `null`.
- Reine Funktion `DungeonUnlock.is_unlocked(def, account_stats) -> bool` (Boss-Siege kommen aus den bestehenden Boss-Statistiken).
- **Dungeon-Auswahl:** Gesperrte Dungeons erscheinen ausgegraut mit Schloss-Symbol und `locked_text`. Beim ersten Freischalten: Hinweis „Neuer Dungeon freigeschaltet: …“ im Ergebnisfenster des auslösenden Kampfes.
- In diesem PRD gibt es noch **keinen** zweiten Dungeon. Getestet wird mit Unit-Tests und einem **Debug-Dummy-Dungeon** (nur Debug-Build, Kopie der Krypta mit `unlock_condition = BOSS_DEFEATED(warlock)`), der in Release-Builds nicht erscheint.
- Gesperrte Dungeons sind auch in der Info-Box gesperrt (Hover zeigt nur Name + Bedingung).

---

## 14. Spielstand

- Neu: `PityState` (persistente Zähler), Schatz-Goblin-Statistik, Flag „erstes Eisenerz gesehen“, Lauf-Zähler für `first_goblin_guaranteed_run`, Flags „Dungeon-Freischaltung angezeigt“.
- Schema-Version erhöhen, Migration: alte Stände laden mit leeren Zählern und `false`-Flags.
- Neue Items (Eisenteile) und Material (`iron_ore`, Eisenbarren) über die bestehenden Strukturen.

---

## 15. Dev-Werkzeuge (nur `OS.is_debug_build()`)

Im bestehenden Debug-Panel bzw. per Debug-Taste:
- Schatz-Goblin **sofort spawnen**
- Truhe geben (Bronze/Silber/Gold)
- Eisenerz/Eisenbarren geben
- Pity-Zähler anzeigen und zurücksetzen
- Debug-Dummy-Dungeon ein/aus
- „Beute-Simulation“: X Kills auf Stufe Y würfeln und Ergebnis als Tabelle in die Konsole (Balancing-Hilfe)

---

## 16. Tests (GUT, headless)

- `LootRoller`: garantiert/unabhängig/Auswahl; `min_tier`/`max_tier`; Mengen in Grenzen; Zusammenfassen gleicher IDs; `reward_multiplier` rundet auf; fester Seed = gleiches Ergebnis; `pick_count` größer als Gruppe = alle ohne Fehler.
- **Migration:** 100.000 simulierte Kills je Gegnertyp ergeben ±2 % der alten Ausbeute.
- `PityState`: Garantie genau beim n-ten Versuch; Treffer setzt zurück; persistente Zähler überstehen Speichern/Laden.
- Eisen-Teaser: unter Stufe 3 nie Eisen von Elites; ab Stufe 3 Pity greift bei 60.
- Schatz-Goblin: Prüfzeitpunkte (60 s, dann alle 30 s, nicht in den letzten 20 s); höchstens 1 pro Lauf; garantierter erster Goblin im 2. Lauf; Pity nach 6 Läufen; nie Affixe; Leben = Skelett × 25 auf mehreren Stufen; Spritzer bei jedem 20-%-Verlust genau einmal; Entkommen nach 15 s gibt keine Jackpot-Beute; Kill zählt als 1.
- Fluchtziel liegt immer innerhalb Arena minus `edge_margin_px`.
- Truhen: Chance und Cap pro Lauf; Gewichte inkl. `gold_shift_per_tier`; Inhalt beim Drop gewürfelt, Öffnen ändert nichts; Gold-Pity bei 25; Pity und Cap zählen erschienene Truhen; Truhe wird erst beim Erreichen von `collect_radius_px` eingesammelt; Magnet-/Aufsammel-Boni wirken nicht auf Truhen; nach `lifetime_s` verschwindet sie (0 = nie); nicht eingesammelte Truhen sind bei Tod/Laufende weg, eingesammelte bleiben; `auto_collect_on_victory` sammelt liegende Truhen bei Sieg ein.
- Boss-Material: nur bei Sieg, Item-Beute unverändert.
- Eisenteile: Formen identisch zum Kupfer-Gegenstück; Werte = Kupfer × 1,5 (Stichprobe je Teil); Rezeptkosten; Level-Anforderungen; `iron_hat` unverändert.
- `DungeonUnlock`: alle drei Arten; gesperrt ohne Sieg, frei nach Sieg.
- Config: jede neue `.tres` lädt, `validate()` meldet keine Probleme (Chancen 0–1, `min_amount ≤ max_amount`, Gewichte ≥ 0, keine unbekannten `item_id`s).
- Spielstand-Migration: alter Stand lädt fehlerfrei.

---

## 17. Abnahmekriterien

1. Alle heutigen Drops kommen aus den neuen Beute-Tabellen, die Ausbeute ist unverändert, die alte Drop-Logik ist entfernt.
2. Die Info-Box zeigt die Drops aus den Tabellen inkl. Eisenerz, Truhen und Schatz-Goblin – ohne eigene Pflege.
3. Ab Krypta-Stufe 3 droppen Elites selten Eisenerz. Das erste Eisenerz zeigt den Einmal-Hinweis.
4. Der Schatz-Goblin erscheint mit Ansage, Sound und goldener Spur, läuft weg, verliert Beute-Spritzer bei Treffern, gibt beim Tod den Jackpot inkl. Truhe und entkommt sonst nach 15 s mit „Entkommen!“.
5. Der Schatz-Goblin ist auf einen Blick vom normalen Goblin bzw. allen anderen Gegnern zu unterscheiden.
6. Elites droppen selten Truhen, die mit Leuchten in Stufenfarbe im Feld liegen (Grafik `schatztruhe.png`). Der Spieler muss hinlaufen, um sie einzusammeln; sie bleiben bis zum Laufende liegen. Am Lauf-Ende öffnen sie sich nacheinander mit Animation, seltene Inhalte blitzen mit Sound, Klick/Leertaste überspringt. Die Beute ist schon vorher gespeichert.
7. Beim Tod im Dungeon geht keine eingesammelte Beute verloren, auch keine eingesammelte Truhe.
8. `legendary_sound` ist gesetzt und erklingt bei legendären Karten und seltener Beute.
9. Bosse geben bei Sieg zusätzlich Material laut Tabelle; die Warlock-Item-Auswahl ist unverändert.
10. Die Schmiede bietet 5 Eisenteile ab Level 10–14, gleiche Formen wie Kupfer, Werte ×1,5, herstellbar mit Eisenbarren + Zusatzmaterial.
11. Ein Dungeon mit `unlock_condition` ist gesperrt, bis die Bedingung erfüllt ist, und wird dann mit Hinweis freigeschaltet (getestet mit dem Debug-Dummy).
12. Jeder Zahlenwert steht kommentiert in einer `.tres` und wirkt ohne Codeänderung; Schatz-Goblin, Truhen und Eisen-Teaser sind einzeln abschaltbar.
13. Alte Spielstände laden fehlerfrei.
14. Dev-Werkzeuge nur im Debug-Build.
15. Alle Tests grün, keine Fehler oder Warnungen im Godot-Output, `tools/check.ps1` grün.

---

## 18. Etappen für Claude Code

Nach jeder Etappe `tools/check.ps1` grün, Commit, kurzer Bericht, **Stopp**. Logik und Szenen in getrennten Commits (Regel 7).

1. **Beute-Tabellen + Migration** (4.1–4.4, 5): Resources, `LootRoller`, `PityState`, Krypta-Tabellen 1:1, Migrationstest, alte Logik entfernen, Info-Box umhängen. *Kein sichtbarer Unterschied im Spiel.*
2. **Eisen-Teaser + Boss-Material** (4.5, 6): Elite-Zusatztabelle, Boss-Material-Tabellen, Einmal-Hinweis.
3. **Eisenteile in der Schmiede** (11): Items, Rezepte, Balancing-Check.
4. **Schatz-Goblin** (7, 12): Assets einbinden, Spawn-Logik, Verhalten, Jackpot, Statistik, Optik.
5. **Truhen + Lauf-Ende** (8, 9): Drop, Truhe im Feld (`ChestField`, `chests_view`, 64-px-Kopie der Grafik), Einsammeln, Lebensdauer, HUD-Zähler, Öffnungs-Moment, Beuteliste.
6. **Sound & Feedback** (10): Sounds auswählen (Vorschlag an Daniel), `legendary_sound`, seltene Blitze.
7. **Dungeon-Freischaltung** (13): `UnlockConditionDef`, Auswahl-Anzeige, Debug-Dummy.
8. **Abschluss:** Dev-Werkzeuge, Patchnotes/CHANGELOG, `01_STAND_IMPLEMENTIERT.md` aktualisieren, Akzeptanzkriterien durchgehen.

---

## 19. Offen / später

- **Reihenfolge der Umsetzung:** dieses PRD → `PRD_Verbrauchsgueter_Verbannen.md` → `PRD_Sockel_Praegen.md` → `PRD_Relikte_Katalog.md`. Jedes PRD ist einzeln spielbar abgeschlossen.

- **Boss-Tor-Zuordnung** (Warlock → Dungeon 2, Deathknight → Dungeon 3) ist ein Vorschlag – Daniel bestätigt beim Dungeon-2-PRD. Da es nur Daten sind, kostet eine Änderung nichts.
- **Dungeon 2** (Arbeitstitel „Verlassene Mine“): eigenes PRD mit Gegner-Set aus den Packs, Director-Kurve, Eisen als Hauptdrop, eigenem Boss-Tor.
- **Juwelier-Eisen** (Rahmen, Schmuck) und **Mithril** – eigene PRDs.
- **Truhen:** „Bei Laufende nicht eingesammelt = verloren“ ist Startwert – nach Testläufen prüfen (`auto_collect_on_victory = true` als Alternative).
- **Balancing nach Testläufen:** Goblin-Chance und -Leben, Truhen-Chance und -Cap, Eisen-Menge pro Stunde, Eisenteil-Werte.
- Mögliche Erweiterungen, die das System schon trägt: weitere seltene Sondergegner, Modifikator „Blutmond“ (mehr Spawns, mehr Beute), tägliche Herausforderung mit festem Seed.
