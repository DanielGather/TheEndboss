# PRD – Damage-Meter und Schadensauswertung

**Projekt:** TheEndboss (Godot 4.7, `neues-spiel/`)
**Art:** Neues Feature: Kampf-Statistik im Dungeon und im Boss-Kampf. Ändert den Spielstand nicht.
**Stand:** 06.12.2026 · Version 1.0 (alle Fragen entschieden)

---

## 1. Ziel

Der Spieler soll sehen, **welche Zauber und Karten wie viel Schaden machen**, damit er seinen Build gezielt verbessern kann.

1. **Live-Meter** während des Kampfes: kleines Fenster, frei verschiebbar, ein- und ausblendbar. Je Zauber eine Zeile, sortiert nach DPS, mit DPS und Gesamtschaden.
2. **Ausführliche Auswertung** am Ende des Laufs (Button im Ergebnisbildschirm) und während des Laufs (Pausenmenü): je Zauber und Karte Schaden, DPS, Anteil, Treffer, Krit-Quote, höchster Treffer und Krit, Durchschnitt, Kills, Overkill, aufklappbare Unterquellen, gewählte Karten, Heilung und Absorb, DPS-Verlauf als Diagramm.

## 2. Entscheidungen (Daniel, 06.12.2026)

| # | Frage | Entscheidung |
|---|-------|--------------|
| E1 | Wo? | **Dungeon und Boss-Kampf**, gleiches Meter, gleiche Auswertung. |
| E2 | DPS | **Seit Erhalt**: Schaden ÷ aktive Zeit des Zaubers bzw. der Karte. In der Auswertung zusätzlich DPS über den ganzen Lauf. |
| E3 | Aufteilung | **Zauber + Unterzeilen**: im Meter eine Zeile je Zauber/Karte (mit Brand, Splittern usw.), in der Auswertung aufklappbar. |
| E4 | Welcher Schaden zählt | **Effektiv**: nur Schaden, der wirklich Leben abzieht (plus Gegner-Schilde, E12). Overkill steht getrennt in der Auswertung. |
| E5 | Extras der Auswertung | **DPS-Verlauf (Diagramm)** und **Heilung / Absorb** (gelesen als: Heilung je Quelle und was die eigene Barriere geschluckt hat). *Nicht*: Schaden nach Gegnerart, nach Element, erlittener Schaden. |
| E6 | Karten ohne eigenen Schaden | **Liste ohne Schaden**: Abschnitt „Gewählte Karten“ mit Stufe, Seltenheit, Zeitpunkt. Kein geschätzter Anteil. |
| E7 | Wann öffnen? | **Am Laufende und im Pausenmenü**. |
| E8 | Speichern | **Nein**, nur der aktuelle Lauf. Kein neues Feld im Spielstand, keine Migration. |
| E9 | Button-Text | **Deutsch:** „Schaden anzeigen“ (statt „Show Damage“). |
| E10 | Taste | **T** (Action `toggle_damage_meter`). |
| E11 | Erster Start | Meter **sichtbar**, oben rechts. |
| E12 | Gegner-Schilde | Von Elite-Affix- und Boss-Schilden geschluckter Schaden **zählt als effektiv**. |
| E13 | Übungsziel | Das Meter **zählt auch am Übungsziel** (Debug im Boss-Kampf ohne Boss). |

## 3. Begriffe

- **Quelle (Zeile):** Was im Meter eine Zeile bekommt: ein Start-Zauber (Feuerball, Kettenblitz, Pulsschlag, Frostlanze, Glutstrahl, Glutgeister, Runenmine), eine Karten-Fähigkeit (Feuerwelle, Flammenmantel, Meteorschauer, Feuersturm, Glutbeben, Weltenbrand) oder eine **eigenständige** Quelle (Relikt, Kunstwerk, Rune, Runenwort, Zustand ohne Zauber).
- **Teil (Unterzeile):** Wie der Schaden einer Quelle entstand: Direkttreffer, Fläche/Splash, Brand-Takte, Zersplittern, Widerhall, Funkenkette, Nachzucken, …
- **Effektiver Schaden:** Was beim Ziel ankommt, höchstens bis zu dessen Restleben, plus was ein Gegner-Schild schluckt (Elite-Affix, Boss-Schild; E12).
- **Overkill:** Schaden über das Restleben hinaus.
- **Aktive Zeit:** Laufzeit (gedeckelte Deltas, ohne Pause), in der die Quelle verfügbar war, von Erhalt bis Lauf-Ende oder bis zur Verschmelzung.

**Wichtig:** Die Summe im Meter ist **kleiner** als die Summe der Schadenszahlen, als `account_stats.total_damage_dealt` und als die Grundlage des Lebensraubs, denn die zählen den Overkill mit. Das ist gewollt (E4) und steht im Regeln-Fenster (A9).

## 4. Anforderungen

### A1 – Quellen-Zuordnung (Meter-Quelle)

**Befund:** `AbilityHit.source_ability_id` gibt es, aber nur die Start-Zauber setzen ihn. Feuerwelle, Flammenmantel, Meteorschauer, Feuersturm, Glutbeben und Weltenbrand (`UnlockedAbilities.advance`) liefern Treffer **ohne** Quelle. Etwa 20 weitere Stellen (`AbilityHit.create` in Relikten, Kunstwerken, Runenwörtern, Leichenexplosion, Phönix, Dornen, Zersplittern …) setzen keine oder eine eigene Quelle.

**Regel:** `source_ability_id` wird **nicht** umgebaut. Er steuert Spielmechanik: Kills je Talentbaum (`DungeonRun._kills_by_ability`, `CombatRunTotals`), Kunstwerk-Sprung (`artwork_actives.gd`), Auslöser (`dungeon_triggers.gd`), Glutgeister-Regeln, Vulkanherz. Widerhall und Todesfunke gehören dort absichtlich keinem Zauber.

Stattdessen bekommt jeder Treffer ein **eigenes, nur für die Statistik bestimmtes Feld**:

