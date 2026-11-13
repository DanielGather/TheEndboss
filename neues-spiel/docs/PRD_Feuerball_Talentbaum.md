# PRD – Feuerball-Talentbaum (Kill-basierte Meisterschaft, Godot 4)

**Projekt:** TheEndboss – Godot 4.7 (GDScript)
**Bereich:** Account-weite Meta-Progression pro Fähigkeit – Talentbaum für den Feuerball, freigeschaltet durch kumulative Kills dieser Fähigkeit. Generisches Datenmodell für spätere weitere Fähigkeits-Bäume.
**Grundlage:** `KONZEPT_Feuerball_Talente_Meta_Progression.md` (Teil A). Bei Widersprüchen gilt **dieses PRD**.
**Ersetzt:** `PRD_Talente_Meisterschaft_Qualitaet.md` und `KONZEPT_Talente_Meisterschaft.md` fachlich vollständig (bitte archivieren/löschen – beide gehen von gestrichenen Ausrüstungsslots, Herstellzeiten und EP-durch-Schaden aus).
**Voraussetzungen:**
- Dungeon-Upgrade-System ist umgesetzt (`UpgradeDef`, `UpgradeEffect`-Klassen `StatEffect`/`BehaviorEffect`/…, Tags, `UpgradeRoller`, `RunUpgradeState` – siehe `PRD_Faehigkeiten_Upgrades_Seltenheit.md`).
- Feuerball existiert als Start-Fähigkeit mit Tags `projektil`, `feuer` (siehe genanntes PRD, Abschnitt 4.1).
- Spielstand mit Schema-Version + Migration existiert (siehe `PRD_Statistik_Bestzeiten.md`, A5).
- Boss-Kampf und Dungeon-Modus sind umgesetzt (01_STAND_IMPLEMENTIERT.md).
**Stand:** 13.11.2026 · Version 1.1

**Entscheidungen mit Daniel (13.11.2026, gelten vor dem Text unten):**
- **Boss-Kampf:** Feuerball-Kills im Boss-Kampf (Boss und seine Nebenziele) **zählen** für den Baum, die Talente **wirken nur im Dungeon**. Der Boss-Feuerball hat keine Level-up-Upgrades; die Anbindung dort folgt später in einem eigenen Schritt.
- **Rang 2:** „Aufprall“ und „Durchschlag“ entfallen (beides gibt es schon als Level-up-Karte). Rang 2 bietet stattdessen drei eigene Verhalten: **Versengen** (getroffene Gegner nehmen 3 s lang 10 % mehr Schaden aus allen Quellen), **Weitschuss** (+10 % Schaden je 150 px Flugstrecke, höchstens +40 %), **Rückstoß** (Treffer stoßen Gegner 50 px zurück).
- **Talente-Screen:** eigener Eintrag „Talente“ in der Hauptnavigation, kein Tab im Charakter- oder Profilbereich.
- **Ablauf:** erst der Kern (Kill-Zählung, Datenmodell, Spielstand, Rang 1, Talente-Screen, Anzeige am Lauf-/Kampfende, Dev-Werkzeuge), dann Spieltest; die Verhalten von Rang 2–5 folgen danach. Etappen in `docs/migration/PLAN.md`.

---

## 1. Ziel

1. Der Feuerball sammelt **eigene Kills** – kumulativ über den ganzen Account, nicht nur im laufenden Lauf – und schaltet bei Kill-Schwellen Ränge eines **Talentbaums** frei.
2. Pro Rang wird zwischen **2–3 Optionen** gewählt (Gabelung). Die Wirkung nutzt **ausschließlich vorhandene Effekt-Resources** aus dem Upgrade-System (`StatEffect`, `BehaviorEffect`, …) – kein zweites Effektsystem.
3. Das Datenmodell ist **generisch für mehrere Fähigkeiten** gebaut (`ability_id`-Feld, Kill-Zählung als Dictionary), auch wenn der MVP **nur einen Baum (Feuerball)** freischaltet. Ein zweiter Baum ist später nur eine neue `.tres`, kein Codeumbau.
4. Rang 5 schaltet eine **neue Level-up-Karte** im bestehenden Dungeon-Upgrade-Pool frei, abhängig von der auf Rang 4 gewählten Option.
5. Der Baum wirkt in **Dungeon und Bosskampf**. Umskillen ist **kostenlos**, jederzeit außerhalb eines laufenden Dungeon-Laufs/Bosskampfs.

