class_name AccountStats
extends RefCounted
## Die All-Time-Zähler des Charakters (CharacterSaveAccountStats in characterSave.ts, Regeln in
## accountStats.ts): wie viele Ausrüstungsstücke gefertigt wurden, wie viel Schaden verursacht und
## wie viele Dungeon-Gegner besiegt wurden. Kein Zustand, keine Persistenz: `GameState` wendet das
## Ergebnis an und der `SaveService` sichert es.
##
## Wie die anderen Wertobjekte wird ein `AccountStats` nach `create` nie verändert; jede Änderung
## gibt ein neues Objekt zurück. Die Zähler sinken nie. Der Zähler `equipment_crafted_count` ist
## auch die Quelle der Instanz-IDs gefertigter Stücke (`crafted-<Zähler>`): weil er nie sinkt,
## sind die IDs eindeutig.

## Gefertigte Ausrüstungsstücke (Schmiede). Nie negativ.
var equipment_crafted_count: int
## Verursachter Gesamtschaden aus Dungeon-Läufen und Boss-Kämpfen. Nie negativ.
var total_damage_dealt: float
## Besiegte Dungeon-Gegner. Nie negativ.
var dungeon_kill_count: int


static func create(crafted_count: int, damage_dealt: float, kill_count: int) -> AccountStats:
	assert(crafted_count >= 0, "Der Fertigungszähler ist nie negativ: %d" % crafted_count)
	assert(damage_dealt >= 0.0, "Der Gesamtschaden ist nie negativ: %f" % damage_dealt)
	assert(kill_count >= 0, "Der Kill-Zähler ist nie negativ: %d" % kill_count)
	var stats := AccountStats.new()
	stats.equipment_crafted_count = crafted_count
	stats.total_damage_dealt = damage_dealt
	stats.dungeon_kill_count = kill_count
	return stats


## Ein neuer Charakter: jeder Zähler steht auf null.
static func create_empty() -> AccountStats:
	return create(0, 0.0, 0)


## Schreibt den Beitrag eines Dungeon-Laufs oder Boss-Kampfs gut. Der Fertigungszähler bleibt.
static func add_combat_run_totals(stats: AccountStats, run_totals: CombatRunTotals) -> AccountStats:
	return create(
		stats.equipment_crafted_count,
		stats.total_damage_dealt + run_totals.damage_dealt,
		stats.dungeon_kill_count + run_totals.dungeon_kills
	)


## Zählt ein gefertigtes Ausrüstungsstück dazu. Die Kampf-Zähler bleiben.
static func add_crafted_equipment(stats: AccountStats) -> AccountStats:
	return create(
		stats.equipment_crafted_count + 1, stats.total_damage_dealt, stats.dungeon_kill_count
	)