- Neue Domain-Klasse `DamageMeterSource` (`src/domain/combat/`), unveränderlich, `static func create(owner_id: StringName, part_id: StringName)`. `owner_id` = Zeile, `part_id` = Unterzeile. Beide nie leer; ohne Zuordnung: `owner_id = &"other"`.
- `AbilityHit.meter_source`, `DamageRoll.meter_source` (in `with_damage` und `as_minor_tick` mitkopieren) und `EnemyBurn.meter_source` (Brand-Takte erben die Quelle des Treffers, der den Brand gelegt hat, Teil `burn`).
- **Zuordnungsregel:**
  0. **Vorrang:** Ein Effekt, der zu einem Zauber oder einer Karte gehört (Wandlungen wie Leichenzünder und Glutpanzer, Feuerpfützen, Glutkrater, Talent-Effekte), bleibt als Teil unter diesem Zauber bzw. dieser Karte.
  1. Ein Treffer, den **ein anderer Treffer auslöst** (Splash, Brand, Zersplittern, Widerhall, Funkenkette, Nachzucken, Aufprall, Abdruck verderbter Runen), gehört der Quelle des auslösenden Treffers, als eigener Teil.
  2. Ein Treffer, den **Zeit, ein Kill oder ein Ereignis der Figur** auslöst und zu keinem Zauber gehört (Vulkanherz, Aschefelder, Feuer-Nova des Kunstwerks, Todesfunke, Phönixfeder, Gewitterzelle), bekommt eine **eigene Zeile**.
  3. Was keiner Regel entspricht, landet in **„Sonstiges“** (`other`). Ziel: „Sonstiges“ ist im normalen Spiel 0. Ein Debug-Hinweis (`push_warning` nur in `OS.is_debug_build()`) nennt den Ort ohne Quelle.
- **Ergebnis der ersten Etappe** ist eine Tabelle im Anhang dieses PRD: jede Stelle, die `AbilityHit.create` oder einen Treffer im Boss-Kampf erzeugt → Zeile + Teil. Die Tabelle wird in Etappe 1 aus dem Code erstellt und Daniel vorgelegt, bevor weitergebaut wird.

### A2 – Effektiver Schaden und Overkill messen

- **Dungeon:** `DungeonEnemy.take_damage` (auch `TreasureGoblinDungeonEnemy`) ruft nur `EnemyHorde.apply_damage` auf, und das nur `DungeonHitApplier.apply` (geprüft 06.12.). `take_damage` gibt heute nur `bool` zurück; es bekommt eine Rückgabe `DamageTaken` (Treffer angekommen?, vom Affix-Schild geschluckt, Leben abgezogen, Overkill, tödlich?). **Ausnahme:** Der Gnadenstoß (`DungeonHitApplier._execute`, verderbte Runen) setzt `enemy.hp = 0` direkt, an Schilden vorbei. Er wird eigens gezählt: als Teil „Gnadenstoß“ der Quelle des Treffers, Schaden = genommenes Restleben.
- **Boss-Kampf:** Zentrale Stelle ist `BossArena._deal_damage` (Treffer und Zustands-Takte laufen dort durch, geprüft 06.12.). **Ausnahme:** `deathknight_boss.gd:169` zerstört die schwächste Kette direkt (`take_damage_on(…, INF)`), an `_deal_damage` vorbei; in Etappe 1 klären, ob das Spielerschaden ist und wie er zählt. Gemessen wird am getroffenen Ziel (Boss, Schildträger, Käfig, Kette, Übungsziel – E13): Leben + Schild vorher und nachher. Abgewehrte Treffer („Immun“) zählen nicht.
- Effektiv = Leben abgezogen + Schild geschluckt (E12). Overkill = Rest. Ein Kill zählt für die Quelle des tödlichen Treffers (`DamageMeterSource`, nicht `killed_by_ability_id`).
- Treffer mit `amount = 0` (Zug, Kälte ohne Schaden, Lockrune) zählen weder als Treffer noch als Schaden.

### A3 – Zählwerk `DamageMeterTally` (Domain)

Reine Domain-Klasse (Regel 5), ohne Node und `Time`. Bekommt die Laufzeit als Parameter.

- `record_hit(source: DamageMeterSource, effective: float, overkill: float, is_crit: bool, is_tick: bool, was_kill: bool, run_ms: float)`.
- `activate(owner_id, run_ms)` / `deactivate(owner_id, run_ms)`: aktive Zeit je Zeile. Start-Zauber ab 0, Karten-Fähigkeiten ab Wahl der Karte, verschmolzene Fähigkeiten (Feuerwelle + Flammenmantel → Feuersturm) enden mit der Verschmelzung; ihre bis dahin gemachten Werte bleiben stehen.
- `record_heal(source_id: StringName, amount: float)` mit den `PlayerVitals.SOURCE_*`-Quellen (Lebensraub, Regeneration, Upgrade, Belohnung, Blutquelle, Verderben-Belohnung …), nur tatsächlich geheilter Betrag.
- `record_absorb(source_id, amount)`: was die eigene Barriere geschluckt hat (`PlayerVitals._absorb`), getrennt nach Barriere und Überfluss-Barriere, falls unterscheidbar.
- `record_card_pick(option: AbilityUpgradeOption, rarity, level, run_ms)` (aus `RunLeveling.choose_upgrade`) und Verschmelzungen (`RunTransformations.record_choice`).
- **Anlaufzeit:** Solange eine Zeile kürzer als `dps_min_active_ms` (Config, Vorschlag 10 s) aktiv ist, rechnet ihre DPS mit dieser Mindestzeit. Sonst springt eine eben gewählte Karte nach einem Treffer an die Spitze.
- Je Zeile und je Teil: Gesamt, Treffer, Takte, Krits, höchster Treffer, höchster Krit, Kills, Overkill.
- **DPS-Verlauf:** Schaden je Zeile in Zeitfenstern von `timeline_bucket_ms` (Config). Ein Lauf ohne Ende (endloser Dungeon) darf nicht unbegrenzt wachsen: Ab `timeline_max_buckets` werden je zwei Fenster zusammengelegt.
- Abfragen: `get_rows() -> Array[DamageMeterRow]` (sortiert nach DPS seit Erhalt, absteigend), `get_parts(owner_id)`, `get_timeline()`, `get_heals()`, `get_absorbs()`, `get_card_picks()`, `get_total_effective()`.
- Kein `Dictionary` nach außen (Regel 4): typisierte Zeilen-Klassen.

