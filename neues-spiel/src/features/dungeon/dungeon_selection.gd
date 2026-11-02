class_name DungeonSelection
extends RefCounted
## Welcher Dungeon auf welcher Stufe zur Wahl steht (PRD_Dungeon_Skalierung 14.1): die Auswahl beim
## Öffnen der Welt, die Begrenzung der Stufe auf die freien und die Karten der Dungeons. Reine
## Funktionen (Regel 5) über Inhalte und Spielstand-Fortschritt; die Welt führt aus.

## Der gewählte Dungeon.
var dungeon: DungeonDef
## Die gewählte Stufe (1-basiert), schon auf die freien Stufen begrenzt.
var tier: int


## Die Auswahl am Anfang: der vorgemerkte Dungeon (`wanted_dungeon_id`, leer = keiner) auf seiner
## vorgemerkten Stufe, wenn er frei ist; sonst der erste freie Dungeon auf der Stufe, die zuletzt
## dort gewählt war. Die Stufe ist auf die wählbaren begrenzt.
static func pick_initial(
	content: DungeonContent,
	config: DungeonConfig,
	progress: Dictionary[String, DungeonProgressEntry],
	wanted_dungeon_id: String,
	wanted_tier: int
) -> DungeonSelection:
	var selection := DungeonSelection.new()
	var dungeon := content.get_dungeon(wanted_dungeon_id)
	var tier := wanted_tier
	if dungeon == null or not DungeonProgress.is_dungeon_unlocked(progress, dungeon):
		dungeon = _find_first_unlocked(content, progress)
		tier = DungeonProgress.get_entry(progress, dungeon).last_selected_tier
	selection.dungeon = dungeon
	selection.tier = clamp_tier(config, progress, dungeon, tier)
	return selection


## Die Stufe, begrenzt auf die Stufen des Dungeons, die wählbar sind.
static func clamp_tier(
	config: DungeonConfig,
	progress: Dictionary[String, DungeonProgressEntry],
	dungeon: DungeonDef,
	tier: int
) -> int:
	var highest := DungeonProgress.get_highest_unlocked_tier(progress, dungeon, config)
	return clampi(tier, dungeon.min_tier, maxi(highest, dungeon.min_tier))


## Die Karten aller Dungeons nach `sort_order`, mit Freischaltung, Fortschritt und Modifikatoren.
static func build_choices(
	content: DungeonContent, progress: Dictionary[String, DungeonProgressEntry]
) -> Array[DungeonChoice]:
	var choices: Array[DungeonChoice] = []
	for dungeon in content.get_dungeons_sorted():
		choices.append(
			DungeonChoice.create(
				dungeon, progress, content.dungeons, content.find_modifiers(dungeon.modifiers)
			)
		)
	return choices


static func _find_first_unlocked(
	content: DungeonContent, progress: Dictionary[String, DungeonProgressEntry]
) -> DungeonDef:
	for dungeon in content.get_dungeons_sorted():
		if DungeonProgress.is_dungeon_unlocked(progress, dungeon):
			return dungeon
	return content.get_first_dungeon()
