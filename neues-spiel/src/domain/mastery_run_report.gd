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


## Die Kills jedes Baums im Pool aus dem Fortschritt im Spielstand (0 ohne Eintrag), zum Merken vor
## dem Buchen.
static func kills_by_tree(
	pool: MasteryPoolConfig, mastery: Dictionary[StringName, AbilityMasteryProgress]
) -> Dictionary[StringName, int]:
	var kills: Dictionary[StringName, int] = {}
	for tree in pool.trees:
		var progress: AbilityMasteryProgress = mastery.get(tree.ability_id, null)
		kills[tree.ability_id] = progress.total_kills if progress != null else 0
	return kills


## Je weiterem Zauber mit Baum (nicht `skip_id`, der Start-Zauber hat seinen eigenen Bericht), der
## im Lauf Kills bekam, ein Bericht (PRD Talentbäume der Zauber 8: neuer Rang je Zauber); in der
## Reihenfolge des Pools.
static func list_others(
	pool: MasteryPoolConfig,
	kills_before: Dictionary[StringName, int],
	kills_after: Dictionary[StringName, int],
	skip_id: StringName
) -> Array[MasteryRunReport]:
	var reports: Array[MasteryRunReport] = []
	for tree in pool.trees:
		var before: int = kills_before.get(tree.ability_id, 0)
		var after: int = kills_after.get(tree.ability_id, 0)
		if tree.ability_id == skip_id or after <= before:
			continue
		reports.append(create(tree, before, after))
	return reports


## Wurde in diesem Lauf ein Rang frei?
func has_new_rank() -> bool:
	return new_rank > 0
