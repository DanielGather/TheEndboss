# PRD – Verbrauchsgüter & Verbannen (Würfelmarke, Bannsiegel, Startfunke)

**Projekt:** TheEndboss – Godot 4.7.2 (GDScript)
**Bereich:** Dungeon – Level-up (neue Mechanik „Verbannen“), Laufvorbereitung, Lauf-Boni
**Stand:** 19.11.2026 · Version 1.0
**Gilt zusammen mit:** `00_PROJEKT_KONTEXT_TECHNIK.md`, `01_STAND_IMPLEMENTIERT.md`, `CLAUDE.md` im Spielordner (Coding Rules 1–12). Bei Abweichungen gilt der Code.
**Reihe:** Teil 2 von 4 – `PRD_Beute_Fortschrittskette.md` → **dieses PRD** → `PRD_Sockel_Praegen.md` → `PRD_Relikte_Katalog.md`
**Voraussetzung:** `PRD_Beute_Fortschrittskette.md` Etappen 1 und 5 sind umgesetzt (Beute-Tabellen, Truhen).

> **Pfade:** Code liegt unter `res://src/...` (`domain`, `config`, `features`, `ui`). Namen und Pfade hier sind Vorschläge – bestehende Strukturen erweitern, Abweichungen in der Zusammenfassung nennen.

---

## 0. Entscheidungen (Daniel, 19.11.2026)

| Thema | Entscheidung |
|---|---|
| Verbrauchsgüter | Drei Stück: **Würfelmarke** (+1 Reroll), **Bannsiegel** (+1 Verbannung), **Startfunke** (Start mit einem Level-up) |
| Quelle | Aus **allen** Truhen (Bronze, Silber, Gold). Später auch aus anderen Quellen möglich, nur Tabellen-Einträge |
| Verbannen | Neue Mechanik im Level-up: Eine Karte wird für den Rest des Laufs aus dem Pool entfernt und durch eine neue ersetzt |
| Lagerung | Wie Materialien als Zähler im Spielstand, **nicht** im Formen-Inventar |

---

## 1. Ziel

1. Truhen geben etwas, das man **sofort im nächsten Lauf einsetzen will** – ein direkter „Noch ein Lauf“-Auslöser.
2. Spieler bekommen mehr Kontrolle über ihren Build: **Verbannen** entfernt ungeliebte Karten dauerhaft aus dem Lauf.
3. Es entsteht ein zentraler Datenbaustein **`RunModifiers`**, über den Verbrauchsgüter – und später Relikte (`PRD_Sockel_Praegen.md`) – einen Lauf verändern, ohne dass jedes System einzeln angefasst wird.

**Grundprinzip:** Keine Magic Numbers im Code, alle Werte in `.tres` mit deutschem `##`-Kommentar. Zufall nur über das Lauf-RNG (Regel 5).

---

## 2. Vor dem Start – bestehenden Code lesen

- Level-up-Overlay (aktuell **4 Karten**, Seltenheiten, Pity), `UpgradeRoller`, `RunUpgradeState`, `UpgradePoolConfig`.
- **Rerolls:** Wie sind die 5 Rerolls pro Lauf umgesetzt (Config-Wert, Anzeige, Taste/Knopf)?
- Dungeon-Startbildschirm (Stufenwahl, Modifikatoren, Info-Box).
- Wie startet ein Lauf (wo werden Endwerte, `ArtworkEffectSet` übergeben)? Dort wird `RunModifiers` mit übergeben.
- Spieler-Level und EXP-Kurve im Lauf.
- Beute-Tabellen und Gutschrift aus `PRD_Beute_Fortschrittskette.md` (`LootResult`).

---

## 3. Scope

**In Scope:** `ConsumableDef` + drei Verbrauchsgüter, Lagerung im Spielstand, Einsetzen auf dem Startbildschirm, `RunModifiers`, Verbannen-Mechanik (Logik, Overlay, HUD), Startfunke, Truhen-Einträge, Anzeige am Lauf-Ende, Dev-Werkzeuge, Tests.

**Out of Scope:** Relikte (eigene PRDs), Kauf von Verbrauchsgütern (kein Shop), weitere Verbrauchsgüter (System nimmt sie ohne Umbau auf, solange sie nur `RunModifiers`-Felder ändern).

---

## 4. Datenmodell