### A4 – Einbau in die Läufe (ohne die vollen Dateien aufzublähen)

`dungeon_world.gd` (956/1000 Zeilen) und `boss_arena.gd` (959/1000) sind fast voll. Deshalb:

- Das Zählwerk füttert im Dungeon der `DungeonHitApplier` (Domain) direkt; `dungeon_world.gd` bekommt höchstens das Anlegen und Weiterreichen (Ziel: ≤ 5 Zeilen).
- Im Boss-Kampf übernimmt ein neuer Helfer `BossDamageRecorder` (`src/features/boss_arena/`) das Messen vor/nach dem Treffer; `boss_arena.gd` ruft ihn in `_deal_damage` auf (Ziel: ≤ 5 Zeilen).
- Das Zählwerk gehört dem Lauf (`DungeonRun` bzw. `BossEncounter`), damit Ergebnisbildschirm und Pausenmenü es ohne Umweg bekommen.

### A5 – Live-Meter (Overlay)

- Eigene Szene `src/features/damage_meter/damage_meter_panel.tscn`, im Dungeon und im Boss-Kampf auf einer CanvasLayer. Jedes Kind setzt `texture_filter` selbst (bestehender Test zu CanvasLayern).
- **Inhalt:** Kopfzeile mit Titel und Gesamt-DPS; darunter je Zeile: Name, waagrechter Balken (Länge = Anteil am höchsten DPS), DPS, Gesamtschaden, Anteil in %. Sortiert nach DPS absteigend. Höchstens `max_rows` Zeilen (Config), der Rest zusammengefasst als „+ N weitere“.
- **Farben:** Der Balken nutzt die Akzentfarbe der Quelle: die vorhandene `accent_color` ihrer eigenen Config, wo es eine gibt; sonst die Farbe aus der Meter-Config (A8, Regel 14). Der Name steht immer als Text daneben; Farbe ist nie die einzige Unterscheidung.
- **Aktualisierung:** alle `refresh_interval_ms` (Config, Vorschlag 500 ms), nicht jeden Frame. Zeilen springen nicht bei jeder Aktualisierung: Die Sortierung ändert sich erst, wenn eine Zeile die andere um `reorder_hysteresis_percent` überholt.
- **Verschieben:** Ziehen an der Kopfzeile (Muster: `inventory_window.gd`, Kopfzeile mit `gui_input`). Das Fenster bleibt immer ganz im Bild (beim Ziehen und bei Änderung von Fenster- oder UI-Größe).
- **Alternative ohne Ziehen:** Button „Position zurücksetzen“ in den Einstellungen (Abschnitt Darstellung) und im Kontextmenü des Meters (Rechtsklick auf die Kopfzeile).
- **Ein-/Ausblenden:** neue InputMap-Action `toggle_damage_meter` mit Taste **T** (E10) und ein kleiner Schließen-Knopf in der Kopfzeile. Die Taste steht in der Enzyklopädie unter „Erste Schritte“.
- **Merken:** Sichtbarkeit und Position (relativ zur Bildschirmgröße, 0–1) gehören zu den Einstellungen (`UiSettings` / `LocalSettingsRepository`), **nicht** in den Spielstand. Fehlen die Felder in einer alten Einstellungsdatei, gelten die Standardwerte aus der Config (vor dem Bau prüfen, ob `UiSettings.from_dict` unbekannte oder fehlende Felder verträgt).
- Mausklicks auf das Meter dürfen nicht als Zielen/Feuern im Kampf durchgehen (`mouse_filter` und Test).
- Die Barrierefreiheits-Einstellung „Animationen reduzieren“ schaltet weiche Balken-Übergänge ab.

### A6 – Ausführliche Auswertung (Fenster)

Eigene Szene `damage_report_window.tscn` (gleiche Fensteroptik wie die bestehenden Fenster, Theme `src/ui/theme.tres`, nur Container).

**Kopf:** Gesamtschaden, Gesamt-DPS, Laufzeit, Kills, Overkill gesamt.

**Tabelle der Quellen** (je Zeile, sortierbar per Klick auf die Spaltenköpfe, Standard: DPS):
- Name (mit Akzentfarbe als Marker), Schaden, Anteil %, DPS seit Erhalt, DPS über den Lauf, aktive Zeit, Treffer, Krit-Quote, höchster Treffer, höchster Krit, Durchschnitt je Treffer, Kills, Overkill.
- Aufklappbar: Unterzeilen je Teil mit denselben Spalten (Direkttreffer, Brand, Splitter, Widerhall …).
- Karten-Fähigkeiten zeigen zusätzlich ihre erreichte Stufe und ihre Wandlung.

**DPS-Verlauf:** Liniendiagramm, x = Laufzeit, y = Schaden je Sekunde. Höchstens `chart_max_lines` Linien (Vorschlag 5: die stärksten), weitere per Klick in der Tabelle zuschaltbar. Linien unterscheiden sich durch Farbe **und** Strichart, Namen stehen direkt am Linienende. Kartenwahlen erscheinen als senkrechte Markierungen; Hover zeigt Zeitpunkt, Karte und Werte. Gezeichnet mit `_draw()` in einem eigenen Control, keine Bibliothek.

**Gewählte Karten (E6):** jede Karte mit Name, Seltenheit (Farbe + Text), Stufe, Zeitpunkt der Wahl; Verschmelzungen eigens markiert. Karten ohne eigenen Schaden stehen nur hier.

**Heilung / Absorb (E5):** Heilung je Quelle (Lebensraub, Regeneration, Karten, Belohnungen …) mit Summe und HPS; Absorb der Barriere mit Summe. Nur was tatsächlich geheilt bzw. geschluckt wurde.

