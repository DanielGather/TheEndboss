# PRD – Account-Meilensteine (Gesamt-Kill-Meta-Progression, Godot 4)

**Projekt:** TheEndboss – Godot 4.7 (GDScript)
**Bereich:** Account-weite Meta-Progression über Gesamt-Kills (alle Fähigkeiten, Dungeon + Boss) – Meilenstein-Punkte, frei verteilbar auf eine kleine Liste permanenter Mini-Boni. Min-Max-Spielplatz für Vielspieler.
**Grundlage:** `KONZEPT_Feuerball_Talente_Meta_Progression.md` (Teil B). Bei Widersprüchen gilt **dieses PRD**.
**Verhältnis zu `PRD_Feuerball_Talentbaum.md`:** technisch unabhängig, kann separat umgesetzt/getestet werden. Beide nutzen dieselbe Grundidee (Kill-Zählung mit `source_ability_id`), aber dieses PRD braucht die Fähigkeits-Zuordnung **nicht** – hier zählt jeder Kill, unabhängig von der Quelle.
**Voraussetzungen:**
- `AccountStats` existiert mit Schema-Version + Migration (siehe `PRD_Statistik_Bestzeiten.md`).
- Charakterwerte-System existiert (Stat-Keys `max_hp`, `attack_damage`, `hp_regen`, `move_speed`, `crit_chance`, `crit_damage` – siehe `PRD_Charakter_Werte_Ausruestung.md`).
- Dungeon-Gewichtung existiert (`dungeon_stat_weights.tres`, siehe `PRD_Faehigkeiten_Upgrades_Seltenheit.md`, Abschnitt 10.1).
- Profil-Screen mit Reitern/Buttons existiert (siehe `01_STAND_IMPLEMENTIERT.md`).
**Stand:** 13.11.2026 · Version 1.0

**Entscheidung mit Daniel (14.11.2026, gilt vor dem Text unten):** Das Profil bekommt zwei Reiter, „Übersicht“ (wie bisher) und „Meilensteine“. Im Boss-Kampf zählt jedes besiegte Ziel als Kill (der Boss, beim Seelenhirten auch Opferseelen und Schildträger), wie beim Feuerball-Talentbaum.

---

## 1. Ziel

1. Jeder Kill im Spiel – **egal welche Fähigkeit, egal Dungeon oder Boss** – zählt auf einen **Account-weiten Gesamt-Kill-Zähler**.
2. Bei festen Kill-Schwellen (Meilensteinen) gibt es **Punkte**. Jeder Punkt wird frei auf eine **kleine, feste Liste von sechs winzigen Boni** verteilt (Angriffsschaden, Leben, Lebensregeneration, Bewegungstempo, Krit-Chance, Krit-Schaden).
3. Punkte sind **jederzeit kostenlos umverteilbar** – das ist der Min-Max-Spielplatz: viel Schaden vs. viel Leben vs. Mischung, ausprobierbar ohne Reue.
4. Die Boni wirken **dauerhaft, account-weit**, in Dungeon **und** Bosskampf, und laufen durch die bestehende Dungeon-Gewichtung wie normale Ausrüstung.
5. Ein neuer Profil-Reiter **„Meilensteine“** zeigt Fortschritt, verfügbare Punkte und die Bonus-Verteilung.

**Grundprinzip (wie in allen PRDs):** Keine Magic Numbers im Code. Jeder Wert steht in einer **`.tres`-Resource**, ist im **Inspector** bearbeitbar und hat einen deutschen `##`-Doc-Kommentar (Einheit + Beispiel).