### 4.1 `RunModifiers` (Domain, reine Daten)

Wird **vor** Laufbeginn aus allen Quellen zusammengebaut und dem Dungeon übergeben (wie die Endwerte und das `ArtworkEffectSet`). Systeme lesen nur diese eine Struktur.

```gdscript
class_name RunModifiers
extends RefCounted

## Zusätzliche Rerolls zu den Rerolls aus UpgradePoolConfig
var extra_rerolls: int = 0
## Verbannungen in diesem Lauf (Basis aus Config + Quellen)
var extra_banishes: int = 0
## Level-ups, die direkt zu Laufbeginn ausgelöst werden
var start_level_ups: int = 0
```

- `RunModifiersBuilder.build(consumables_used, …) -> RunModifiers` – reine Funktion, unit-getestet. Spätere Quellen (Relikte) hängen sich hier an, **ohne** dass Level-up oder Dungeon neu angefasst werden.
- Das Relikte-PRD erweitert `RunModifiers` um weitere Felder. Neue Felder haben immer einen neutralen Standardwert (0, 1.0, `false`).

### 4.2 `ConsumableDef`

```gdscript
class_name ConsumableDef
extends Resource
@export var id: StringName                     ## z. B. &"wuerfelmarke"
@export var display_name: String               ## "Würfelmarke"
@export_multiline var description: String      ## Platzhalter {wert}
@export var icon: Texture2D                    ## null = gezeichneter Platzhalter
## Wie viele davon höchstens in EINEM Lauf eingesetzt werden dürfen
@export var max_per_run: int = 3
## Was ein Stück bewirkt (genau ein Feld > 0)
@export var extra_rerolls: int = 0
@export var extra_banishes: int = 0
@export var start_level_ups: int = 0
```

`res://src/config/consumables/` mit `consumable_catalog.tres` (Liste aller `ConsumableDef`) und je einer `.tres` pro Verbrauchsgut.

| ID | Anzeige | Wirkung je Stück | `max_per_run` | Kartentext |
|---|---|---|---|---|
| `wuerfelmarke` | Würfelmarke | `extra_rerolls = 1` | 3 | „+{wert} Reroll in diesem Lauf.“ |
| `bannsiegel` | Bannsiegel | `extra_banishes = 1` | 3 | „+{wert} Verbannung in diesem Lauf. Verbannte Karten tauchen nicht mehr auf.“ |
| `startfunke` | Startfunke | `start_level_ups = 1` | 1 | „Du startest den Lauf mit einem Level-up.“ |

### 4.3 Lagerung

- Spielstand: `consumables: Dictionary[StringName, int]` (ID → Anzahl). Schema-Version +1, Migration: leer.
- Ladeprüfung: unbekannte ID oder negative Anzahl → eigener Fehlercode in `error_codes.gd`.
- Kein Platz im Formen-Inventar und in keiner Tasche (bewusst anders als Material-Stapel: Verbrauchsgüter sollen nie wegen vollem Lager verloren gehen). Obergrenze je Verbrauchsgut `max_stack` (Config, Start 99); darüber hinaus wird nicht mehr gutgeschrieben (Hinweis am Lauf-Ende „Lager voll: Würfelmarke“).

### 4.4 Beute-Anbindung

- `LootGrant.grant(results)` aus dem Beute-PRD bekommt die Kategorie **Verbrauchsgut**: Material → wie bisher, Verbrauchsgut → `consumables`. Die Kategorie ergibt sich daraus, in welchem Katalog die `item_id` steht (`MaterialCatalog`, `ConsumableCatalog`). Eine ID darf nur in einem Katalog stehen (`validate()`).
- Truhen-Einträge siehe Abschnitt 8.

---

## 5. Verbannen

### 5.1 Regeln

```gdscript
## in UpgradePoolConfig (Gruppe "Verbannen")
## Verbannungen pro Lauf ohne Verbrauchsgüter/Relikte (0 = nur über Quellen)
@export var base_banishes_per_run: int = 0
## Verschmelzungskarten können nicht verbannt werden
@export var fusion_banishable: bool = false
## Ersatzkarten (Heilung/EXP) können nicht verbannt werden
@export var filler_banishable: bool = false
```