**Bedienung:** Esc oder „Schließen“ führt zurück dorthin, wo das Fenster geöffnet wurde. Im Pausenmenü bleibt das Spiel pausiert (`PROCESS_MODE_WHEN_PAUSED`).

### A7 – Öffnen (E7)

- **Ergebnisbildschirm** Dungeon (`dungeon_result_screen`) und Boss (`boss_result_screen`): Button „Schaden anzeigen“ (E9). Funktioniert bei Sieg, Niederlage und Aufgeben.
- **Pausenmenü** (`pause_menu`): derselbe Button, zeigt den Stand des laufenden Kampfes.
- Die Auswertung lebt bis zum Verlassen des Ergebnisbildschirms (E8). „Nochmal“ beginnt ein neues Zählwerk.

### A8 – Config (Regel 8)

`src/config/damage_meter/damage_meter_config.gd` + `.tres`, mit `validate()` und Test, der alle `.tres` lädt:

- `@export_group("Meter")`: `refresh_interval_ms`, `dps_min_active_ms`, `max_rows`, `reorder_hysteresis_percent`, `default_visible` (true, E11), `default_anchor` (Startposition 0–1, oben rechts), Breite, Balkenhöhe.
- `@export_group("Auswertung")`: `timeline_bucket_ms`, `timeline_max_buckets`, `chart_max_lines`, Linienstile.
- `@export_group("Quellen")`: Name je Zeile (`owner_id`) und je Teil (`part_id`); Akzentfarbe nur für Zeilen, deren Config keine eigene `accent_color` hat. Fehlt eine benutzte Quelle, schlägt `validate()` bzw. ein Test fehl.
- `@export_group("Texte")`: alle Beschriftungen und Vorlagen mit Platzhalterprüfung (`ConfigChecks.find_template_problems`), Einzahl/Mehrzahl passend zur Zahl („1 Treffer“, „2 Treffer“, „1 Kill“, „3 Kills“).
- `accent_color` des Meters selbst (Regel 14) für Fensterkopf und Auswahl-Marker.

### A9 – Regeln-Fenster und Enzyklopädie (Regel 12)

- Neue Seite „Schadensstatistik“ (`InfoSection.Category`) mit kurzer Erklärung: was das Meter zählt, DPS seit Erhalt, effektiver Schaden, Overkill, warum die Summe kleiner ist als die Schadenszahlen.
- `StatTermDef` mit „i“-Tooltip für **DPS seit Erhalt**, **Effektiver Schaden**, **Overkill**, **Absorb**.
- Kapitel in der `EncyclopediaConfig`; die Taste unter „Erste Schritte“.
- Das Auswertungsfenster bekommt einen `EncyclopediaButton` zu seiner Seite.

### A10 – CHANGELOG

Eintrag unter der laufenden Version (spielersichtbar).

## 5. Nicht Teil dieses PRD

Speichern oder Vergleich mit früheren Läufen, Schaden nach Gegnerart oder Element, erlittener Schaden, geschätzter Anteil von Stützkarten, Export (CSV), Online-Ranglisten, Mobil/Touch.

## 6. Tests (GUT)

- `DamageMeterSource.create` lehnt leere IDs ab; `DamageRoll.with_damage` / `as_minor_tick` behalten die Quelle.
- `DamageMeterTally`: Treffer, Krits, höchster Treffer/Krit, Durchschnitt, Kills, Overkill; DPS seit Erhalt mit Aktivierung in Minute 8; Anlaufzeit `dps_min_active_ms`; Gnadenstoß zählt als eigener Teil; Verschmelzung beendet die aktive Zeit; Sortierung nach DPS; Zusammenlegen der Zeitfenster ab `timeline_max_buckets`.
- **Invariante Dungeon:** In einem simulierten Lauf ist die Summe aller Zeilen = Summe des tatsächlich abgezogenen Lebens + geschluckter Gegner-Schild aller Gegner. „Sonstiges“ = 0.
- **Invariante Boss:** dasselbe für Boss, Käfige, Ketten, Schildträger.
- Je Karten-Fähigkeit (Feuerwelle, Flammenmantel, Meteorschauer, Feuersturm, Glutbeben, Weltenbrand) landen ihre Treffer in ihrer Zeile; Brand-Takte unter dem Zauber, der den Brand gelegt hat.
- `source_ability_id` ist nach dem Umbau unverändert (Kills je Talentbaum wie vorher).
- Heilung zählt nur den geheilten Teil; Absorb nur den geschluckten Teil.
- Meter: Sichtbarkeit und Position werden gemerkt; Position wird ins Bild geklemmt; Klick auf das Meter feuert nicht.
- Config: alle `.tres` laden, `validate()` leer; jede benutzte Quelle hat Namen und Farbe.

## 7. Etappen

Je Etappe: Tests zuerst (rot), dann bauen (grün), `powershell -File tools/check.ps1`, Commit, kurzer Bericht, **Stopp bis „weiter“**.

| # | Etappe | Prüfung |
|---|--------|---------|
| 1 | Quellen-Katalog: `DamageMeterSource`, Felder an `AbilityHit`/`DamageRoll`/`EnemyBurn`; Tabelle aller Trefferstellen → Zeile/Teil (Anhang). **Daniel prüft die Tabelle.** | Tests Quelle; Tabelle vollständig |
| 2 | `DamageMeterTally` + Config (`damage_meter_config`) | Domain-Tests, Config-Test |
| 3 | Dungeon: Zuordnung aller Trefferstellen, `DamageTaken` aus `take_damage`, Füttern aus `DungeonHitApplier`, Heilung/Absorb, Kartenwahlen | Invariante Dungeon, „Sonstiges“ = 0 |
| 4 | Boss-Kampf: `BossDamageRecorder`, Zuordnung von Zaubern, Kunstwerken, Zustands-Takten | Invariante Boss |
| 5 | Live-Meter (Szene, Ziehen, Ein-/Ausblenden, Einstellungen, Reset) | UI-Tests, Screenshot |
| 6 | Auswertung (Tabelle, Unterzeilen, Karten, Heilung/Absorb) | UI-Tests, Screenshot |
| 7 | DPS-Verlauf (Diagramm) | Test Zeitfenster, Screenshot |
| 8 | Buttons in Ergebnisbildschirmen und Pausenmenü, Regeln-Fenster, Enzyklopädie, CHANGELOG | Gesamt-`check.ps1`, Spieltest Daniel |