**Grundprinzip (wie in allen PRDs):** Keine Magic Numbers im Code. Jeder Wert steht in einer **`.tres`-Resource**, ist im **Inspector** bearbeitbar und hat einen deutschen `##`-Doc-Kommentar (Einheit + Beispiel). Ein neuer Talentbaum für eine andere Fähigkeit = neue `.tres`, ohne Codeänderung, solange er vorhandene Effekttypen nutzt.

**Vor dem Start – bestehenden Code lesen:**
- Wie wird aktuell ein Kill gezählt (für `DungeonRun`-Ergebnis → `AccountStats.dungeon_best_kills`, siehe `PRD_Statistik_Bestzeiten.md` A2)? Läuft das über ein Signal (`enemy_died`, `kill_registered` o. ä.)? Trägt dieses Ereignis bereits Information darüber, welche Fähigkeit/welches Projektil den Kill verursacht hat, oder nur „Spieler hat getötet“?
- Falls es noch **keine** `source_ability_id` am Kill-Ereignis gibt (das Lebensraub-Koeffizienten-Konzept aus `PRD_Faehigkeiten_Upgrades_Seltenheit.md`, Abschnitt 4.1, sieht sie pro Fähigkeit vor, aber ggf. nur für Heilung, nicht für Kill-Zählung) – wird sie **in diesem PRD ergänzt** (Abschnitt 4.1). Prüfen, ob Schaden/Treffer bereits einen Fähigkeits-Bezug mitführen (z. B. über `AbilityStatCalc`/`AbilityDef` aus dem Upgrade-PRD), an den sich das anhängen lässt, statt eine komplett neue Signalkette zu bauen.
- Wie ist der Feuerball selbst umgesetzt (Szene, Projektil-Node, Treffer-/Schadenslogik)? Wo entsteht der tödliche Treffer (im Projektil-Skript, im Gegner-Skript, zentral im Dungeon)?
- Wie berechnet der Dungeon die effektiven Fähigkeitswerte (`AbilityStatCalc.compute` o. ä. aus dem Upgrade-PRD)? Dort müssen Mastery-Effekte **vor** den Lauf-Upgrades angewendet werden (Abschnitt 4.4).
- Wie ist `UpgradeDef`/`UpgradeRoller` konkret implementiert – reicht ein zusätzliches Feld `required_mastery_node`, oder gibt es dafür schon ein Konzept für bedingte Pool-Einträge?
- Wie ist der Spielstand aufgebaut (`SaveData`, `AccountStats`, Migration/Schema-Version)? Wo passt ein neuer Account-weiter Block `AbilityMasteryState` am besten hin?
- Gibt es bereits einen Profil-/Charakter-Tab, der sich als Vorlage für einen neuen „Feuerball-Talente“-Tab eignet (z. B. das Dungeon-Charakterfenster mit Kunstwerk-Effekten aus `01_STAND_IMPLEMENTIERT.md`)?
- Test-Framework (GUT/gdUnit4) wie in den anderen PRDs.

**Bestehende Strukturen und Namenskonventionen erweitern statt parallel neu bauen.** Die Namen hier sind Vorschläge. Abweichungen kurz in der Zusammenfassung nennen.

---

## 2. Scope