**Vor dem Start – bestehenden Code lesen:**
- Wie wird aktuell `AccountStats.dungeon_best_kills` befüllt? Läuft dort schon ein Gesamt-Kill-Zähler über alle Läufe mit, oder nur ein Bestwert pro Lauf (`dungeon_best_kills` ist laut `PRD_Statistik_Bestzeiten.md` ein **Bestwert**, kein kumulativer Zähler – hier muss ein **neues, zusätzliches** kumulatives Feld ergänzt werden, das nie sinkt und sich über alle Läufe und Bosskämpfe aufsummiert).
- Wird in Boss-Kämpfen aktuell überhaupt irgendwo eine Kill-Zahl mitgezählt (laut Ist-Stand hat der Boss-Kampf i. d. R. nur einen Gegner – zählt ein Bosssieg als „1 Kill“, oder zählen dort ggf. Adds/Diener mit)? Klären, bevor die Zählung angebunden wird.
- Wie ist der Spielstand aufgebaut (`SaveData`, `AccountStats`, Migration/Schema-Version)? Wo passt `total_kill_count` und `milestone_points` am besten hin?
- Wie berechnet sich der Charakter-Endwert aktuell (`computeStats`/`FinalStats`-Äquivalent aus `PRD_Charakter_Werte_Ausruestung.md`)? Dort müssen die Meilenstein-Boni als zusätzliche, dauerhafte Quelle einfließen (Abschnitt 4.3).
- Wie ist `dungeon_stat_weights.tres` angebunden – wendet sie sich auf **alle** Boni gleich an, die nicht aus der Basis kommen, oder nur auf Ausrüstungsboni im engeren Sinn? Falls Letzteres: Meilenstein-Boni müssen denselben Pfad nutzen wie Ausrüstung, nicht wie Basiswerte.
- Welche Reiter/Buttons gibt es aktuell im Profil-Screen (`account_stats_panel`, „Neustart“, „Fortschritt zurücksetzen“)? Dort wird der neue Reiter „Meilensteine“ ergänzt.
- Test-Framework (GUT/gdUnit4) wie in den anderen PRDs.

**Bestehende Strukturen und Namenskonventionen erweitern statt parallel neu bauen.** Die Namen hier sind Vorschläge. Abweichungen kurz in der Zusammenfassung nennen.

---

## 2. Scope

### In Scope
- Account-weiter, kumulativer Gesamt-Kill-Zähler (unabhängig von `dungeon_best_kills`, das ein Bestwert bleibt)
- Meilenstein-Liste mit Kill-Schwellen und Punktebelohnung (`MilestoneDef`, `.tres`)
- Bonus-Pool mit 6 Werten, frei und kostenlos verteilbar/umverteilbar
- Anbindung der Boni an die Charakter-Endwert-Berechnung, inkl. Dungeon-Gewichtung
- Speicherung (Gesamt-Kills, verteilte Punkte pro Bonus), Migration
- Konfigurierbares, noch nicht festgelegtes Reset-Verhalten (zwei Flags statt hartcodierter Logik)
- UI: neuer Profil-Reiter „Meilensteine“, Hinweis am Lauf-/Kampfende bei erreichtem Meilenstein
- Dev-Werkzeuge (nur Debug-Build)

### Out of Scope (später)
- Feuerball-Talentbaum / weitere Fähigkeits-Bäume – eigenes PRD (`PRD_Feuerball_Talentbaum.md`)
- Lebensraub oder Abklingzeitreduktion im Bonus-Pool (bewusst ausgeschlossen, siehe Konzept)
- Endgültige Festlegung des Reset-Verhaltens bei „Neustart“/„Fortschritt zurücksetzen“ (die Buttons sind laut Daniel aktuell nur Test-Werkzeuge)
- Rangliste/Normiert-Modus

---

## 3. Begriffe

| Begriff | Bedeutung |
|---|---|
| **Gesamt-Kill-Zähler** | Account-weite, nie sinkende Summe aller Kills, über alle Fähigkeiten, Dungeon und Boss |
| **Meilenstein** | Feste Kill-Schwelle, bei deren Erreichen Punkte gutgeschrieben werden |
| **Meilenstein-Punkt** | Investierbare Einheit, frei auf den Bonus-Pool verteilbar |
| **Bonus-Pool** | Die 6 Statwerte, auf die Punkte verteilt werden können |

---

## 4. Datenmodell

### 4.1 Gesamt-Kill-Zählung

```gdscript
## Account-weiter, nie sinkender Zähler aller Kills (Dungeon + Boss, alle Fähigkeiten).
## Getrennt von AccountStats.dungeon_best_kills (das bleibt ein Bestwert pro Lauf).
var total_kill_count: int = 0
```

- Wird am Ende jedes Dungeon-Laufs und jedes Bosskampfs (auch bei Niederlage/Abbruch) um die in diesem Durchgang erzielten Kills erhöht – an derselben Stelle, an der heute `record_combat_totals`/`record_boss_result` aufgerufen wird.
- Zählt **unabhängig** von `source_ability_id` – jeder Kill zählt, auch durch Fähigkeiten ohne Fähigkeits-Bezug (anders als im Feuerball-Talentbaum-PRD).
- Reine Funktion `AccountKillTracker.add_kills(current_total: int, kills_this_run: int) -> int` (simple Addition, aber zentral und testbar statt verteilt im Code).

