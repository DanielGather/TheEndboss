class_name MilestoneStats
extends RefCounted
## Die Zähler der Meilensteine (PRD Karten, Builds und Entwicklungen 10.5, seit Schema 39), über
## alle Läufe (in `AccountStats`) oder in einem Lauf (für die Buchung): Kills an geschockten und
## eingefrorenen Gegnern, kritische Treffer, gewählte Wegmarken-Optionen, beendete Läufe je
## Start-Zauber und beendete Läufe, in denen eine Option auf ihrer Maximalstufe stand. Die
## Freischaltung der Wegmarken-Optionen (`UnlockConditionDef`) liest sie. Nach `create` nie
## verändert; die Zähler sind nie negativ.

## Kills an Gegnern, die beim Tod geschockt waren.
var shocked_kills: int
## Kills an Gegnern, die beim Tod eingefroren waren.
var frozen_kills: int
## Kritische Treffer.
var crit_hits: int
## Je Wegmarken-Option (ID), wie oft sie gewählt wurde.
var waypoint_picks: Dictionary[String, int]
## Je Start-Zauber (Quellen-ID, `DungeonAbility.get_source_id`), wie viele Läufe mit ihm endeten.
var start_spell_runs: Dictionary[String, int]
## Je Option (ID), wie viele Läufe mit ihr auf der Maximalstufe endeten.
var maxed_option_runs: Dictionary[String, int]


static func create(
	shocked: int = 0,
	frozen: int = 0,
	crits: int = 0,
	picks: Dictionary[String, int] = {},
	spell_runs: Dictionary[String, int] = {},
	maxed_runs: Dictionary[String, int] = {}
) -> MilestoneStats:
	assert(shocked >= 0 and frozen >= 0 and crits >= 0, "Nie negativ.")
	var stats := MilestoneStats.new()
	stats.shocked_kills = shocked
	stats.frozen_kills = frozen
	stats.crit_hits = crits
	stats.waypoint_picks = picks.duplicate()
	stats.start_spell_runs = spell_runs.duplicate()
	stats.maxed_option_runs = maxed_runs.duplicate()
	return stats


## Diese Zähler plus die eines Laufs.
func added(run: MilestoneStats) -> MilestoneStats:
	return create(
		shocked_kills + run.shocked_kills,
		frozen_kills + run.frozen_kills,
		crit_hits + run.crit_hits,
		_summed(waypoint_picks, run.waypoint_picks),
		_summed(start_spell_runs, run.start_spell_runs),
		_summed(maxed_option_runs, run.maxed_option_runs)
	)


## Mit wie vielen verschiedenen Start-Zaubern ein Lauf endete.
func count_start_spells() -> int:
	return start_spell_runs.size()


static func _summed(
	totals: Dictionary[String, int], run: Dictionary[String, int]
) -> Dictionary[String, int]:
	var summed := totals.duplicate()
	for key in run:
		summed[key] = summed.get(key, 0) + run[key]
	return summed