### In Scope
- `source_ability_id` an Kill-Ereignissen (falls noch nicht vorhanden) + generischer Account-Kill-Zähler pro Fähigkeit
- Generisches Talentbaum-Datenmodell (`AbilityMasteryTreeDef`, `MasteryRankDef`, `MasteryNodeDef`) – wiederverwendet `UpgradeEffect`-Klassen
- Ein konkreter Baum: **Feuerball**, 5 Ränge, Kill-Schwellen 200 / 1.000 / 3.000 / 7.500 / 15.000
- Rang-1–4-Effekte (Schaden, Geschosstempo, Explosion, Durchdringen, Brand-DoT, Bumerang, Sonnenfeuer/Splitterglut/Glutsamen als neue `BehaviorEffect`-Szenen nach dem Muster von Funkenseelen/Feuersturm)
- Rang-5-Freischaltung einer neuen Level-up-Karte im bestehenden Pool, abhängig von Rang 4 (`required_mastery_node`)
- Speicherung des Fortschritts (Kill-Zähler pro Fähigkeit, gewählte Optionen pro Rang), Migration
- Kostenloses Umskillen außerhalb von Dungeon/Bosskampf
- UI: Feuerball-Talente-Screen (Glyphe/Baum-Darstellung), Fortschrittsanzeige am Lauf-/Kampfende bei neuem Rang
- Dev-Werkzeuge (nur Debug-Build)

### Out of Scope (später)
- Weitere Fähigkeits-Bäume (Feuermantel, Feuerwelle, Funkenseelen, Feuersturm) – das Datenmodell muss sie ohne Umbau aufnehmen können, sie werden aber nicht in diesem PRD angelegt
- Account-Meilensteine/Gesamt-Kill-Boni – eigenes PRD (`PRD_Account_Meilensteine.md`)
- Runen-System, Grimoire/geheime Knoten (alte Konzept-Ideen)
- Normiert-Modus/Rangliste

---

## 3. Begriffe

| Begriff | Bedeutung |
|---|---|
| **Talentbaum / Mastery-Baum** | Account-weiter, dauerhafter Fortschritt für eine Fähigkeit, freigeschaltet durch deren Kills |
| **Fähigkeits-Kills** | Kills, deren `source_ability_id` der Fähigkeit dieses Baums entspricht |
| **Rang** | Stufe im Baum, freigeschaltet ab einer Kill-Schwelle |
| **Gabelung** | Auswahl einer von 2–3 Optionen auf einem Rang |
| **Meisterkarte** | Die auf Rang 5 freigeschaltete, zusätzliche Level-up-Karte im Dungeon-Pool |

---

## 4. Datenmodell

### 4.1 Kill-Ereignis mit Fähigkeits-Bezug

Jedes tödliche Treffer-Ereignis trägt ab jetzt die verursachende Fähigkeit:

```gdscript
## Ergebnis eines Kills, an alle interessierten Systeme gemeldet (Statistik, Mastery, ggf. Loot).
class_name KillEvent
extends RefCounted

## ID der Fähigkeit, die den Kill verursacht hat, z. B. &"fireball". Leer = nicht zuordenbar
## (z. B. Umgebungsschaden) – zählt nicht für Mastery-Bäume.
var source_ability_id: StringName
## true, wenn das Ziel ein Elite war (für spätere Erweiterungen, hier nicht genutzt)
var was_elite: bool = false
```

- Entsteht an derselben Stelle, an der heute schon `AccountStats.dungeon_best_kills` hochgezählt wird bzw. die Dungeon/Boss-Ergebnisstruktur Kills sammelt. Dort wird zusätzlich `source_ability_id` mitgeführt (aus dem Treffer, der den Kill ausgelöst hat – Projektil/Aura/Behavior kennt seine eigene `ability_id` bereits durch die Tags/`AbilityDef` aus dem Upgrade-PRD).
- Ein `AbilityMasteryTracker` (Autoload oder Teil des bestehenden Kill-Zählers) summiert pro Lauf/Kampf `kills_per_ability: Dictionary[StringName, int]`. Gutschrift an den Account-Zähler **am Ende** von Lauf/Kampf (auch bei Tod/Abbruch), wie beim bestehenden `record_combat_totals`.
- Kills ohne zuordenbare Fähigkeit (z. B. durch Fallschaden, falls es den gibt) zählen für **keinen** Mastery-Baum, aber weiterhin für `AccountStats.dungeon_best_kills` (unverändert).

### 4.2 `AbilityMasteryTreeDef` (generisch)

```gdscript
class_name AbilityMasteryTreeDef
extends Resource

## Fähigkeit, zu der dieser Baum gehört, z. B. &"fireball". Muss zu einer source_ability_id passen.
@export var ability_id: StringName
@export var display_name: String
## Optik des Baums (Positionen der Knoten), siehe Abschnitt 8.2
@export var glyph_layout: MasteryGlyphLayout
@export var ranks: Array[MasteryRankDef] = []
```

