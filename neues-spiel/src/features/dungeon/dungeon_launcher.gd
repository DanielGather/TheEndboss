class_name DungeonLauncher
extends Node
## Startet einen Dungeon-Lauf ohne Hauptmenü, bis Phase 8c den Dungeon in die Navigation hängt (der
## Eintrag "Dungeon" der `FeatureRegistry` hat noch keine Szene). Lädt den Spielstand wie die
## Hauptszene (`LocalFileSaveRepository` unter `user://`, Beschluss 33) und öffnet die Welt; die
## Beute wird am Ende des Laufs in diesen Spielstand gebucht. Esc schließt das Fenster. Das Ergebnis
## steht bis zum Ergebnis-Bildschirm (8c) in der Konsole.
##
##   godot --path . res://src/features/dungeon/dungeon_launcher.tscn

## Die Szene des Laufs.
@export var world_scene: PackedScene


func _ready() -> void:
	if not SaveService.has_repository():
		SaveService.setup(LocalFileSaveRepository.new())
	GameState.start()
	if not GameState.has_game():
		push_error("%s: Kein Spielstand geladen, kein Dungeon." % GameState.load_failure.code)
		get_tree().quit(1)
		return
	var world := world_scene.instantiate() as DungeonWorld
	world.run_finished.connect(_on_run_finished)
	world.exit_requested.connect(get_tree().quit)
	add_child(world)


func _on_run_finished(result: DungeonRunResult) -> void:
	print(
		(
			"Dungeon-Lauf beendet: %s nach %.1f s, Level %d, %d Kills, %.1f Schaden, Beute %s"
			% [
				DungeonRun.Ending.keys()[result.ending],
				result.elapsed_seconds,
				result.level,
				result.kills,
				result.damage_dealt,
				result.loot,
			]
		)
	)
