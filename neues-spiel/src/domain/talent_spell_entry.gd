class_name TalentSpellEntry
extends RefCounted
## Ein Eintrag der Zauber-Leiste im Talente-Screen (PRD Talentbäume der Zauber 8): je
## Fertigkeits-Rune ein Zauber mit Kills und, falls er schon einen hat, seinem Talentbaum. Bekannt
## ist ein Zauber, dessen Fertigkeits-Rune der Spieler schon einmal hatte (gefunden oder in einem
## Stab), der Zauber der Start-Rune immer und einer mit Kills; die übrigen stehen verdeckt in der
## Leiste. Wer eine Rune wieder abgibt, behält ihren Eintrag: Seine Kills und Talente bleiben auch.
## Reine Funktionen (Regel 5).

## Schlüssel von Baum, Kills und Fertigkeits-Rune (`AbilityHit.source_ability_id`).
var ability_id: StringName = &""
## Name des Zaubers (wie seine Fertigkeits-Rune).
var display_name: String = ""
## Akzentfarbe des Zaubers (Regel 14, `SkillRuneDef.accent_color`).
var accent_color: Color = Color.WHITE
## Hatte der Spieler die Fertigkeits-Rune schon einmal?
var is_known: bool = false
## Der Talentbaum; `null`, solange der Zauber noch keinen hat (seine Talente folgen).
var tree: AbilityMasteryTreeDef = null
## Kills und Wahlen des Zaubers; ohne Eintrag 0 Kills.
var progress: AbilityMasteryProgress = null


## Je Fertigkeits-Rune ein Eintrag, in der Reihenfolge des Runen-Katalogs.
static func list_all(save_data: SaveData, game_content: GameContent) -> Array[TalentSpellEntry]:
	var entries: Array[TalentSpellEntry] = []
	if game_content.runes == null:
		return entries
	var owned_ids := _find_owned_rune_ids(save_data, game_content)
	for skill_rune in game_content.runes.skill_runes:
		var entry := TalentSpellEntry.new()
		entry.ability_id = DungeonAbility.get_source_id(skill_rune.ability_id)
		entry.display_name = skill_rune.display_name
		entry.accent_color = skill_rune.accent_color
		entry.tree = game_content.mastery.get_tree(entry.ability_id)
		entry.progress = save_data.ability_mastery.get(
			entry.ability_id, AbilityMasteryProgress.create_empty(entry.ability_id)
		)
		entry.is_known = owned_ids.has(skill_rune.id) or entry.progress.total_kills > 0
		entries.append(entry)
	return entries


## Die Zauber mit Talentbaum, deren Fertigkeits-Rune der Spieler nie hatte (unbekannt wie in der
## Leiste): Regeln-Fenster und Enzyklopädie verdecken ihre Bäume (PRD Talentbäume der Zauber 9).
static func list_hidden_tree_ids(
	save_data: SaveData, game_content: GameContent
) -> Array[StringName]:
	var hidden: Array[StringName] = []
	for entry in list_all(save_data, game_content):
		if entry.has_tree() and not entry.is_known:
			hidden.append(entry.ability_id)
	return hidden


## Hat der Zauber schon einen Talentbaum?
func has_tree() -> bool:
	return tree != null


## Die Nummer des nächsten Rangs (ab 1); 0 ohne Baum oder wenn alle Ränge frei sind.
func get_next_rank() -> int:
	if tree == null:
		return 0
	var unlocked := MasteryCalc.ranks_unlocked(progress, tree)
	return unlocked + 1 if unlocked < tree.ranks.size() else 0


## Die Kill-Schwelle des nächsten Rangs; 0 ohne Baum oder wenn alle Ränge frei sind.
func get_next_rank_kills() -> int:
	var next_rank := get_next_rank()
	return tree.ranks[next_rank - 1].required_kills if next_rank > 0 else 0


## Die Fertigkeits-Runen, die der Spieler schon hatte: gefunden (`found_item_ids`), in einem Stab
## (als Fertigkeit oder gebunden) oder die Start-Rune jedes Spielstands.
static func _find_owned_rune_ids(
	save_data: SaveData, game_content: GameContent
) -> Dictionary[StringName, bool]:
	var owned: Dictionary[StringName, bool] = {}
	if game_content.staff_config != null:
		owned[game_content.staff_config.starter_skill_rune_id] = true
	var staff_runes := save_data.meta_progression.staff_runes
	for instance_id in staff_runes.sets:
		owned[staff_runes.sets[instance_id].skill_rune_id] = true
		owned[staff_runes.sets[instance_id].bound_skill_rune_id] = true
	var found := save_data.meta_progression.found_item_ids
	for skill_rune in game_content.runes.skill_runes:
		if found.has(RuneItemDef.skill_item_id(skill_rune.id)):
			owned[skill_rune.id] = true
	return owned