```gdscript
class_name MasteryRankDef
extends Resource

## Kumulative Kills dieser Fähigkeit, ab denen dieser Rang wählbar wird
@export var required_kills: int = 200
## 2–3 Optionen. Genau 1 Option = wird automatisch gewählt, sobald freigeschaltet (für Rang 5 genutzt)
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
## Nur relevant auf dem letzten Rang: welche Level-up-Karte dieser Knoten freischaltet
@export var unlocks_card: UpgradeDef
```

- `ability_id` macht den Baum **generisch**: `AbilityMasteryState` (4.3) hält `Dictionary[StringName, AbilityMasteryProgress]`, keyed auf `ability_id`. Ein zweiter Baum braucht nur eine neue `.tres` mit anderer `ability_id` plus Eintrag in `mastery_pool_config.tres` (4.5) – kein Codeumbau.
- Effekte werden wie im Upgrade-PRD berechnet (`ADD_PERCENT` addiert, `MULTIPLY` multipliziert, Limits aus `dungeon_settings.tres`/`upgrade_pool_config.tres`). Mastery-Effekte werden in der Fähigkeitswert-Berechnung (`AbilityStatCalc.compute`) als **dauerhafte Modifikatoren der Quelle `mastery`** behandelt, die **vor** den Lauf-Upgrades angewendet werden (Reihenfolge: Basis → Ausrüstung/Meilensteine (Teil B) → Mastery → Lauf-Upgrades).
- Fehlende Effekttypen für Rang 2–4 (Explosion, Durchdringen, Brand-DoT, Bumerang, Sonnenfeuer, Splitterglut, Glutsamen) werden als neue `BehaviorEffect`-Szenen gebaut, nach demselben Muster wie Funkenseelen/Feuersturm (eigene Params-Resource, eigene Szene, `source_ability_id = &"fireball"` an ihren eigenen Treffern, damit sie selbst wieder für die Feuerball-Mastery zählen).

### 4.3 Account-Fortschritt

```gdscript
class_name AbilityMasteryProgress
extends RefCounted

var ability_id: StringName
## Kumulative Kills dieser Fähigkeit über den ganzen Account
var total_kills: int = 0
## Gewählte Option je Rang-Index (0-basiert). -1 = noch nicht gewählt
var chosen_option_index: Array[int] = []
```

- Gespeichert im Spielstand als neuer Block, z. B. `AccountStats.ability_mastery: Dictionary[StringName, Dictionary]` (Schlüssel `total_kills`, `chosen_option_index`) – reiht sich neben die bestehenden `AccountStats`-Felder aus `PRD_Statistik_Bestzeiten.md` ein.
- Neue Schema-Version (fortlaufend zur in A5 des Statistik-PRD beschriebenen Migration). Fehlender Block beim Laden → leeres Dictionary, kein Fehler.
- `total_kills` wird **nie verringert**, auch nicht durch „Fortschritt zurücksetzen“ im Profil, es sei denn, Daniel entscheidet das später explizit (siehe Offene Punkte) – dieses PRD trifft dazu keine Festlegung, da die Reset-Buttons laut Konzept aktuell nur Test-Werkzeuge sind.

### 4.4 Freischaltung & Anwendung

- Ein Rang ist **freigeschaltet**, sobald `total_kills >= required_kills`. Bis eine Option gewählt ist, wirkt der Rang **nicht** (außer bei genau 1 Option, dann automatisch gewählt – für Rang 5 genutzt).
- Gewählte Knoten liefern ihre `effects` an `AbilityStatCalc.compute` als Quelle `mastery`, gefiltert auf die Fähigkeit mit dieser `ability_id` (plus ggf. `tag_filter`, wenn ein Effekt nur auf bestimmte Tags wirken soll).
- `BehaviorEffect`-Knoten (Explosion, Brand, Bumerang, Sonnenfeuer, Splitterglut, Glutsamen) werden beim Laufstart als zusätzliche Verhalten am Feuerball-Projektil/-Treffer registriert, analog zu `GrantAbilityEffect`/`BehaviorEffect` im Upgrade-PRD.
- `UpgradeDef` bekommt ein neues, optionales Feld:

```gdscript
## Diese Karte erscheint im Level-up-Pool nur, wenn der Mastery-Knoten mit dieser ID gewählt ist.
## Leer = immer im Pool (unverändertes Verhalten für alle bestehenden Karten).
@export var required_mastery_node: StringName = &""
```

  `UpgradeRoller`/`RunUpgradeState` bekommen zu Laufbeginn die aktiv gewählten Mastery-Knoten übergeben und filtern Karten mit gesetztem `required_mastery_node` entsprechend – **keine zweite Ziehlogik**, nur ein zusätzliches Ziehbarkeits-Kriterium neben den bestehenden (`max_stacks`, `required_tags`, `min_player_level`, …).

### 4.5 `MasteryPoolConfig` (`res://data/talents/mastery_pool_config.tres`)

```gdscript
class_name MasteryPoolConfig
extends Resource
## Alle Mastery-Bäume im Spiel. MVP: nur ein Eintrag (Feuerball).
@export var trees: Array[AbilityMasteryTreeDef] = []
## Umskillen kostet nichts (0). Feld vorbereitet für eine spätere Kostenpflicht.
@export var respec_cost: int = 0
```

---

## 5. Feuerball-Baum v1 (Startwerte)

`res://data/talents/mastery/fireball_mastery.tres`:

| Rang | Kills benötigt | Option A | Option B | Option C |
|---|---|---|---|---|
| 1 | 200 | **Glutkraft:** `StatEffect damage ADD_PERCENT 0.10` (nur Feuerball) | **Windfeuer:** `StatEffect projectile_speed ADD_PERCENT 0.15` (nur Feuerball) | – |
| 2 | 1.000 | **Versengen:** getroffene Gegner nehmen 3 s lang 10 % mehr Schaden aus allen Quellen | **Weitschuss:** +10 % Schaden je 150 px Flugstrecke, höchstens +40 % | **Rückstoß:** Treffer stoßen Gegner 50 px zurück |
| 3 | 3.000 | **Brand:** Gegner brennen 3 s (15 % Schaden/s) | **Bumerang:** Feuerball fliegt nach max. Reichweite zum Spieler zurück, trifft erneut (Rückweg 60 % Schaden) | – |
| 4 ⭐ | 7.500 | **Sonnenfeuer:** ×2,5 Größe, durchdringt alle, −40 % Tempo, Cooldown ×1,5 | **Splitterglut:** zerfällt beim ersten Treffer in 5 Splitter (je 35 % Schaden) | **Glutsamen:** hinterlässt beim Treffer eine Feuerpfütze (2 s, Radius 50 px, 20 % Schaden/0,5 s) |
| 5 | 15.000 | **Meisterkarte:** schaltet, abhängig von Rang 4, eine neue **Selten**-Karte im Level-up-Pool frei | | |

Rang-5-Karten (`UpgradeDef`, Seltenheit **Selten**, max. 2 Stufen):

| Rang-4-Wahl | Karte | Effekt Stufe 1 / Stufe 2 |
|---|---|---|
| Sonnenfeuer | **Korona** | Flammenschweif, der 1 s brennt / Schweif 2 s, +25 % Schaden |
| Splitterglut | **Splitterregen** | Splitter zerfallen bei Treffer noch einmal in 2 / in 3 |
| Glutsamen | **Flächenbrand** | Pfützen +50 % Radius / Pfützen, die sich berühren, verschmelzen und halten 1 s länger |

- Alle Zahlen stehen in Params-Resources der jeweiligen Behaviors (`res://data/talents/mastery/params/…`), analog zu `FunkenseelenParams`/`PhoenixParams`/`FeuersturmParams` aus dem Upgrade-PRD.
- Lebensraub-Koeffizienten der neuen Schadensquellen (Explosion, Splitter, Brand, Pfütze, Korona-Schweif) je eigener Wert in der Params-Resource (Startwert 0,3, Splitter 0,5, Brand/Pfütze 0,1), analog Abschnitt 4.1 des Upgrade-PRD.
- Alle neuen Schadensquellen tragen `source_ability_id = &"fireball"` und zählen damit selbst wieder für die Feuerball-Mastery-Kills.