### 4.2 `MilestoneDef` und Meilenstein-Liste

```gdscript
class_name MilestoneDef
extends Resource

## Kumulative Gesamt-Kills, ab denen dieser Meilenstein erreicht ist
@export var required_kills: int = 10
## Punkte, die beim Erreichen gutgeschrieben werden
@export var points_awarded: int = 1
```

```gdscript
class_name MilestoneConfig
extends Resource
## Meilensteine in aufsteigender Reihenfolge nach required_kills. Reihenfolge wird beim Laden geprüft.
@export var milestones: Array[MilestoneDef] = []
```

`res://data/meta/milestone_config.tres`, Startwerte:

| # | `required_kills` | `points_awarded` |
|---|---|---|
| 1 | 10 | 1 |
| 2 | 50 | 1 |
| 3 | 200 | 1 |
| 4 | 1.000 | 2 |
| 5 | 5.000 | 2 |
| 6 | 10.000 | 3 |
| 7 | 25.000 | 3 |
| 8 | 50.000 | 4 |
| 9 | 100.000 | 5 |
| 10 | 250.000 | 5 |
| 11 | 625.000 | 6 |
| 12 | 1.562.500 | 6 |
| … | ×2,5 weiter | +1 alle 2 Stufen |

- Liste ist frei erweiterbar (einfach weitere `MilestoneDef`-Einträge anhängen). Ab # 13 keine feste Formel im Code – Daniel trägt weitere Einträge nach demselben Muster (×2,5 Kills, +1 Punkt alle 2 Stufen) selbst in die `.tres` ein, oder ich ergänze sie bei Bedarf in einem späteren Schritt.
- Reine Funktion `MilestoneCalc.points_earned(total_kills: int, config: MilestoneConfig) -> int` – Summe aller `points_awarded`, deren `required_kills <= total_kills`. Unit-testbar, deterministisch.
- Verfügbare Punkte = `MilestoneCalc.points_earned(total_kills, config) − bereits_verteilte_punkte` (verteilte Punkte werden gespeichert, siehe 4.4 – **nicht** aus der Kill-Zahl zurückgerechnet, damit Umverteilen keine Punkte kostet).

### 4.3 Bonus-Pool

```gdscript
class_name MetaBonusDef
extends Resource

## Stat-Key, identisch zu den Charakterwerten (z. B. &"attack_damage", &"max_hp", …)
@export var stat: StringName
@export var display_name: String
## Wert, den EIN investierter Punkt zu diesem Stat addiert (flat). 0.1 = +0,1 Angriffsschaden
@export var value_per_point: float = 0.1
@export var icon: Texture2D
```

```gdscript
class_name MetaBonusPoolConfig
extends Resource
@export var bonuses: Array[MetaBonusDef] = []
```

`res://data/meta/meta_bonus_pool_config.tres`, Startwerte (bestätigt, **nur diese 6**):

| Stat-Key | Anzeige | `value_per_point` |
|---|---|---|
| `attack_damage` | Angriffsschaden | +0,1 |
| `max_hp` | Leben | +50 |
| `hp_regen` | Lebensregeneration | +0,05/s |
| `move_speed` | Bewegungstempo | +2 |
| `crit_chance` | Krit-Chance | +0,002 (0,2 %) |
| `crit_damage` | Krit-Schaden | +0,01 (1 %) |

- **Kein** `lifesteal`, **kein** `cooldown_reduction` im Pool (Entscheidung, siehe Konzept) – bewusst, damit die absichtliche Dungeon-Bremse auf diesen beiden Werten (Abschnitt 10.1–10.2 im Upgrade-PRD) nicht über einen zweiten Weg umgangen wird.
- Alle Werte **flat**, nicht prozentual – additiv zum Basiswert, bevor die Dungeon-Gewichtung greift (siehe 4.5).

### 4.4 Gespeicherter Fortschritt

```gdscript
class_name MetaProgressionState
extends RefCounted

var total_kill_count: int = 0
## Punkte, die aktuell in jeden Bonus investiert sind, keyed auf stat
var invested_points: Dictionary[StringName, int] = {}
```

