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
## Der Dungeon der Welt im Test mit seinen Wellen (vor `build_world` änderbar).
var dungeon: DungeonDef
## Die Dev-Schalter der Welt im Test (vor `build_world` änderbar).
var dev_config: DungeonDevConfig
## Der Schatz-Goblin der Welt im Test: eine Kopie des echten, standardmäßig aus, damit lange Tests
## keinen zufälligen Goblin bekommen (vor `build_world` änderbar).
var treasure_goblin: TreasureGoblinConfig
## Die Truhen der Welt im Test: eine tiefe Kopie der echten (vor `build_world` änderbar). Ohne
## Truhen-Tabellen im Dungeon fallen ohnehin keine.
var chests: ChestConfig


func before_each() -> void:
	super.before_each()
	start_game_with(SaveData.create_new(game_content))
	config = DungeonConfigFixture.build_config()
	dungeon = DungeonConfigFixture.build_dungeon()
	dev_config = DungeonDevConfig.new()
	treasure_goblin = game_content.dungeon.treasure_goblin.duplicate() as TreasureGoblinConfig
	treasure_goblin.enabled = false
	chests = game_content.dungeon.chests.duplicate(true) as ChestConfig


func after_each() -> void:
	for action in MOVE_ACTIONS:
		Input.action_release(action)
	get_tree().paused = false
	super.after_each()


## Eine Welt mit den Inhalten dieses Tests. `is_debug_build` false = wie im Release-Build;
## `starts_run` false = sie bleibt beim Start-Bildschirm (Phase "bereit").
func build_world(is_debug_build: bool = true, starts_run: bool = true) -> DungeonWorld:
	var world := DungeonWorldScene.instantiate() as DungeonWorld
	world.content_override = build_content()
	world.is_debug_build = is_debug_build
	world.rng_override = seeded(4)
	add_child_autofree(world)
	world.set_process(false)
	if starts_run:
		world.start_run()
	return world


## Die echten Gegner und Fähigkeiten mit der Config und den Dev-Schaltern dieses Tests.
func build_content() -> DungeonContent:
	var real := game_content.dungeon
	var content := DungeonContent.new()
	content.dungeon_config = config
	content.dungeons = [dungeon] as Array[DungeonDef]
	content.scaling = real.scaling
	content.director = real.director
	content.elite = real.elite
	content.affixes = real.affixes
	content.power = real.power
	content.modifiers = real.modifiers
	content.overtime = real.overtime
	content.balancing_ui = real.balancing_ui
	content.recommended_power = real.recommended_power
	content.abilities = real.abilities
	content.upgrade_pool = real.upgrade_pool
	content.stat_weights = real.stat_weights
	content.lifesteal_rules = real.lifesteal_rules
	content.status_effects = real.status_effects
	content.drop_display = real.drop_display
	content.info_ui = real.info_ui
	content.pity_rules = real.pity_rules
	content.treasure_goblin = treasure_goblin
	content.chests = chests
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
	dungeon.scripted_waves = [wave] as Array[DungeonWaveDef]
	(dungeon.end_condition as DefeatAllEnemiesEndCondition).last_wave_ends_at_sec = 1060.0


## Spawnt einen echten Gegner dieser ID an dieser Stelle (schon in der Welt).
func spawn_enemy(world: DungeonWorld, enemy_id: String, position: Vector2) -> DungeonEnemy:
	var enemy := world.get_horde().spawn(
		game_content.dungeon.get_enemy(enemy_id), position, seeded(9)
	)
	enemy.has_entered_world = true
	return enemy


## Aufgeben wie der Spieler: Pause (Esc), dann "Aufgeben" im Menü.
func give_up(world: DungeonWorld) -> void:
	world.pause()
	world.forfeit()


## Esc als Ereignis (die Welt bekommt es über `_unhandled_input`).
func escape() -> InputEventAction:
	var escape_event := InputEventAction.new()
	escape_event.action = &"ui_cancel"
	escape_event.pressed = true
	return escape_event


## Bringt die Figur um: fast kein Leben mehr, ein zäher Skelett-Nahkämpfer auf ihr; spielt Frames,
## bis der Lauf nicht mehr läuft (höchstens 60).
func kill_the_player(world: DungeonWorld) -> void:
	world.get_player_vitals().take_damage(world.get_player_vitals().max_hp - 1.0)
	var skeleton := spawn_enemy(world, "skeleton_melee", world.get_player().position)
	skeleton.hp = 1000000.0
	for frame in 60:
		world.run_frame(FRAME_S)
		if world.get_run().get_phase() != DungeonRun.Phase.RUNNING:
			return


## Spielt die Wartezeit nach dem Tod in Frames zu 100 ms ab (ein Frame ist auf
## `max_frame_delta_ms` gedeckelt), bis auf den letzten, wenn `all_but_last`.
func wait_for_the_death(world: DungeonWorld, all_but_last: bool = false) -> void:
	var frames := roundi(world.get_player().config.death_result_delay_ms / 100.0)
	for frame in frames - (1 if all_but_last else 0):
		world.run_frame(0.1)


## Die Wellen schicken niemanden (vor `build_world`): Der Lauf endet mit dem Ende der Wellen als
## Sieg.
func no_enemies_in_the_waves() -> void:
	for wave in dungeon.scripted_waves:
		wave.spawns[0].count = 0


## Spielt einen Lauf ohne Gegner (`no_enemies_in_the_waves`) bis zum Sieg nach 60 s.
func win_the_run(world: DungeonWorld) -> void:
	for second in 60:
		world.run_frame(1.0)


## Die Endwerte des geladenen Spiels.
func final_stats() -> FinalStats:
	return GameState.get_final_stats()