---

## 6. Umskillen

- Außerhalb von Dungeon/Bosskampf jederzeit **kostenlos** (`respec_cost = 0`) möglich. `total_kills` bleibt unverändert, nur `chosen_option_index` ändert sich.
- Während eines laufenden Dungeon-Laufs/Bosskampfs ist der Baum gesperrt (Anzeige ja, Ändern nein) – wie Charakter-Ausrüstung während eines Bosskampfs (`PRD_Charakter_Werte_Ausruestung.md`, 4.3).
- Ändert sich die Wahl auf Rang 4, ändert sich automatisch auch, welche Rang-5-Karte im Pool verfügbar ist (sofort, keine Bestätigung nötig, aber kurzer Hinweistext).

---

## 7. Speicherung & Migration

- Neuer Block in `AccountStats` (oder eigene Top-Level-Struktur `AbilityMasterySave`): `Dictionary[StringName, {total_kills: int, chosen_option_index: Array[int]}]`.
- Migration: alte Spielstände ohne diesen Block laden mit leerem Dictionary (jede Fähigkeit startet bei 0 Kills, kein gewählter Rang). Folgt demselben Muster wie A5 in `PRD_Statistik_Bestzeiten.md` (Schema-Version-Schritt, Leerwerte, idempotent).
- Reine Funktion `MasteryCalc.ranks_unlocked(progress, tree) -> int` und `MasteryCalc.active_effects(progress, tree) -> Array[UpgradeEffect]` für Tests und Fähigkeitswert-Berechnung.

---

## 8. UI

### 8.1 Fortschrittsanzeige am Lauf-/Kampfende
- Zeigt, wie viele Feuerball-Kills in diesem Lauf/Kampf dazugekommen sind und den neuen Gesamtstand.
- Wird währenddessen ein Rang erreicht: Hervorhebung „Neuer Rang verfügbar: Rang 3!“ mit Button „Zu den Talenten“.

### 8.2 Feuerball-Talente-Screen
- Neuer Tab im Charakter-/Profilbereich (Vorbild: bestehendes Charakterfenster mit Kunstwerk-Effekten aus `01_STAND_IMPLEMENTIERT.md`).
- Links (sobald mehrere Bäume existieren): Liste der Fähigkeiten mit eigenem Baum; MVP zeigt nur „Feuerball“, weitere Einträge ausgegraut „bald verfügbar“.
- Rechts: der Baum als **Glyphe** – Knotenpositionen aus `MasteryGlyphLayout` (Resource mit `Array[Vector2]` pro Rang/Option + Verbindungslinien + optionaler Hintergrundtextur, frei im Inspector verschiebbar). Für den Feuerball eine Flammenform.
- Knoten-Zustände: gesperrt (dunkel, Schloss, „ab 1.000 Kills“) · freigeschaltet, nicht gewählt (pulsiert leicht) · gewählt (leuchtet in Feuerfarbe) · nicht gewählte Alternative (gedämpft).
- Kopfzeile: aktuelle Feuerball-Kills, Fortschrittsbalken zum nächsten Rang, „noch 340 Kills bis Rang 3“.
- Hover auf Knoten: Name, Beschreibung, konkrete Werte.
- Fehlt eine Hintergrundtextur, werden Linien/Kreise gezeichnet (`draw_line`/`draw_circle`), damit es ohne Grafik testbar ist.

```gdscript
class_name MasteryGlyphLayout
extends Resource
## Position je Rang-Index und Options-Index, z. B. positions[2][1] = Rang 3, Option B
@export var positions: Array[Array] = []
@export var background_texture: Texture2D
```

---

## 9. Dev-Werkzeuge (nur `OS.is_debug_build()`)

- Mastery-Panel (eigene Taste oder Erweiterung des bestehenden F7-Dev-Panels aus dem Upgrade-PRD): Feuerball-Kills direkt setzen/addieren, alle Ränge sofort freischalten, Mastery zurücksetzen, einzelne Rang-5-Karte erzwingen (zum Testen aller drei Varianten).

---