## 8. Offene Fragen

Keine. F1–F5 sind am 06.12.2026 entschieden (E9–E13).

## 9. Abnahme

- `powershell -File tools/check.ps1` grün.
- In einem Dungeon-Lauf mit Feuerball, Feuerwelle und Flammenmantel zeigt das Meter drei Zeilen, nach DPS sortiert; die Feuerwelle zeigt eine faire DPS, obwohl sie spät gewählt wurde.
- Das Meter lässt sich verschieben, ein- und ausblenden, behält Position und Sichtbarkeit nach Neustart des Spiels und lässt sich über die Einstellungen zurücksetzen.
- Am Laufende öffnet „Schaden anzeigen“ die Auswertung mit Tabelle, aufklappbaren Unterzeilen, gewählten Karten, Heilung/Absorb und DPS-Verlauf; dasselbe im Pausenmenü und im Boss-Kampf.
- Der Spielstand ist unverändert (keine neue `schema_version`).
- Abweichungen von TheIdle in `docs/migration/NOTES.md` vermerken (TheIdle hat kein Damage-Meter).

## Anhang A – Trefferstellen → Zeile/Teil

Erstellt in Etappe 1 (06.12.2026) aus dem Code, Stand Commit nach `08b01402`. Die IDs stehen als
Konstanten in `DamageMeterSource` (`src/domain/combat/damage_meter_source.gd`, `OWNER_*`,
`PART_*`, Listen `ALL_OWNERS`/`ALL_PARTS`); die Namen dazu in der `DamageMeterConfig` (Etappe 2).
Zeilennummern sind die vor Etappe 3; maßgeblich ist die genannte Funktion. „Auslöser“ heißt: Zeile
des Treffers, der diesen Treffer ausgelöst hat (Regel 1), mit dem genannten Teil. Treffer mit
Schaden 0 (Zug, Kälte ohne Schaden, Festhalten, Lockrune) zählen nach A2 nicht und stehen nur der
Vollständigkeit halber hier.

### A.1 Zeilen (owner_id)

| owner_id | Zeile im Meter | Art |
|---|---|---|
| `fireball`, `chain_lightning`, `pulse`, `frost_lance`, `ember_beam`, `ember_spirits`, `rune_mine` | Start-Zauber (auch als gebundener Zauber eines Boss-Stabs: Zeile seines Zaubers) | gleich `AbilityHit.SOURCE_*` |
| `firewave`, `flame_cloak`, `meteor_shower`, `firestorm`, `ember_quake`, `world_blaze` | Karten-Fähigkeiten | `DamageMeterSource.owner_of_ability(DungeonAbility.Id)` |
| `spark_souls` | Funkenseelen (Karte mit eigenem Verhalten) | eigenständig (Regel 2: Orb eingesammelt) |
| `phoenix_ash` | Phönixasche (Karte) | eigenständig (Tod der Figur) |
| `vulcan_heart` | Herz des Vulkans (Relikt) | eigenständig, gleich `VulcanHeart.SOURCE` |
| `ash_crown` | Aschekrone (Relikt, Aschefelder) | eigenständig, gleich `AshFields.SOURCE` |
| `artwork_ember_orbit`, `artwork_retaliation_ring`, `artwork_ember_leap`, `artwork_phase_ember`, `artwork_fire_nova`, `artwork_phoenix_feather` | Kunstwerke Glutorbit, Rachefeuer, Glutsprung, Phasenglut, Feuernova, Phönixfeder | eigenständig |
| `death_spark` | Todesfunke (Unterstützungs-Rune) | eigenständig, gleich `AbilityHit.SOURCE_DEATH_SPARK` |
| `storm_cell` | Gewitterzelle (Runenwort) | eigenständig, gleich `AbilityHit.SOURCE_STORM_CELL` |
| `rule_fire_death` | Feuertod (Regel der Figur) | eigenständig (Kill eines brennenden Gegners) |
| `rule_shatter_rain` | Scherbenregen (Frostweber) | eigenständig (Tod oder Auftauen eines Eingefrorenen) |
| `other` | Sonstiges | Rest und jeder Treffer mit `meter_source == null` |

**Kopien des Zaubers sind der Zauber selbst** (Teil wie das Hauptgeschoss, `direct`/`splash`):
Mehrfachschuss, Zwillingsfeuer und Glutkern (Kunstwerke), Zwillingsdocht und Rückwärtsschuss
(Relikte), Spiegelbild (Kunstwerk), Eisgeburt der Frostlanze. Sie fliegen als Geschosse des
Start-Zaubers (`DungeonFireballShots`, `BossFireballVolley`) und tragen heute dessen
`source_ability_id`; eine eigene Zeile hieße, jedem Geschoss eine zweite Quelle mitzugeben.

### A.2 Dungeon (Senke: `DungeonWorld._apply_hits` → `DungeonHitApplier.apply`; dieselben Klassen in `DungeonRunSimulation._apply_hits`)

