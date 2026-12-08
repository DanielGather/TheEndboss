class_name WaypointContext
extends RefCounted
## Was die Wegmarke außerhalb des Laufs wissen muss (PRD Karten, Builds und Entwicklungen 10):
## welche Optionen der Spieler freigeschaltet hat, welche Zauber seine übrigen Fertigkeits-Runen
## tragen (Zauberbund) und welche Meisterkarte seine gewählte Talent-Form hat (Krönung). Die Welt
## baut ihn aus dem Spielstand; die Regeln (`WaypointRoller`, `WaypointPacts`) lesen nur ihn.

## Die IDs der freigeschalteten Optionen (die ohne Meilenstein eingeschlossen).
var unlocked_ids: Dictionary[String, bool] = {}
## Die Start-Zauber der übrigen Fertigkeits-Runen (ohne den des Laufs), für den Zauberbund.
var bond_spell_ids: Array[DungeonAbility.Id] = []
## Die ID der Meisterkarte der gewählten Talent-Form; leer = keine Form gewählt (Krönung).
var crowning_option_id: String = ""
## Hat der Stab schon eine eigene Krit-Regel (Kalte Präzision, Alles auf Krit)? Dann kommt
## Kritischer Fokus nicht (`WaypointOption.needs_free_crit_rule`).
var has_crit_rule: bool = false


## Alle Optionen gelten als freigeschaltet (Dev-Schalter, Tests).
static func with_all_unlocked(options: Array[WaypointOption]) -> WaypointContext:
	var context := WaypointContext.new()
	for option in options:
		context.unlocked_ids[option.id] = true
	return context


func is_unlocked(option_id: String) -> bool:
	return unlocked_ids.has(option_id)