## 10. Dateistruktur (Vorschlag – an Projektkonvention anpassen)

```
res://data/talents/
  mastery_pool_config.tres        ← alle Bäume, Umskill-Kosten (HIER einstellen)
  mastery/
    fireball_mastery.tres         ← Feuerball-Baum (5 Ränge)
    fireball_glyph_layout.tres    ← Knotenpositionen der Glyphe
    nodes/                        ← MasteryNodeDef-.tres je Option
    params/                       ← Params der neuen Behaviors (Explosion, Brand, Bumerang, Sonnenfeuer, Splitterglut, Glutsamen, Korona, Splitterregen, Flächenbrand)
res://data/dungeon/upgrades/
  korona.tres  splitterregen.tres  flaechenbrand.tres   ← Rang-5-Karten (UpgradeDef mit required_mastery_node)

res://features/talents/
  resources/   ability_mastery_tree_def.gd, mastery_rank_def.gd, mastery_node_def.gd,
               mastery_pool_config.gd, mastery_glyph_layout.gd, *_params.gd
  logic/       ability_mastery_progress.gd, mastery_calc.gd, mastery_state.gd (Account-weiter Zustand)
  behaviors/   fireball_impact_explosion, fireball_pierce, fireball_burn, fireball_boomerang,
               fireball_sunfire, fireball_shatter, fireball_ember_seed (.tscn/.gd)
  ui/          mastery_screen.tscn, mastery_glyph.tscn, mastery_result_row.tscn, dev_mastery_panel.tscn
res://tests/talents/
```

---

## 11. Tests (GUT bzw. vorhandenes Framework, headless)

- Kill-Zuordnung: Ein Kill durch ein Feuerball-Projektil trägt `source_ability_id = &"fireball"` und erhöht `AbilityMasteryProgress.total_kills` für `fireball` um 1; ein Kill durch eine andere Quelle (z. B. Funkenseelen) erhöht ihn **nicht**.
- `MasteryCalc.ranks_unlocked`: liefert korrekten Rang anhand `total_kills` vs. `required_kills`-Schwellen; Rang 0 unterhalb der ersten Schwelle.
- `MasteryCalc.active_effects`: liefert nur Effekte gewählter Optionen; ungewählte, aber freigeschaltete Ränge liefern keine Effekte.
- `UpgradeRoller`: Karte mit `required_mastery_node` nur im Pool, wenn der passende Knoten gewählt ist; nach Umskillen von Rang 4 wechselt die verfügbare Rang-5-Karte korrekt.
- Fähigkeitswert-Berechnung: Mastery-Effekte wirken additiv/multiplikativ wie Lauf-Upgrades (gleiche Rechenregeln `ADD_PERCENT`/`MULTIPLY`), Reihenfolge Basis → Mastery → Lauf-Upgrades ist deterministisch testbar.
- Migration: alter Spielstand ohne Mastery-Block lädt fehlerfrei mit `total_kills = 0` für alle Fähigkeiten.
- Umskillen: `chosen_option_index` ändert sich, `total_kills` bleibt unverändert; während eines laufenden Dungeon-Laufs/Bosskampfs schlägt der Versuch fehl bzw. ist in der UI gesperrt.
- Gleicher Seed → gleiches Ergebnis, wo Zufall beteiligt ist (z. B. Splitter-Streuwinkel, falls zufällig).

---

## 12. Akzeptanzkriterien