| Datei:Zeile (Funktion) | was | Zeile | Teil |
|---|---|---|---|
| `combat/fireball_flight.gd:356` (`strike_crowd`) | Direkttreffer eines Geschosses (Feuerball, Frostlanze, Splitter) | Start-Zauber der Geschosse (`DungeonFireballShots.source_id`) | `direct`; Splitter (`flight.is_shard()`, Splitterglut/Suchsplitter, `fireball_shatter.gd:27`): `shard` |
| `combat/fireball_flight.gd:369` (`strike_crowd`) | Explosion um den Einschlag | wie oben | `splash` (Splitter: `shard`) |
| `dungeon/dungeon_fireball_shots.gd:417` (`_explode_charges`) | Zeitzünder (Rune) | wie oben | `delayed_blast` |
| `dungeon/dungeon_fireball_shots.gd:441` (`_take_pulls`) | Sog, Schaden 0 | – | zählt nicht |
| `dungeon/ember_puddle_field.gd:169` (`_tick`) über `DungeonFireballShots._puddles` | Feuerpfützen (Glutsamen, Korona) | Start-Zauber der Geschosse | `puddle` |
| `dungeon/ember_puddle_field.gd:154` (`_explode`) | Nachglut einer erloschenen Pfütze | Start-Zauber der Geschosse | `afterglow` |
| `dungeon/frost_lance_ground.gd:257` (`_hold_and_tick`) | Takte der Eiswand | `frost_lance` | `ice_wall` |
| `dungeon/frost_lance_ground.gd:274` (`_melt`) und `:280` | Bruchkante (Zersplittern beim Schmelzen) | `frost_lance` | `shatter` |
| `dungeon/frost_lance_ground.gd:89/249/297` | Kälte ohne Schaden, Festhalten, Kristall | – | zählt nicht |
| `combat/frost_shatter.gd:21` (`shards_in_crowd`) über `DungeonHitApplier._shatter` | Scherben des Zersplitterns | Auslöser | `shatter` |
| `dungeon/frost_lance_hit_rules.gd:133` (`_shatter`) | Splitterkette, Glas, Kernsplitter | `frost_lance` | `shatter` |
| `dungeon/frost_lance_hit_rules.gd:114` (`_steam`) | Dampfstoß | `frost_lance` | `steam` |
| `dungeon/chain_lightning_start_spell.gd:215` (`strike`) | Glieder der Kette (auch Rückschlag, Wanderfunke) | `chain_lightning` | `direct` |
| `dungeon/chain_lightning_start_spell.gd:225` (`strike`) | Weltendonner (`ChainLightningForms.world_thunder_strikes`) | `chain_lightning` | `thunder` |
| `runes/rune_word_hits.gd:24` (`ball_lightning_in_crowd`) | Kugelblitz (Runenwort) am Ende der Kette | `chain_lightning` (Auslöser) | `ball_lightning` |
| `dungeon/chain_lightning_start_spell.gd:123` (`_react`) | Kettenreaktion | `chain_lightning` | `chain_reaction` |
| `dungeon/chain_lightning_start_spell.gd:428` (`_queue_twitches`) | Nachzucken | `chain_lightning` | `twitch` |
| `dungeon/pulse_start_spell.gd:403` (`_pulse`) | Puls (auch Zwillingspuls, Feuerwalze) | `pulse` | `direct`; aus `strike_thorns` (Dornenschlag): `thorn_pulse` |
| `dungeon/pulse_start_spell.gd:371` (`_strike_center`) | Mittelschlag der Implosion | `pulse` | `implosion` |
| `dungeon/rune_mine_blasts.gd:76` (`hits_in`) | Explosion einer Mine (auch Kette, Nachbeben, Glyphenkreis) | `rune_mine` | `direct` |
| `dungeon/rune_mine_marks.gd:65` (`_mark_for`) | Lockrune, Pechfalle, Fesselrune, Schaden 0 | – | zählt nicht |
| `dungeon/ember_puddle_field.gd:169` über `advance_ground` von Pulsschlag und Runenmine | Boden der Rune Verweilen | `pulse` bzw. `rune_mine` | `ground` |
| `dungeon/ember_beam_start_spell.gd:614` (`_roll_hit`), Aufrufer Zeile 334 (Hauptziel) und 296 (Leuchtfeuer) | Takte am Ziel | `ember_beam` | `direct` |
| `dungeon/ember_beam_start_spell.gd:347` (`_roll_minor`), Aufrufer Zeile 175/183 | Nebenstrahlen (Prisma, Streulicht) und Kegel (Schweißbrenner) | `ember_beam` | `side_beam` |
| `dungeon/ember_beam_start_spell.gd:185` (`channel`) | Streifglut | `ember_beam` | `graze` |
| `dungeon/ember_beam_start_spell.gd:552` (`_burst_out`) | Glutausbruch | `ember_beam` | `outburst` |
| `dungeon/ember_spirits_start_spell.gd:663` (`_roll_hit`), Aufrufer `_strike_target` (308) und Weiterjagen in `_follow_kills` (428) | Stoß der Geister (auch Koloss, Stampfen) | `ember_spirits` | `direct` |
| ebenda, Aufrufer `_land_orbs` (377), `_shoot_from_brood` (393), Zwielicht in `_follow_kills` | Kugeln (Irrlichter, Lichterbrut, Zwielicht) | `ember_spirits` | `orb` |
| ebenda, Aufrufer `_inherited_hits` (612) | Erbe (Durchbohren, Glutbersten) | `ember_spirits` | `inherit` |
| ebenda, Aufrufer `_burn_out` (478) und `_burst` (634) | Explosionen erlöschender Geister (Opferglut, Wiederkehr, Funkenmeer) | `ember_spirits` | `burst` |
| `dungeon/ember_spirits_start_spell.gd:354` (`_trail`) | Glutfährte | `ember_spirits` | `trail` |
| `features/dungeon/dungeon_bound_caster.gd` (`advance`, `_strike`, `_launch_shot`, …) | Treffer des gebundenen Zaubers | Zeile seines Zaubers | wie bei seinem Zauber |
| `runes/support_trigger_hits.gd:12` (`reverb_of`) über `DungeonTriggers.on_main_hits` | Widerhall | Auslöser | `reverb` |
| `runes/support_trigger_hits.gd:33` (`nova_at`) | Nova des Todesfunkens | `death_spark` | `direct` |
| `runes/rune_word_hits.gd:87` (`storm_bolt_in_crowd`) | Blitz der Gewitterzelle | `storm_cell` | `direct` |
| `dungeon/enemy_impact.gd:25` (`collide`) | Aufprall (Feuerball-Talent, Brandung des Pulsschlags) | Auslöser | `impact` |
| `dungeon/dungeon_hit_applier.gd:295` (`_apply_corruption`) | Elementgeprägt mit fremdem Element | Auslöser | `imprint` |
| `dungeon/dungeon_hit_applier.gd:258` (`_execute`, kein `AbilityHit`) | Gnadenstoß: genommenes Restleben | Auslöser | `execute` |
| `dungeon/dungeon_rule_effects.gd:183` (`_strike`) | Donnerschlag (jeder n-te Treffer) | Auslöser | `thunder_strike` |
| `dungeon/dungeon_rule_effects.gd:163` (`_explode`) | Feuertod | `rule_fire_death` | `direct` |
| `dungeon/shatter_rain.gd:21` (`hits_around`) über `DungeonRuleEffects.on_landed` und `EnemyHorde.update` (Auftauen) | Scherbenregen | `rule_shatter_rain` | `direct` |
| `dungeon/enemy_horde.gd:232` (`_create_burn_hit`) | Brand-Takt | `EnemyBurn.meter_source` (Zeile des Entzünders) | `burn` |
| `dungeon/area_pulse_ability.gd:109` (`_create_pulse`) über `UnlockedAbilities._advance_firewave` | Welle und zweite Welle | `firewave` | `direct`; Nachhall (`advance_echoes`): `echo` |
| ebenda über `UnlockedAbilities._advance_flame_cloak` | Takt der Aura | `flame_cloak` | `direct` |
| `dungeon/corpse_explosions.gd:42` (`hit_enemies`) | Leichenzünder (Wandlung) | `flame_cloak` | `corpse_explosion` |
| `dungeon/unlocked_abilities.gd:345` (`_advance_cloak_transformations`) | Glutpanzer, Rückschaden (Wandlung) | `flame_cloak` | `ember_armor` |
| `dungeon/meteor_shower_ability.gd:64` (`advance`) | Meteor | `meteor_shower`; im Glutbeben `ember_quake`, im Weltenbrand `world_blaze` | `direct`; in Glutbeben und Weltenbrand `meteor` |
| `dungeon/ember_puddle_field.gd:169` über `MeteorShowerAbility._lava` | Glutkrater (Wandlung, Lava) | Zeile der Meteor-Instanz | `crater` |
| `dungeon/firestorm_ability.gd:72` (`_advance_ticks`) | Wirbel | `firestorm` bzw. `world_blaze` | `vortex` |
| `dungeon/firestorm_ability.gd:114` (`_strike_at_peak`) | Puls am Höhepunkt | `firestorm` bzw. `world_blaze` | `pulse` |
| `dungeon/unlocked_abilities.gd:414` (`_advance_ember_quake`) | Feuerring des Einschlags | `ember_quake` | `ring` |
| `dungeon/spark_field.gd:84` (`_hit_enemies`) | Funken der Funkenseelen | `spark_souls` | `direct` |
| `relics/spark_chain.gd:28` (`chain`) | Seelenkette (Relikt, Sprung eines Funkens) | Auslöser (`spark_souls`) | `chain` |
| `dungeon/phoenix_revive.gd:60` (`create_hits`) | Explosion der Phönixasche | `phoenix_ash` | `direct` |
| `combat/phoenix_feather_revive.gd:24` (`create_hits`) | Explosion der Phönixfeder | `artwork_phoenix_feather` | `direct` |
| `relics/vulcan_heart.gd:103` (`_hit_all`) | Explosion des Herz des Vulkans | `vulcan_heart` | `direct` |
| `relics/ash_fields.gd:69` (`_hit_all`) | Aschefeld nach jeder Feuerwelle | `ash_crown` | `direct` |
| `features/artwork/artwork_actives.gd:501` (`_build_hits`), Aufrufer 132 / 139 / 151 / 408 | Glutorbit / Rachefeuer / Feuernova / Glutsprung | `artwork_ember_orbit` / `artwork_retaliation_ring` / `artwork_fire_nova` / `artwork_ember_leap` | `direct` |
| ebenda, Aufrufer 340 / 347 (`_advance_phase`) | Phasenglut: Explosion / Spur | `artwork_phase_ember` | `explosion` / `trail` |
| `features/artwork/artwork_actives.gd:159` (`advance`) | Zug des Aschenwirbels, Schaden 0 | – | zählt nicht |

