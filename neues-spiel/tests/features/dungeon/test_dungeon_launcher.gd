extends UiStateTestCase

# Neu: der Starter des Dungeons bis 8c. Er nimmt das Repository, das schon verdrahtet ist (hier die
# Fälschung aus `UiStateTestCase`, nie die echte Datei), lädt das Spiel und öffnet die Welt.

const LauncherScene = preload("res://src/features/dungeon/dungeon_launcher.tscn")


func after_each() -> void:
	get_tree().paused = false
	super.after_each()


func test_the_launcher_loads_the_game_and_opens_the_world() -> void:
	repository.load_outcome = LoadedSave.create(SaveData.create_new(game_content))
	var launcher := LauncherScene.instantiate() as DungeonLauncher

	add_child_autofree(launcher)

	assert_true(GameState.has_game())
	assert_eq(launcher.get_child_count(), 1)
	assert_true(launcher.get_child(0) is DungeonWorld)
	(launcher.get_child(0) as DungeonWorld).set_process(false)