- Gespeichert als neuer Block in `AccountStats` (oder eigene Top-Level-Struktur `MetaProgressionSave`), analog zum Mastery-Block im Feuerball-Talentbaum-PRD.
- Migration: alte Spielstände ohne diesen Block laden mit `total_kill_count = 0`, leerem `invested_points`.
- Verfügbare, noch nicht verteilte Punkte werden **nicht** gespeichert – sie ergeben sich immer aus `MilestoneCalc.points_earned(total_kill_count, config) − Σ invested_points.values()`. Das verhindert Inkonsistenzen bei Config-Änderungen (z. B. wenn Daniel später eine Punktzahl eines Meilensteins ändert).

### 4.5 Anwendung auf Charakterwerte

- Reine Funktion `MetaBonusCalc.compute_bonus(invested_points, pool_config) -> Dictionary[StringName, float]` – pro Stat `invested_points[stat] × value_per_point`.
- Diese Boni fließen in die bestehende Endwert-Berechnung als **eigene, dauerhafte Quelle** ein (neben Basis und Ausrüstung), analog zum Mastery-Effekt im Feuerball-Talentbaum-PRD, aber **nicht** fähigkeitsgebunden, sondern direkt auf die Charakterwerte selbst.
- Reihenfolge in der Fähigkeitswert-/Charakterwert-Berechnung: `Basis + Ausrüstung-Flat + Meilenstein-Flat`, dann `× (1 + Ausrüstung-Percent + …)`, wie in `computeStats`/`FinalStats` beschrieben (`PRD_Charakter_Werte_Ausruestung.md`, Abschnitt 5) – Meilenstein-Boni laufen also wie ein zusätzlicher flacher Ausrüstungsbonus, nicht wie ein Basiswert.
- **Dungeon-Gewichtung:** Meilenstein-Boni zählen im Dungeon wie Ausrüstungsboni, also mit dem Faktor aus `dungeon_stat_weights.tres` (Abschnitt 10.1 im Upgrade-PRD) – **nicht** mit Faktor 1.0 wie Basiswerte. Das verhindert, dass die Meilensteine z. B. `move_speed` oder `crit_chance` im Dungeon stärker durchschlagen als normale Ausrüstung. Konkret: Die bestehende Gewichtungsformel `dungeon_wert = basis + (endwert_mit_ausrüstung − basis) × gewicht` bekommt den Meilenstein-Flat-Bonus in den „Ausrüstungsanteil“ addiert, bevor der Gewichtungsfaktor angewendet wird.
- Da der Pool keine `lifesteal`/`cooldown_reduction`-Einträge enthält, ist eine Sonderbehandlung für die bestehenden Bremsen (Lebensraub-Budget, Mitleid-freie Heilungsreduktion) **nicht** nötig – diese beiden Werte bleiben von diesem System komplett unberührt.

---

## 5. Reset-Verhalten (einstellbar, nicht festgelegt)

```gdscript
class_name MetaProgressionResetConfig
extends Resource
## Bleibt der Gesamt-Kill-Fortschritt + verteilte Punkte bei "Neustart (Statistiken behalten)" erhalten?
@export var milestones_survive_soft_reset: bool = true
## Bleibt der Gesamt-Kill-Fortschritt + verteilte Punkte bei "Fortschritt zurücksetzen" erhalten?
@export var milestones_survive_hard_reset: bool = true
```

- `res://data/meta/meta_progression_reset_config.tres`, beide Default `true` (Fortschritt bleibt vorerst immer erhalten).
- Die eigentliche Reset-Logik im Profil ruft **ausschließlich** `MetaProgressionReset.on_soft_reset(state, config) -> MetaProgressionState` bzw. `on_hard_reset(...)` auf, die intern die Flags prüfen und entweder den unveränderten Zustand oder einen leeren `MetaProgressionState` zurückgeben. **Keine** verteilte If-Abfrage an den bestehenden Reset-Stellen im Code – nur dieser eine Aufruf wird dort ergänzt.
- Grund für diese Lösung: Die Profil-Buttons „Neustart“/„Fortschritt zurücksetzen“ sind laut Daniel aktuell nur zum Testen gedacht, ihr endgültiges Verhalten ist offen. Sobald das geklärt ist, reicht eine Config-Änderung, kein Codeumbau.

---

## 6. UI

