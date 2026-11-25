extends GutTest

# Neu (PRD Balancing-Simulation, Etappe 1): Die Annahmen der Simulation prüfen sich selbst
# (Durchläufe, Zeitschritt, Zeitlimit, eine Ausweich-Chance von 0 bis 1 je Mechanik). Startwerte von
# Daniel (18.11.2026): 500 Durchläufe, jede Mechanik 70 %.

const ASSUMPTIONS_PATH: String = "res://src/config/balancing/simulation_assumptions.tres"


## Der Wert einer Eigenschaft des Wurzelknotens einer Szene, ohne sie zu erzeugen.
func _scene_property(scene_path: String, property_name: String) -> Variant:
	var state := (load(scene_path) as PackedScene).get_state()
	for index in state.get_node_property_count(0):
		if state.get_node_property_name(0, index) == property_name:
			return state.get_node_property_value(0, index)
	return null


func test_the_real_assumptions_are_valid_and_hold_the_start_values() -> void:
	var configs := ResourceScan.load_all_of_class(
		"res://src/config/balancing", SimulationAssumptionsConfig
	)

	assert_eq(configs.size(), 1)
	var assumptions := configs[0] as SimulationAssumptionsConfig
	assert_eq(assumptions.validate(), [] as Array[String])
	assert_eq(assumptions.runs_per_cell, 500)
	assert_eq(assumptions.dungeon_runs_per_cell, 20)
	assert_eq(assumptions.kite_threat_radius_px, 300.0)
	assert_eq(assumptions.kite_center_pull, 1.0)
	var own_chances: Dictionary[CombatMechanic.Kind, float] = {
		CombatMechanic.Kind.RUNE_WAVE: 0.93,
		CombatMechanic.Kind.MIRROR_REFLECT: 0.9,
		CombatMechanic.Kind.SEAL_BACKLASH: 0.95,
		CombatMechanic.Kind.SIGIL_COLLAPSE: 0.95,
		CombatMechanic.Kind.FLOOR_FALL: 0.9,
		CombatMechanic.Kind.CORRIDOR_PAGES: 0.75,
		CombatMechanic.Kind.CORRIDOR_VOID: 0.98,
		CombatMechanic.Kind.MAZE_BEAM: 0.8,
	}
	for kind: CombatMechanic.Kind in CombatMechanic.Kind.values():
		var expected: float = own_chances.get(kind, 0.7)
		assert_eq(assumptions.get_dodge_chance(kind), expected, CombatMechanic.Kind.keys()[kind])


func test_the_real_game_content_knows_the_assumptions() -> void:
	var content := load("res://src/config/game_content.tres") as GameContent

	assert_not_null(content.simulation)


func test_every_mechanic_has_its_own_dodge_chance() -> void:
	var assumptions := SimulationAssumptionsConfig.new()
	assumptions.grave_field_dodge_chance = 0.85
	assumptions.bone_cage_dodge_chance = 0.6

	assert_eq(assumptions.get_dodge_chance(CombatMechanic.Kind.GRAVE_FIELD), 0.85)
	assert_eq(assumptions.get_dodge_chance(CombatMechanic.Kind.BONE_CAGE), 0.6)
	assert_eq(assumptions.get_dodge_chance(CombatMechanic.Kind.ARCANE_ORB), 0.7)


func test_runs_step_limit_and_chances_are_checked() -> void:
	var assumptions := (
		(load(ASSUMPTIONS_PATH) as SimulationAssumptionsConfig).duplicate()
		as SimulationAssumptionsConfig
	)
	assumptions.runs_per_cell = 0
	assumptions.dungeon_runs_per_cell = 0
	assumptions.kite_threat_radius_px = 0.0
	assumptions.kite_center_pull = -1.0
	assumptions.time_step_ms = 0.0
	assumptions.time_limit_s = -1.0
	assumptions.arcane_orb_dodge_chance = 1.5
	assumptions.contact_dodge_chance = -0.1

	var problems := assumptions.validate()

	assert_true(problems.has("runs_per_cell muss mindestens 1 sein (ist 0)."))
	assert_true(problems.has("dungeon_runs_per_cell muss mindestens 1 sein (ist 0)."))
	assert_true(problems.has("time_step_ms muss endlich und größer als 0 sein (ist 0.0)."))
	assert_true(problems.has("time_limit_s muss endlich und größer als 0 sein (ist -1.0)."))
	assert_true(problems.has("arcane_orb_dodge_chance muss zwischen 0.0 und 1.0 liegen (ist 1.5)."))
	assert_true(problems.has("contact_dodge_chance muss zwischen 0.0 und 1.0 liegen (ist -0.1)."))
	assert_true(problems.has("kite_threat_radius_px muss endlich und größer als 0 sein (ist 0.0)."))
	assert_eq(problems.size(), 8)