- Im Level-up-Overlay hat jede verbannbare Karte ein kleines **Verbannen-Symbol** (durchgestrichenes Auge o. ä.) oben rechts. Zusätzlich Tasten **Umschalt + 1–4**.
- Verbannen:
  1. Das Upgrade landet in `RunUpgradeState.banished` (Set von IDs).
  2. Nur **diese** Karte wird durch eine neu gezogene ersetzt (gleiche Ziehlogik, ohne Duplikate zu den übrigen Karten). Die anderen Karten bleiben.
  3. Verbannungs-Zähler −1.
- `UpgradeRoller` behandelt verbannte Upgrades als **nicht ziehbar** – auch für spätere Stufen eines schon gewählten Upgrades.
- Pity: Eine verbannte legendäre Karte zählt als „angeboten“ (Pity wird nicht erneut ausgelöst).
- Wird ein Bestandteil einer Verschmelzung verbannt, ist die Verschmelzung in diesem Lauf nicht mehr erreichbar. Das ist gewollt (Entscheidung des Spielers). Die Verbannen-Bestätigung zeigt dann den Hinweis „Feuersturm ist danach nicht mehr möglich“.
- Ist nach dem Verbannen nichts mehr ziehbar, erscheint eine Ersatzkarte.
- Reine Funktion `UpgradeRoller.replace_card(cards, index, state, config, rng) -> Array[UpgradeDef]` + Tests.

### 5.2 Anzeige

- Overlay: Zähler „Verbannen: 2“ neben dem Reroll-Zähler. Bei 0 sind die Symbole ausgeblendet.
- Verbannte Karte: kurze Animation (Karte zerfällt/graut aus, 0,25 s), dann fährt die neue ein.
- Pause-Menü bzw. Dungeon-Tab-Fenster: Liste „Verbannt in diesem Lauf“ mit Icons.

---

## 6. Startfunke

- Bei `start_level_ups > 0` öffnet sich direkt nach dem Laufstart (vor dem ersten Spawn, Spiel pausiert) das normale Level-up-Overlay, so oft wie `start_level_ups`.
- Jedes Start-Level-up **erhöht das Spieler-Level** um 1 (die EXP-Kurve läuft ab dem neuen Level weiter). `legendary_min_player_level` und `min_player_level` der Upgrades gelten wie sonst.
- Rerolls und Verbannen funktionieren auch hier.

---

## 7. Einsetzen auf dem Startbildschirm

- Neuer Bereich **„Vorbereitung“** auf dem Dungeon-Startbildschirm, unter Stufen- und Modifikatorwahl.
- Je Verbrauchsgut: Icon, Name, Bestand, Zähler mit „−/+“ (0 bis `min(Bestand, max_per_run)`), Tooltip mit Beschreibung.
- Die Auswahl merkt sich das Spiel **pro Gerät** als Vorschlag für den nächsten Start (`SettingsRepository`), begrenzt auf den aktuellen Bestand.
- **Verbraucht wird beim Klick auf „Start“** – auch wenn der Lauf danach verloren oder abgebrochen wird.
- Bestand 0 bei allen drei → der Bereich zeigt „Verbrauchsgüter findest du in Truhen.“
- Die Info-Box des Dungeons zeigt die gewählten Boni in „Deine Werte im Dungeon“ (z. B. „Rerolls 5 + 2“).

---

## 8. Truhen-Inhalte (Erweiterung `PRD_Beute_Fortschrittskette.md`, Abschnitt 8.2)

Jede Truhe bekommt zusätzlich zum Material einen **Highlight-Platz** mit Verbrauchsgütern (Relikte folgen in `PRD_Sockel_Praegen.md`).

| Truhe | Verbrauchsgüter (weighted, `pick_count`) | Gewichte |
|---|---|---|
| Bronze | 1 | Würfelmarke 45 · Bannsiegel 35 · Startfunke 20 |
| Silber | 1 | Würfelmarke 40 · Bannsiegel 35 · Startfunke 25 |
| Gold | 2 (ohne Zurücklegen) | Würfelmarke 35 · Bannsiegel 35 · Startfunke 30 |

Umsetzung: je Truhe eine zweite `LootTableDef` (`chest_bronze_consumables.tres` …), die beim Öffnen zusätzlich gewürfelt wird – oder als `weighted`-Gruppe in der bestehenden Truhen-Tabelle, falls das Beute-PRD mehrere Gruppen pro Tabelle unterstützt. Ergebnis erscheint im Öffnungs-Moment wie Material.