### 6.1 Profil-Reiter „Meilensteine“
- Neuer Reiter neben den bestehenden Profil-Inhalten (`account_stats_panel`).
- Kopfbereich: Gesamt-Kill-Zahl, Fortschrittsbalken zum nächsten Meilenstein („3.420 / 5.000 Kills bis zum nächsten Punkt“), verfügbare Punkte.
- Bonus-Liste: pro Bonus Icon, Name, aktuell investierte Punkte, resultierender Bonus-Wert (z. B. „12 Punkte → +1,2 Angriffsschaden“), Buttons „+“/„−“ (deaktiviert ohne verfügbare Punkte bzw. bei 0 investierten Punkten).
- Umverteilen ist **sofort und kostenlos**: „−“ auf einem Bonus gibt den Punkt sofort als verfügbar zurück, kein Bestätigungsdialog nötig.
- Liste der nächsten 3–5 Meilensteine mit ihrer Kill-Schwelle und Punktzahl, zum Planen.

### 6.2 Hinweis am Lauf-/Kampfende
- Wurde während des Laufs/Kampfs ein Meilenstein erreicht: kurzer Hinweis „Meilenstein erreicht: 10.000 Kills – 3 Punkte verfügbar!“ mit Button „Zu den Meilensteinen“.
- Mehrere Meilensteine in einem Lauf (bei sehr hohen Kill-Zahlen pro Lauf möglich): Hinweis fasst zusammen („2 Meilensteine erreicht – 5 Punkte verfügbar“).

---

## 7. Dev-Werkzeuge (nur `OS.is_debug_build()`)

- Dev-Panel (Erweiterung des bestehenden Debug-Item-Gebers oder eigenes Panel): Gesamt-Kills direkt setzen/addieren, alle Punkte eines Bonus auf Maximum/Null setzen, kompletten Meilenstein-Fortschritt zurücksetzen.

---

## 8. Dateistruktur (Vorschlag – an Projektkonvention anpassen)

```
res://data/meta/
  milestone_config.tres              ← Meilenstein-Liste, Kill-Schwellen, Punkte (HIER einstellen)
  meta_bonus_pool_config.tres        ← die 6 Boni, Wert pro Punkt (HIER einstellen)
  meta_progression_reset_config.tres ← Reset-Verhalten (HIER einstellen)

res://features/meta_progression/
  resources/   milestone_def.gd, milestone_config.gd, meta_bonus_def.gd, meta_bonus_pool_config.gd,
               meta_progression_reset_config.gd
  logic/       account_kill_tracker.gd, milestone_calc.gd, meta_bonus_calc.gd, meta_progression_state.gd,
               meta_progression_reset.gd
  ui/          milestones_panel.tscn (Profil-Reiter), milestone_result_hint.tscn (Lauf-/Kampfende),
               dev_milestones_panel.tscn
res://tests/meta_progression/
```

---

## 9. Tests (GUT bzw. vorhandenes Framework, headless)

- `AccountKillTracker.add_kills`: Summe wächst korrekt, sinkt nie, auch nicht bei 0 Kills in einem Lauf.
- `MilestoneCalc.points_earned`: korrekte Summe über mehrere Schwellen; 0 Punkte unterhalb der ersten Schwelle; exakt auf der Schwelle zählt der Meilenstein als erreicht.
- `MilestoneConfig`: unsortierte oder doppelte `required_kills` werden beim Laden erkannt (`push_warning`/`push_error` im Debug-Build).
- Verfügbare Punkte = `points_earned − Σ invested_points`, auch nach Umverteilen konsistent (Punkte gehen bei „−“ nicht verloren).
- `MetaBonusCalc.compute_bonus`: korrekte Summe je Stat, 0 bei 0 investierten Punkten, fehlender Stat im Dictionary = 0.
- Anbindung an Charakterwerte: Meilenstein-Flat-Bonus erscheint im Endwert wie ein Ausrüstungsbonus, inkl. korrekter Dungeon-Gewichtung (`move_speed`/`crit_chance` werden gedämpft, `attack_damage`/`max_hp` zählen voll, je nach `dungeon_stat_weights.tres`).
- Reset: `on_soft_reset`/`on_hard_reset` respektieren die Flags in `meta_progression_reset_config.tres`; bei `true` bleibt der Zustand unverändert, bei `false` wird er auf leer zurückgesetzt.
- Migration: alter Spielstand ohne Meta-Progression-Block lädt fehlerfrei mit `total_kill_count = 0`.

---

## 10. Akzeptanzkriterien

