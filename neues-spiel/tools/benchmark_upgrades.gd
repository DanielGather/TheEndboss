extends SceneTree
## Misst die Kosten des Upgrade-Systems im Lauf (PRD Fähigkeiten-Upgrades 17.30): Feuersturm und
## Funken mit vielen Gegnern, die Werte des Feuersturms (rechnet die Welt jedes Bild), die Ziehung
## der Karten und der Bau der Info-Box. Aufruf:
## `godot --headless --path . -s tools/benchmark_upgrades.gd`. Gemessen wird die Rechenzeit je
## Aufruf in Mikrosekunden, ohne Darstellung.

const ENEMY_COUNT: int = 150
const REPEATS: int = 2000


func _init() -> void:
	await process_frame
	var game_content: GameContent = load("res://src/config/game_content.tres")
	var abilities := game_content.dungeon.abilities
	var enemies := _build_enemies()
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	var character := AbilityCharacterStats.from_final_stats(
		CharacterStats.compute_final_stats([], {}, game_content), game_content.character_config
	)
	var stage_effects := _stage_effects(abilities)
	var stats := FirestormStats.compute(
		abilities.firestorm, abilities, character, stage_effects[0], stage_effects[1], []
	)

	var storm := FirestormAbility.new()
	_report(
		"FirestormAbility.advance (150 Gegner)",
		func() -> void: storm.advance(16.0, Vector2.ZERO, stats, enemies, rng)
	)
	var sparks := SparkField.new()
	var params := SparkSoulsParams.new()
	var damage := FireballCombatStats.create(10.0, 0.1, 2.0, 0.0)
	_report(
		"SparkField.spawn + advance (40 Funken, 150 Gegner)",
		func() -> void:
			sparks.spawn(Vector2.ZERO, 3, 1, params, enemies, damage, rng)
			sparks.advance(16.0, enemies, params)
	)
	_report(
		"FirestormStats.compute",
		func() -> void:
			FirestormStats.compute(
				abilities.firestorm, abilities, character, stage_effects[0], stage_effects[1], []
			)
	)
	var state := RunUpgradeState.new()
	state.configure(abilities.upgrades, abilities.get_ability_tags())
	state.player_level = 9
	_report(
		"UpgradeRoller.roll",
		func() -> void:
			UpgradeRoller.roll(state, abilities.upgrades, game_content.dungeon.upgrade_pool, rng)
	)
	var list_ui: AbilityListUiConfig = load("res://src/config/dungeon/ability_list_ui_config.tres")
	var full := CharacterStats.compute_final_stats([], {}, game_content)
	_report(
		"DungeonInfoBuilder.build",
		func() -> void:
			DungeonInfoBuilder.build(
				game_content, game_content.dungeon.get_first_dungeon(), 12, full, full, list_ui
			)
	)
	quit()


func _build_enemies() -> Array[TargetCandidate]:
	var enemies: Array[TargetCandidate] = []
	for index in ENEMY_COUNT:
		var angle := TAU * index / ENEMY_COUNT
		enemies.append(
			TargetCandidate.create(
				str(index), Vector2.from_angle(angle) * (100.0 + index * 3.0), 20.0
			)
		)
	return enemies


func _stage_effects(abilities: DungeonAbilitiesConfig) -> Array:
	var cloak := abilities.get_upgrade(abilities.firestorm.cloak_option_id)
	var wave := abilities.get_upgrade(abilities.firestorm.wave_option_id)
	return [
		cloak.get_effects_up_to_stack(cloak.max_picks_per_run),
		wave.get_effects_up_to_stack(wave.max_picks_per_run),
	]


func _report(label: String, action: Callable) -> void:
	var started := Time.get_ticks_usec()
	for repeat in REPEATS:
		action.call()
	var per_call := float(Time.get_ticks_usec() - started) / REPEATS
	print("%-55s %8.1f µs je Aufruf" % [label, per_call])
