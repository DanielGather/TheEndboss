class_name DungeonChoice
extends RefCounted
## Ein Dungeon in der Auswahl des Start-Bildschirms (PRD_Dungeon_Skalierung 14.1): der Dungeon, ob
## er frei ist, seine höchste geschaffte Stufe und, wenn er gesperrt ist, was fehlt. Die Welt baut
## die Liste aus dem Spielstand; der Bildschirm zeigt sie nur. Nach `create` nie verändert.

## Der Dungeon.
var dungeon: DungeonDef
## Ist er wählbar?
var is_unlocked: bool
## Die höchste geschaffte Stufe; 0 = noch keine.
var highest_cleared_tier: int
## Der Name des Dungeons, der freischaltet; leer, wenn der Dungeon frei ist.
var required_dungeon_name: String
## Die Stufe, die dort geschafft sein muss; 0, wenn der Dungeon frei ist.
var required_tier: int
## Die Namen der Modifikatoren des Dungeons.
var modifier_labels: Array[String]


static func create(
	choice_dungeon: DungeonDef,
	progress: Dictionary[String, DungeonProgressEntry],
	all_dungeons: Array[DungeonDef],
	dungeon_modifiers: Array[DungeonModifierDef] = []
) -> DungeonChoice:
	var choice := DungeonChoice.new()
	choice.dungeon = choice_dungeon
	choice.is_unlocked = DungeonProgress.is_dungeon_unlocked(progress, choice_dungeon)
	choice.highest_cleared_tier = (
		DungeonProgress.get_entry(progress, choice_dungeon).highest_cleared_tier
	)
	for modifier in dungeon_modifiers:
		choice.modifier_labels.append(modifier.label)
	var requirement := choice_dungeon.unlock_requirement
	if requirement != null and not choice.is_unlocked:
		choice.required_tier = requirement.tier
		choice.required_dungeon_name = requirement.dungeon_id
		for other_dungeon in all_dungeons:
			if other_dungeon.id == requirement.dungeon_id:
				choice.required_dungeon_name = other_dungeon.display_name
	return choice
