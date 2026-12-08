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
## Längste Laufzeit eines Dungeon-Laufs in Millisekunden; 0, solange es keinen Lauf gab. Sinkt nie.
var dungeon_best_survival_ms: int
## Meiste Kills in einem Dungeon-Lauf. Sinkt nie.
var dungeon_best_kills: int
## Aktive Spielzeit in Boss-Arena und Dungeon in Millisekunden (nicht im Menü, nicht in der Pause).
## Nie negativ.
var play_time_ms: int
## Gebuchte Dungeon-Läufe (seit Schema 18; für „der erste Schatz-Goblin im n-ten Lauf“). Nie
## negativ.
var dungeon_run_count: int = 0
## Die Schatz-Goblins über alle Läufe (seit Schema 18).
var treasure_goblins: TreasureGoblinStats = TreasureGoblinStats.create()
## Die Zähler der Meilensteine für die Wegmarken (seit Schema 39).
var milestones: MilestoneStats = MilestoneStats.create()


static func create(
	crafted_count: int,
	damage_dealt: float,
	kill_count: int,
	best_survival_ms: int,
	best_kills: int,
	active_play_time_ms: int,
	run_count: int = 0,
	goblin_stats: TreasureGoblinStats = null,
	milestone_stats: MilestoneStats = null
) -> AccountStats:
	assert(crafted_count >= 0, "Der Fertigungszähler ist nie negativ: %d" % crafted_count)
	assert(damage_dealt >= 0.0, "Der Gesamtschaden ist nie negativ: %f" % damage_dealt)
	assert(kill_count >= 0, "Der Kill-Zähler ist nie negativ: %d" % kill_count)
	assert(best_survival_ms >= 0, "Die beste Laufzeit ist nie negativ: %d" % best_survival_ms)
	assert(best_kills >= 0, "Die besten Kills sind nie negativ: %d" % best_kills)
	assert(active_play_time_ms >= 0, "Die Spielzeit ist nie negativ: %d" % active_play_time_ms)
	assert(run_count >= 0, "Die Zahl der Läufe ist nie negativ: %d" % run_count)
	var stats := AccountStats.new()
	stats.equipment_crafted_count = crafted_count
	stats.total_damage_dealt = damage_dealt
	stats.dungeon_kill_count = kill_count
	stats.dungeon_best_survival_ms = best_survival_ms
	stats.dungeon_best_kills = best_kills
	stats.play_time_ms = active_play_time_ms
	stats.dungeon_run_count = run_count
	stats.treasure_goblins = goblin_stats if goblin_stats != null else TreasureGoblinStats.create()
	stats.milestones = milestone_stats if milestone_stats != null else MilestoneStats.create()
	return stats


## Ein neuer Charakter: jeder Zähler steht auf null.
static func create_empty() -> AccountStats:
	return create(0, 0.0, 0, 0, 0, 0)


## Schreibt den Beitrag eines Dungeon-Laufs oder Boss-Kampfs gut. Die Bestwerte übernehmen nur
## Erhöhungen, die Spielzeit wird addiert. Der Fertigungszähler bleibt.
static func add_combat_run_totals(stats: AccountStats, run_totals: CombatRunTotals) -> AccountStats:
	return create(
		stats.equipment_crafted_count,
		stats.total_damage_dealt + run_totals.damage_dealt,
		stats.dungeon_kill_count + run_totals.dungeon_kills,
		maxi(stats.dungeon_best_survival_ms, run_totals.dungeon_survival_ms),
		maxi(stats.dungeon_best_kills, run_totals.dungeon_kills),
		stats.play_time_ms + run_totals.active_time_ms,
		stats.dungeon_run_count,
		stats.treasure_goblins,
		stats.milestones
	)


## Zählt ein gefertigtes Ausrüstungsstück dazu. Alle anderen Zähler bleiben.
static func add_crafted_equipment(stats: AccountStats) -> AccountStats:
	return create(
		stats.equipment_crafted_count + 1,
		stats.total_damage_dealt,
		stats.dungeon_kill_count,
		stats.dungeon_best_survival_ms,
		stats.dungeon_best_kills,
		stats.play_time_ms,
		stats.dungeon_run_count,
		stats.treasure_goblins,
		stats.milestones
	)


## Zählt einen gebuchten Dungeon-Lauf, seine Schatz-Goblins und seine Meilenstein-Zähler dazu.
## Alle anderen Zähler bleiben.
static func add_dungeon_run(
	stats: AccountStats, run_goblins: TreasureGoblinStats, run_milestones: MilestoneStats = null
) -> AccountStats:
	return create(
		stats.equipment_crafted_count,
		stats.total_damage_dealt,
		stats.dungeon_kill_count,
		stats.dungeon_best_survival_ms,
		stats.dungeon_best_kills,
		stats.play_time_ms,
		stats.dungeon_run_count + 1,
		stats.treasure_goblins.added(run_goblins),
		stats.milestones.added(
			run_milestones if run_milestones != null else MilestoneStats.create()
		)
	)
