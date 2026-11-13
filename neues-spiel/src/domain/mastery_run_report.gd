class_name MasteryRunReport
extends RefCounted
## Was ein Lauf oder Kampf zum Talentbaum einer Fähigkeit beigetragen hat (PRD Feuerball-Talentbaum
## 8.1), für den Ergebnis-Bildschirm: neue Kills, der neue Gesamtstand und der höchste Rang, der
## dabei frei wurde. Nach `create` nie verändert.

## Name der Fähigkeit (aus dem Baum), z. B. "Feuerball".
var ability_name: String
## Kills der Fähigkeit in diesem Lauf oder Kampf.
var kills_gained: int
## Kills der Fähigkeit insgesamt, nach dem Lauf.
var total_kills: int
## Der höchste Rang (1-basiert), der in diesem Lauf frei wurde; 0 = keiner.
var new_rank: int


## Der Bericht aus den Kills vor und nach dem Buchen.
static func create(
	tree: AbilityMasteryTreeDef, kills_before: int, kills_after: int
) -> MasteryRunReport:
	var report := MasteryRunReport.new()
	report.ability_name = tree.display_name
	report.kills_gained = kills_after - kills_before
	report.total_kills = kills_after
	var ranks_before := MasteryCalc.ranks_unlocked(
		AbilityMasteryProgress.create(tree.ability_id, kills_before), tree
	)
	var ranks_after := MasteryCalc.ranks_unlocked(
		AbilityMasteryProgress.create(tree.ability_id, kills_after), tree
	)
	report.new_rank = ranks_after if ranks_after > ranks_before else 0
	return report


## Wurde in diesem Lauf ein Rang frei?
func has_new_rank() -> bool:
	return new_rank > 0