1. Feuerball-Kills werden account-weit kumulativ gezählt, auch über mehrere Läufe/Kämpfe und nach einem Neustart des Spiels hinweg.
2. Rang 1 schaltet bei 200, Rang 2 bei 1.000, Rang 3 bei 3.000, Rang 4 bei 7.500, Rang 5 bei 15.000 kumulativen Feuerball-Kills frei (alle Werte in `fireball_mastery.tres` änderbar).
3. Jeder freigeschaltete Rang zeigt seine Optionen im Talente-Screen; eine Wahl wirkt sofort im nächsten Lauf/Kampf (und im aktuellen, falls außerhalb eines laufenden Durchgangs geändert).
4. Alle sieben Optionen der Ränge 1–4 sind spielbar und wirken wie in Abschnitt 5 beschrieben, auch in Kombination mit den bestehenden Lauf-Upgrades (keine doppelte Anwendung, keine Kollision mit `max_stacks`-Logik der Lauf-Upgrades).
5. Mit Rang 5 erscheint im Level-up-Pool genau die zur Rang-4-Wahl passende Meisterkarte (Korona / Splitterregen / Flächenbrand), die anderen beiden nicht.
6. Umskillen ist außerhalb von Dungeon/Bosskampf jederzeit kostenlos möglich und ändert nur die gewählten Optionen, nicht den Kill-Fortschritt; während eines Laufs/Kampfs ist der Baum gesperrt.
7. Der Talente-Screen zeigt den Feuerball-Baum als Glyphe mit den vier Knotenzuständen (gesperrt/frei/gewählt/Alternative) und einem Fortschrittsbalken zum nächsten Rang.
8. Am Lauf-/Kampfende wird der Kill-Zuwachs angezeigt; ein währenddessen erreichter neuer Rang wird hervorgehoben.
9. Ein alter Spielstand ohne Mastery-Daten lädt fehlerfrei; alle Fähigkeiten starten bei 0 Kills, keine Ränge gewählt.
10. Jeder Zahlenwert aus diesem PRD ist in einer `.tres` im Inspector änderbar und wirkt ohne Codeänderung.
11. Ein zweiter Mastery-Baum für eine andere Fähigkeit lässt sich durch eine neue `AbilityMasteryTreeDef`-`.tres` plus Eintrag in `mastery_pool_config.tres` hinzufügen, ohne `AbilityMasteryProgress`, `MasteryCalc` oder die UI-Logik zu ändern.
12. Dev-Panel funktioniert nur im Debug-Build.
13. Projekt startet ohne Fehler/neue Warnungen, alle Tests laufen headless grün.

---

## 13. Umsetzungsreihenfolge

1. Code lesen (Abschnitt „Vor dem Start“), insbesondere wie Kills heute gezählt werden und ob/wie sich `source_ability_id` dort anhängen lässt
2. `source_ability_id` an Kill-Ereignissen ergänzen (falls nötig), Account-weiter `kills_per_ability`-Zähler + Gutschrift am Lauf-/Kampfende
3. Resources: `AbilityMasteryTreeDef`, `MasteryRankDef`, `MasteryNodeDef`, `MasteryPoolConfig`, `MasteryGlyphLayout`
4. `AbilityMasteryProgress`, `MasteryCalc` + Tests
5. Spielstand-Erweiterung + Migration + Tests
6. Fireball-Baum `.tres` mit Rang 1–4 (reine `StatEffect`-Optionen zuerst: Glutkraft/Windfeuer), Anbindung an `AbilityStatCalc.compute`
7. Behaviors Rang 2–4 (Explosion, Durchschlag, Brand, Bumerang, Sonnenfeuer, Splitterglut, Glutsamen) nach dem Muster bestehender `BehaviorEffect`-Szenen
8. `required_mastery_node` an `UpgradeDef`, Anbindung im `UpgradeRoller`; Rang-5-Karten (Korona, Splitterregen, Flächenbrand)
9. Talente-Screen mit Glyphe, Lauf-/Kampfende-Anzeige
10. Dev-Panel, Performance-Pass, Akzeptanzkriterien durchgehen

---

## 14. Offene Punkte / später

- Weitere Mastery-Bäume (Feuermantel, Feuerwelle, Funkenseelen, Feuersturm) nach demselben Muster.
- Ob und wie der Kill-Fortschritt von „Fortschritt zurücksetzen“ im Profil betroffen sein soll, ist noch nicht entschieden (die Buttons sind laut Daniel aktuell nur Test-Werkzeuge). Bis dahin: Mastery-Fortschritt bleibt bei beiden Reset-Arten erhalten, analog zum Vorschlag in `PRD_Account_Meilensteine.md`, Abschnitt zum Reset-Verhalten.
- Grimoire/geheime Zusatzknoten, Runen-System (alte Konzept-Ideen) – nicht Teil dieses PRD.
- Startwerte aller Kill-Schwellen und Effektzahlen nach ersten Testläufen nachbalancieren.