1. Jeder Kill in Dungeon und Bosskampf erhöht den Gesamt-Kill-Zähler, unabhängig von der verursachenden Fähigkeit; der Zähler sinkt nie und übersteht einen Neustart des Spiels.
2. Bei Erreichen jeder Schwelle aus `milestone_config.tres` werden die zugehörigen Punkte gutgeschrieben (Startwerte: 10/50/200/1.000/5.000/10.000/25.000/50.000/100.000/250.000 Kills → 1/1/1/2/2/3/3/4/5/5 Punkte).
3. Der Profil-Reiter „Meilensteine“ zeigt Gesamt-Kills, Fortschritt zum nächsten Meilenstein, verfügbare Punkte und die Bonus-Liste mit investierten Punkten je Bonus.
4. Punkte lassen sich frei auf die 6 Boni verteilen und **jederzeit kostenlos** umverteilen, ohne Punkte zu verlieren.
5. Jeder investierte Punkt erhöht den zugehörigen Charakterwert um den in `meta_bonus_pool_config.tres` hinterlegten Betrag (Startwerte: +0,1 Angriffsschaden, +50 Leben, +0,05/s Regeneration, +2 Tempo, +0,2 % Krit-Chance, +1 % Krit-Schaden).
6. Die Boni wirken in Dungeon und Bosskampf; im Dungeon laufen sie durch dieselbe Gewichtung wie Ausrüstungsboni (`dungeon_stat_weights.tres`).
7. Lebensraub und Abklingzeitreduktion sind nicht Teil des Bonus-Pools und werden durch dieses System nicht beeinflusst.
8. Am Lauf-/Kampfende wird ein währenddessen erreichter Meilenstein mit der Anzahl neuer Punkte angezeigt.
9. Das Reset-Verhalten folgt den Flags in `meta_progression_reset_config.tres`; mit den Default-Werten (beide `true`) überlebt der Fortschritt sowohl „Neustart“ als auch „Fortschritt zurücksetzen“.
10. Ein alter Spielstand ohne Meta-Progression-Daten lädt fehlerfrei mit `total_kill_count = 0` und leerem Bonus-Pool.
11. Jeder Zahlenwert aus diesem PRD ist in einer `.tres` im Inspector änderbar und wirkt ohne Codeänderung; die Meilenstein-Liste lässt sich beliebig erweitern.
12. Dev-Panel funktioniert nur im Debug-Build.
13. Projekt startet ohne Fehler/neue Warnungen, alle Tests laufen headless grün.

---

## 11. Umsetzungsreihenfolge

1. Code lesen (Abschnitt „Vor dem Start“), insbesondere wie Kills aktuell in Dungeon/Boss gezählt werden und wie `AccountStats`/Endwert-Berechnung/Dungeon-Gewichtung konkret implementiert sind
2. Resources: `MilestoneDef`, `MilestoneConfig`, `MetaBonusDef`, `MetaBonusPoolConfig`, `MetaProgressionResetConfig` mit Startwerten
3. `AccountKillTracker`, `MilestoneCalc`, `MetaBonusCalc` + Tests
4. Spielstand-Erweiterung (`total_kill_count`, `invested_points`) + Migration + Tests
5. Anbindung an Lauf-/Kampfende (Kill-Zuwachs buchen, Meilenstein-Hinweis auslösen)
6. Anbindung an Charakterwert-Berechnung inkl. Dungeon-Gewichtung + Tests
7. `MetaProgressionReset` mit den zwei Flags, Einhängen an die bestehenden Profil-Reset-Buttons
8. UI: Profil-Reiter „Meilensteine“, Lauf-/Kampfende-Hinweis
9. Dev-Panel, Performance-Pass, Akzeptanzkriterien durchgehen

---

## 12. Offene Punkte / später

- Endgültiges Verhalten von „Neustart“/„Fortschritt zurücksetzen“ im Profil ist noch nicht entschieden – sobald klar, ggf. nur die beiden Flags in `meta_progression_reset_config.tres` anpassen.
- Meilenstein-Liste über # 12 hinaus: aktuell nur als Muster beschrieben (×2,5 Kills, +1 Punkt alle 2 Stufen), nicht als feste Formel im Code. Bei Bedarf weitere Einträge ergänzen.
- Ob Boss-Kills (ggf. nur „1 Kill“ pro Sieg, je nach Klärung im „Vor dem Start“-Abschnitt) spürbar zum Gesamt-Kill-Zähler beitragen sollen oder ob das Gewicht zwischen Dungeon- und Boss-Kills angepasst werden muss – nach ersten Testläufen entscheiden.
- Möglich wäre später ein siebter/achter Bonus (z. B. Aufsammelradius, Startleben im Dungeon) – Pool ist durch `MetaBonusPoolConfig` beliebig erweiterbar.