---

## 9. Lauf-Ende

- Beuteliste zeigt Verbrauchsgüter mit Icon und Menge.
- Kurzer Hinweis beim ersten gefundenen Verbrauchsgut überhaupt: „Setze es vor dem nächsten Lauf auf dem Startbildschirm ein.“ (einmalig, Flag im Spielstand).

---

## 10. Grafik

Noch keine Icons vorhanden: **gezeichnete Platzhalter** (Würfel, Siegel, Funke) als kleine `Control`-Zeichnung oder einfache `Texture2D`, austauschbar über `ConsumableDef.icon`.

---

## 11. Dev-Werkzeuge (nur Debug-Build)

- Verbrauchsgüter geben (je +10), Bestand zurücksetzen.
- Im Lauf: Verbannung +1, Liste der verbannten Upgrades.

---

## 12. Tests (GUT, headless)

- `RunModifiersBuilder`: Summen aus eingesetzten Verbrauchsgütern; `max_per_run` wird eingehalten; neutrale Werte ohne Quellen.
- Verbannen: verbannte IDs nie wieder gezogen (auch keine weiteren Stufen); nur die verbannte Karte wird ersetzt, keine Duplikate; Zähler sinkt; bei 0 nicht möglich; Verschmelzung/Ersatzkarte laut Config nicht verbannbar; Pity zählt verbannte Legendäre als angeboten; Ersatzkarte, wenn nichts mehr ziehbar; fester Seed = gleiches Ergebnis.
- Startfunke: Spieler-Level steigt, Overlay erscheint `start_level_ups`-mal vor dem ersten Spawn.
- Einsetzen: Bestand sinkt beim Start, nicht beim Auswählen; nie unter 0; Vorschlag wird auf Bestand begrenzt.
- Beute: Verbrauchsgut-IDs werden ins richtige Lager gebucht; ID in zwei Katalogen → `validate()`-Fehler.
- Spielstand: Migration, Ladeprüfung.

---

## 13. Abnahmekriterien

1. Truhen enthalten Verbrauchsgüter laut Tabelle, sichtbar im Öffnungs-Moment und in der Beuteliste.
2. Auf dem Startbildschirm lassen sich Würfelmarken, Bannsiegel und Startfunke einsetzen, begrenzt durch Bestand und `max_per_run`. Verbraucht wird beim Start.
3. Würfelmarken erhöhen die Rerolls im Lauf sichtbar.
4. Bannsiegel ermöglichen Verbannen: Die Karte verschwindet, nur sie wird ersetzt, das Upgrade taucht im Lauf nie wieder auf. Verschmelzung und Ersatzkarten sind nicht verbannbar.
5. Startfunke öffnet vor dem ersten Gegner ein Level-up und erhöht das Spieler-Level.
6. `RunModifiers` ist die einzige Stelle, über die Verbrauchsgüter den Lauf verändern.
7. Alle Werte in `.tres`, alte Spielstände laden fehlerfrei, `tools/check.ps1` grün.

---

## 14. Etappen für Claude Code

Nach jeder Etappe `tools/check.ps1` grün, Commit, kurzer Bericht, **Stopp**.

1. **Daten:** `ConsumableDef`, Katalog, `RunModifiers` + Builder, Spielstand + Migration, Kategorie-Gutschrift im Beute-System. *Kein sichtbarer Unterschied.*
2. **Verbannen:** Config-Felder, `banished` im Lauf-Zustand, `replace_card`, Overlay-Symbol, Tasten, Zähler, Liste im Tab-Fenster.
3. **Startbildschirm & Startfunke:** Bereich „Vorbereitung“, Verbrauch beim Start, Übergabe `RunModifiers`, Start-Level-ups.
4. **Truhen & Lauf-Ende:** Truhen-Tabellen, Beuteliste, Einmal-Hinweis, Platzhalter-Icons, Dev-Werkzeuge, Patchnotes.

---

## 15. Offen / später

- Icons für die drei Verbrauchsgüter.
- Weitere Verbrauchsgüter (z. B. „Goldener Köder“: garantierter Schatz-Goblin) – nur neue `ConsumableDef` + `RunModifiers`-Feld.
- Basis-Verbannungen > 0 als Belohnung (z. B. Meilenstein) – nur Config.
