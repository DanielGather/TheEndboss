class_name DungeonWorldTestCase
extends UiStateTestCase
## Gemeinsame Hilfen der Tests der Dungeon-Welt: ein geladenes Spiel (neuer Charakter, Fälschung
## des Repositorys: kein Test berührt den echten Spielstand), eine Welt mit eigenen Dungeon-Inhalten
## (die echten Gegner und Fähigkeiten, aber eine kleine Config aus `DungeonConfigFixture`: zwei
## Wellen bis 60 s mit je 5 Skeletten alle 500 ms, Ende "alle besiegt" ab 60 s), einem Generator
## mit festem Seed und ohne eigenes `_process` (die Tests spielen Frames selbst ab). Die Zahlen der
## Figur kommen aus den Endwerten des Spiels; Erwartungen rechnen deshalb mit ihnen, nicht mit
## festen Zahlen (die Basiswerte der `character_config.tres` dürfen sich ändern).

const DungeonWorldScene = preload("res://src/features/dungeon/dungeon_world.tscn")
const FRAME_S: float = 0.016
const MOVE_ACTIONS: Array[StringName] = [&"move_up", &"move_down", &"move_left", &"move_right"]

## Die Config der Welt im Test (vor `build_world` änderbar).
var config: DungeonConfig
## Die Dev-Schalter der Welt im Test (vor `build_world` änderbar).
var dev_config: DungeonDevConfig


func before_each() -> void:
	super.before_each()
	start_game_with(SaveData.create_new(game_content))
	config = DungeonConfigFixture.build_config()
	dev_config = DungeonDevConfig.new()


func after_each() -> void:
	for action in MOVE_ACTIONS:
		Input.action_release(action)
	get_tree().paused = false
	super.after_each()


## Eine Welt mit den Inhalten dieses Tests. `is_debug_build` false = wie im Release-Build.
func build_world(is_debug_build: bool = true) -> DungeonWorld:
	var world := DungeonWorldScene.instantiate() as DungeonWorld
	world.content_override = build_content()
	world.is_debug_build = is_debug_build
	world.rng_override = seeded(4)
	add_child_autofree(world)
	world.set_process(false)
	return world


## Die echten Gegner und Fähigkeiten mit der Config und den Dev-Schaltern dieses Tests.
func build_content() -> DungeonContent:
	var real := game_content.dungeon
	var content := DungeonContent.new()
	content.dungeon_config = config
	content.abilities = real.abilities
	content.enemies = real.enemies
	content.dev_config = dev_config
	return content


func seeded(seed_value: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng


## Spielt `count` Frames zu je 16 ms.
func play_frames(world: DungeonWorld, count: int) -> void:
	for frame in count:
		world.run_frame(FRAME_S)


## Ein Lauf ohne Wellen: Nur, was der Test selbst spawnt, ist da (Ende erst nach 60 s).
func without_waves() -> void:
	var wave := DungeonConfigFixture.build_wave(1000.0, 1060.0)
	config.waves = [wave] as Array[DungeonWaveDef]
	(config.end_condition as DefeatAllEnemiesEndCondition).last_wave_ends_at_sec = 1060.0


## Spawnt einen echten Gegner dieser ID an dieser Stelle (schon in der Welt).
func spawn_enemy(world: DungeonWorld, enemy_id: String, position: Vector2) -> DungeonEnemy:
	var enemy := world.get_horde().spawn(
		game_content.dungeon.get_enemy(enemy_id), position, seeded(9)
	)
	enemy.has_entered_world = true
	return enemy


## Die Endwerte des geladenen Spiels.
func final_stats() -> FinalStats:
	return GameState.get_final_stats()
