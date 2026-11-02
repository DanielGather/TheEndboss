class_name LoadedDungeonProgress
extends Outcome
## Erfolg beim Lesen des Dungeon-Fortschritts (`DungeonProgressRepository.load_progress`): der
## Fortschritt je Dungeon. Ein Fehlschlag ist ein einfaches `Outcome.failure()`.

## Der gelesene Fortschritt (`dungeon_id` -> Eintrag).
var progress: Dictionary[String, DungeonProgressEntry]


func _init() -> void:
	super(true, "", "")


static func create(
	loaded_progress: Dictionary[String, DungeonProgressEntry]
) -> LoadedDungeonProgress:
	var loaded := LoadedDungeonProgress.new()
	loaded.progress = loaded_progress
	return loaded