### A.3 Boss-Kampf (Senke: `BossArena._deal_damage`, erreicht über `_on_fireball_hit`, `_on_effect_hit` und die Takte in `_run_fight_frame`)

| Datei:Zeile (Funktion) | was | Zeile | Teil |
|---|---|---|---|
| `combat/boss_fireball_volley.gd:252` (`_report_hit`) → `fireball_weapon.gd:213` | Direkttreffer eines Geschosses | Start-Zauber | `direct` |
| `combat/boss_fireball_volley.gd:244` (`_report_hit`, `flight.is_twin`) | zweiter Feuerball des Zwillingsfeuers | Start-Zauber | `direct` |
| `combat/boss_fireball_volley.gd:272` (`_report_hit`) | Explosion (Glutkern, Schlüsselknoten) | Start-Zauber | `splash` |
| `combat/boss_fireball_volley.gd:297/305` (`_explode_charges`) | Zeitzünder | Start-Zauber | `delayed_blast` |
| `player_spellcaster.gd:161` → `fireball_weapon.launch_echo` | Spiegelbild (Kunstwerk) | Start-Zauber | wie Geschosse |
| `player_spellcaster.gd:544` (`_release_strikes`) mit `chain_lightning_arena_spell.gd`, `chain_lightning_forms.gd:145` | Kettenblitz, Weltendonner | `chain_lightning` | `direct` / `thunder` |
| `runes/rune_word_hits.gd:47` (`ball_lightning_in_arena`) | Kugelblitz | `chain_lightning` | `ball_lightning` |
| `player_spellcaster.gd:544` mit `pulse_arena_spell.gd:95` | Puls | `pulse` | `direct` |
| `player_spellcaster.gd:521` (`_emit_impacts`) mit `rune_mine_arena_spell.gd:148` | Minen | `rune_mine` | `direct` |
| `player_spellcaster.gd:460/462` (`_channel_beam`) mit `ember_beam_arena_spell.gd` | Glutstrahl (erste und weitere Takte, `is_repeat`) | `ember_beam` | `direct` |
| `player_spellcaster.gd:490/492` (`_lead_spirits`) mit `ember_spirits_arena_spell.gd` | Stöße; Explosionen der Opferglut (`is_repeat`) | `ember_spirits` | `direct` / `burst` |
| `arena_bound_caster.gd:286/288/294/302` | gebundener Zauber | Zeile seines Zaubers | wie bei seinem Zauber |
| `arena_triggers.gd:150` (`_on_hit`) → `:211` (`_report`) | Widerhall | Auslöser | `reverb` |
| `arena_triggers.gd:238` (`_nova_at`) | Nova des Todesfunkens | `death_spark` | `direct` |
| `arena_triggers.gd:263` (`_storm_bolt_at`) | Gewitterzelle | `storm_cell` | `direct` |
| `boss_arena.gd:917` (`_advance_artwork`) mit `artwork_actives.gd` | Kunstwerke wie im Dungeon | wie A.2 | wie A.2 |
| `boss_arena.gd:932` (`_revive_with_feather`) | Phönixfeder | `artwork_phoenix_feather` | `direct` |
| `boss_arena.gd:479` ← `boss_conditions.gd:95` (`advance`) | Brand-Takt am Ziel | Zeile des Entzünders | `burn` |
| `boss_arena.gd:479` ← `arena_rule_effects.gd:126` (`on_hit`) | Donnerschlag | Auslöser | `thunder_strike` |
| `boss_arena.gd:479` ← `arena_rule_effects.gd:196` (`_explode`) | Feuertod | `rule_fire_death` | `direct` |
| `boss_arena.gd:479` ← `arena_rule_effects.gd:248` (`_note_brittle`) | Scherbenregen | `rule_shatter_rain` | `direct` |
| `boss_arena.gd:479` ← `boss_arena_conditions.gd:279` (`note_direct_hit`) → `FrostShatter.ticks_in_arena` | Eis zerspringt um ein sprödes Ziel | `frost_lance` | `shatter` |
| `boss_arena.gd:478` ← `player_spellcaster.gd:316` (`instant.advance_ground`) | Boden der Rune Verweilen | `pulse` bzw. `rune_mine` | `ground` |
| `deathknight_boss.gd:169` (`_catch_blink`) | Blink zerreißt die schwächste Kette (`INF`, an `_deal_damage` vorbei) | – | **zählt nicht** (Mechanik des Bosses, kein Zauberschaden; Entscheidung Etappe 1) |

