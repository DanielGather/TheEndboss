class_name MasteryCalc
extends RefCounted
## Was aus dem Fortschritt einer Fähigkeit in ihrem Talentbaum folgt (PRD Feuerball-Talentbaum 4.4,
## 7): freigeschaltete Ränge, die gewählten Knoten, ihre Effekte und ob eine Wahl erlaubt ist.
## Reine Funktionen ohne Szene (Regel 5); `GameState` wendet an und speichert.
##
## Ein Rang ist frei, sobald die Kills seine Schwelle erreichen; er wirkt erst mit einer Wahl, außer
## er hat nur eine Option. Eine Wahl, die nicht (mehr) zum Baum passt (Index außerhalb, nachdem die
## Config geändert wurde), wirkt nicht und stört nicht: Der Spieler wählt neu.

## Wie ein Knoten im Talente-Screen aussieht (PRD 8.2).
enum NodeState {
	## Sein Rang ist noch nicht frei.
	LOCKED,
	## Sein Rang ist frei, aber noch nichts gewählt: wählbar.
	AVAILABLE,
	## Er ist gewählt (oder die einzige Option eines freien Rangs).
	CHOSEN,
	## Eine andere Option seines Rangs ist gewählt.
	ALTERNATIVE,
}


## Wie viele Ränge die Kills freischalten (0 unterhalb der ersten Schwelle). Die Schwellen steigen
## (`AbilityMasteryTreeDef.validate`), also zählt die erste nicht erreichte.
static func ranks_unlocked(progress: AbilityMasteryProgress, tree: AbilityMasteryTreeDef) -> int:
	var unlocked := 0
	for rank in tree.ranks:
		if progress.total_kills < rank.required_kills:
			break
		unlocked += 1
	return unlocked


## Der gewählte Knoten dieses Rangs, oder `null`: Rang gesperrt, nichts gewählt oder Wahl ungültig.
## Ein freier Rang mit nur einer Option hat sie gewählt.
static func get_chosen_node(
	progress: AbilityMasteryProgress, tree: AbilityMasteryTreeDef, rank_index: int
) -> MasteryNodeDef:
	if rank_index < 0 or rank_index >= ranks_unlocked(progress, tree):
		return null
	var rank := tree.ranks[rank_index]
	if rank.is_auto_chosen():
		return rank.options[0]
	var option_index := progress.get_chosen_option_index(rank_index)
	if option_index < 0 or option_index >= rank.options.size():
		return null
	return rank.options[option_index]


## Die IDs aller gewählten Knoten dieses Baums, Rang für Rang (gesperrte und ungewählte Ränge
## fehlen).
static func chosen_node_ids(
	progress: AbilityMasteryProgress, tree: AbilityMasteryTreeDef
) -> Array[StringName]:
	var node_ids: Array[StringName] = []
	for rank_index in tree.ranks.size():
		var chosen_node := get_chosen_node(progress, tree, rank_index)
		if chosen_node != null:
			node_ids.append(chosen_node.id)
	return node_ids


## Der Zustand der Option `option_index` des Rangs `rank_index`.
static func get_node_state(
	progress: AbilityMasteryProgress,
	tree: AbilityMasteryTreeDef,
	rank_index: int,
	option_index: int
) -> NodeState:
	if rank_index >= ranks_unlocked(progress, tree):
		return NodeState.LOCKED
	var chosen_node := get_chosen_node(progress, tree, rank_index)
	if chosen_node == null:
		return NodeState.AVAILABLE
	if chosen_node == tree.ranks[rank_index].options[option_index]:
		return NodeState.CHOSEN
	return NodeState.ALTERNATIVE


## Wie viele Kills bis zum nächsten Rang fehlen; 0, wenn alle frei sind.
static func kills_to_next_rank(
	progress: AbilityMasteryProgress, tree: AbilityMasteryTreeDef
) -> int:
	var next_rank_index := ranks_unlocked(progress, tree)
	if next_rank_index >= tree.ranks.size():
		return 0
	return tree.ranks[next_rank_index].required_kills - progress.total_kills


## Wie weit der Weg vom letzten zum nächsten Rang gegangen ist (0 bis 1), für den Balken; vor dem
## ersten Rang ab 0 Kills gerechnet, nach dem letzten 1.
static func get_fraction_to_next_rank(
	progress: AbilityMasteryProgress, tree: AbilityMasteryTreeDef
) -> float:
	var next_rank_index := ranks_unlocked(progress, tree)
	if next_rank_index >= tree.ranks.size():
		return 1.0
	var start_kills := 0 if next_rank_index == 0 else tree.ranks[next_rank_index - 1].required_kills
	var span := tree.ranks[next_rank_index].required_kills - start_kills
	return float(progress.total_kills - start_kills) / float(span)


## Die gewählten Knoten, von Rang 1 aufwärts (Ränge ohne Wahl fehlen).
static func chosen_nodes(
	progress: AbilityMasteryProgress, tree: AbilityMasteryTreeDef
) -> Array[MasteryNodeDef]:
	var nodes: Array[MasteryNodeDef] = []
	for rank_index in tree.ranks.size():
		var node := get_chosen_node(progress, tree, rank_index)
		if node != null:
			nodes.append(node)
	return nodes


## Die Effekte aller gewählten Knoten, von Rang 1 aufwärts. Sie wirken vor den Upgrades des Laufs.
static func active_effects(
	progress: AbilityMasteryProgress, tree: AbilityMasteryTreeDef
) -> Array[AbilityUpgradeEffect]:
	var effects: Array[AbilityUpgradeEffect] = []
	for node in chosen_nodes(progress, tree):
		effects.append_array(node.effects)
	return effects


## Darf diese Option gewählt werden? Nur auf einem freien Rang und nur eine Option, die es gibt.
## Umskillen ist dasselbe und kostet nichts.
static func check_choice(
	progress: AbilityMasteryProgress,
	tree: AbilityMasteryTreeDef,
	rank_index: int,
	option_index: int
) -> Outcome:
	var is_known := (
		rank_index >= 0
		and rank_index < tree.ranks.size()
		and option_index >= 0
		and option_index < tree.ranks[rank_index].options.size()
	)
	if not is_known:
		return Outcome.failure(
			ErrorCodes.MASTERY_UNKNOWN_OPTION,
			(
				"Diese Option gibt es im Talentbaum nicht (Rang %d, Option %d)."
				% [rank_index + 1, option_index + 1]
			)
		)
	if rank_index >= ranks_unlocked(progress, tree):
		return Outcome.failure(
			ErrorCodes.MASTERY_RANK_LOCKED,
			(
				"Rang %d ist erst ab %d Kills frei."
				% [rank_index + 1, tree.ranks[rank_index].required_kills]
			)
		)
	return Outcome.success()


## Schreibt die Kills eines Laufs oder Kampfs gut (`kills_by_ability`). Eine Fähigkeit ohne Eintrag
## beginnt bei 0, auch ohne eigenen Baum (ein späterer Baum hat dann ihre Geschichte); 0 Kills legen
## nichts an. Die übergebene Map bleibt unverändert.
static func add_kills(
	mastery: Dictionary[StringName, AbilityMasteryProgress],
	kills_by_ability: Dictionary[StringName, int]
) -> Dictionary[StringName, AbilityMasteryProgress]:
	var updated := mastery.duplicate()
	for ability_id in kills_by_ability:
		var kills := kills_by_ability[ability_id]
		if kills <= 0:
			continue
		var progress: AbilityMasteryProgress = updated.get(
			ability_id, AbilityMasteryProgress.create_empty(ability_id)
		)
		updated[ability_id] = progress.with_added_kills(kills)
	return updated