func test_blink_averts_only_fire_wall_bone_cage_and_death_grip() -> void:
	for kind: CombatMechanic.Kind in CombatMechanic.Kind.values():
		var expected := (
			kind == CombatMechanic.Kind.FIRE_WALL
			or kind == CombatMechanic.Kind.BONE_CAGE
			or kind == CombatMechanic.Kind.DEATH_GRIP
		)
		assert_eq(CombatMechanic.is_averted_by_blink(kind), expected)


# Die Simulation nutzt dieselben Configs wie der echte Kampf (PRD Balancing-Simulation 1): keine
# zweite Quelle für Arena, Figur, Feuerball, Blink und Bosse.
func test_the_simulation_uses_the_configs_of_the_real_fight() -> void:
	var assumptions := load(ASSUMPTIONS_PATH) as SimulationAssumptionsConfig
	var pairs: Array[Array] = [
		[assumptions.arena_config, "res://src/features/boss_arena/boss_arena.tscn", "arena_config"],
		[
			assumptions.player_combat_config,
			"res://src/features/boss_arena/boss_arena.tscn",
			"player_combat_config"
		],
		[assumptions.blink_config, "res://src/features/boss_arena/boss_arena.tscn", "blink_config"],
		[
			assumptions.fireball_config,
			"res://src/features/boss_arena/fireball_weapon.tscn",
			"fireball_config"
		],
		[assumptions.wizard_config, "res://src/features/player/player_character.tscn", "config"],
		[
			assumptions.warlock_gameplay,
			"res://src/features/boss_arena/warlock_boss.tscn",
			"gameplay_config"
		],
		[
			assumptions.warlock_visual,
			"res://src/features/boss_arena/warlock_boss.tscn",
			"visual_config"
		],
		[
			assumptions.deathknight_config,
			"res://src/features/boss_arena/deathknight_boss.tscn",
			"config"
		],
		[
			assumptions.soul_shepherd_gameplay,
			"res://src/features/boss_arena/soul_shepherd_boss.tscn",
			"gameplay_config"
		],
		[
			assumptions.soul_shepherd_visual,
			"res://src/features/boss_arena/soul_shepherd_boss.tscn",
			"visual_config"
		],
		[
			assumptions.archivist_gameplay,
			"res://src/features/boss_arena/archivist_boss.tscn",
			"gameplay_config"
		],
		[
			assumptions.archivist_visual,
			"res://src/features/boss_arena/archivist_boss.tscn",
			"visual_config"
		],
	]
	for pair in pairs:
		var used := pair[0] as Resource
		var in_scene := _scene_property(pair[1], pair[2]) as Resource
		assert_not_null(in_scene, "%s in %s" % [pair[2], pair[1]])
		assert_eq(used.resource_path, in_scene.resource_path, pair[2])


# Auch der Dungeon-Lauf der Simulation nutzt die Configs der Welt: denselben Feuerball und dieselbe
# Figur (die Welt setzt `player_character.tscn` ohne eigene Config ein).
func test_the_dungeon_simulation_uses_the_configs_of_the_dungeon_world() -> void:
	var assumptions := load(ASSUMPTIONS_PATH) as SimulationAssumptionsConfig
	var fireball := (
		_scene_property(
			"res://src/features/dungeon/abilities/dungeon_fireball.tscn", "fireball_config"
		)
		as Resource
	)
	assert_eq(fireball.resource_path, assumptions.fireball_config.resource_path)

	var state := (load("res://src/features/dungeon/dungeon_world.tscn") as PackedScene).get_state()
	var player_index := -1
	for index in state.get_node_count():
		if state.get_node_name(index) == &"Player":
			player_index = index
	assert_gt(player_index, -1, "Figur in der Welt")
	var instance := state.get_node_instance(player_index)
	assert_eq(instance.resource_path, "res://src/features/player/player_character.tscn")
	for property_index in state.get_node_property_count(player_index):
		assert_ne(state.get_node_property_name(player_index, property_index), &"config")