Mechaniken der Bosse (Archivar-Siegel, Käfig-Abbau ohne Treffer usw.) sind kein Spielerschaden. Am
Übungsziel (E13) laufen dieselben Wege, nur `_practice_target.take_hit` statt des Bosses.

### A.4 Stellen, an denen die Quelle weitergereicht werden muss (für Etappe 3 und 4)

Hier geht die Quelle heute verloren oder wird überschrieben. Die Spielmechanik darf sich dabei nicht
ändern: An Stellen, die einen Wurf neu bauen und `is_minor_tick`/`chill_fill` absichtlich nicht
mitnehmen, wird **nur** `meter_source` übernommen, nicht `with_damage` eingesetzt.

| Stelle | Problem | Weiterreichen |
|---|---|---|
| `dungeon_fireball_shots.gd:273` (`advance`, `AbilityHit.attribute_all`) | stempelt Geschosse, Pfützen, Ladungen, Eiswand und Splitter gleich | Teil dort setzen, wo der Treffer entsteht; die Zeile mit `source_id` nur, wo `meter_source` noch `null` ist |
| `dungeon_hit_applier.gd:190/233` → `EnemyConditions.apply` | gibt nur `source_ability_id` an den Brand | neuer optionaler Parameter bis `EnemyBurn.ignite(…, hit_meter_source)` (Etappe 1 fertig) |
| `enemy_horde.gd:310` (`_spread_burns` → `catch_from`) | Lauffeuer | übernimmt `meter_source` (Etappe 1 fertig) |
| `boss_conditions.gd:69` (`apply` → `ignite(…, &"")`) und `BossConditions.BurnTick` | Boss-Brand kennt keine Quelle, der Takt hat kein Feld dafür | `apply` bekommt die Quelle, `BurnTick` ein Feld `meter_source` |
| `arena_rule_effects.gd:109` (`on_hit`), `:265` (`_add_tick`) | Donnerschlag/Feuertod/Scherbenregen-Takte ohne Quelle | Quelle des Treffers an `on_hit`, Takte tragen sie |
| `DamageRoll.create` statt Abwandlung: `boss_arena.gd:480/692/918/932`, `boss_arena_conditions.gd:218` (`boost_hit`), `artwork_offense.gd:68` (`force_crit`), `boss_fireball_volley.gd:251/270`, `projectile_course.gd:145`, `delayed_blast_charges.gd:39`, `chain_lightning_path.gd:224`, `chain_lightning_forms.gd:145`, `pulse_arena_spell.gd:95`, `rune_mine_arena_spell.gd:148`, `rune_mine_start_spell.gd:289/458`, `rune_word_hits.gd:47`, `arena_triggers.gd:150/238/263`, `fireball_shatter.gd:27` | neuer Wurf ohne `meter_source` | `meter_source` des Ausgangswurfs übernehmen bzw. die Quelle des Effekts setzen |
| `upgrade_behaviors.gd:155` (`apply_offense`) | ändert den Treffer an Ort und Stelle | nichts zu tun (Quelle bleibt) |
| `dungeon_rule_effects.gd:165` (Feuertod übernimmt `burn.source_ability_id`) | Kill zählt für den Talentbaum des Brandes (Mechanik) | bleibt; `meter_source` = `rule_fire_death` |
