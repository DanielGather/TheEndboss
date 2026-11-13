extends GutTest

# Neu, ohne Vorbild in TheIdle (PRD Boss3_Seelenhirte, Abschnitt 12): Die Schaffbarkeits-Prüfung
# rechnet mit den Grundwerten der Figur ohne Ausrüstung nach, dass jedes Zeitfenster mit ihrem
# Schaden zu schaffen und jede Mechanik auszuweichen ist. Die Figur: 2,1 Schaden pro Sekunde
# (1 Schaden alle 0,5 s, 5 % Krit mit Faktor 2), Tempo 400, Radius 18, Blink 250, Arena 1800 × 1013.
# Mit den Werten des PRD und dem Spielraum 1,5 ist alles schaffbar; am knappsten ist der Käfig
# (4,5 s Zünder gegen 6 / 2,1 × 1,5 = 4,29 s).

const ARENA_SIZE: Vector2 = Vector2(1800.0, 1013.0)


func _baseline() -> PlayerBaseline:
	return PlayerBaseline.create(2.1, 400.0, 18.0, 250.0, 0.5, ARENA_SIZE)


func _config() -> SoulShepherdGameplayConfig:
	return SoulShepherdFixture.gameplay_config()


func _problems(config: SoulShepherdGameplayConfig) -> String:
	return " ".join(SoulShepherdFeasibility.find_problems(config, _baseline()))


func test_the_values_of_the_prd_are_feasible() -> void:
	assert_eq(SoulShepherdFeasibility.find_problems(_config(), _baseline()), [] as Array[String])


func test_the_real_configs_are_feasible_for_the_naked_character() -> void:
	var character := load("res://src/config/character_config.tres") as CharacterConfig
	var fireball := load("res://src/config/fireball_config.tres") as FireballConfig
	var blink := load("res://src/config/blink_config.tres") as BlinkConfig
	var arena := load("res://src/config/arena_config.tres") as ArenaConfig
	var wizard := load("res://src/config/wizard_sprite_config.tres") as WizardSpriteConfig
	var baseline := PlayerBaseline.from_configs(
		character,
		fireball.base_cooldown_s,
		blink.distance,
		PlayerBody.get_hitbox(Vector2.ZERO, wizard).radius,
		arena.get_size()
	)

	assert_almost_eq(baseline.damage_per_second, 2.1, 0.0001)
	assert_eq(baseline.move_speed, 400.0)
	assert_eq(
		SoulShepherdFeasibility.find_problems(
			load(SoulShepherdFixture.GAMEPLAY_PATH) as SoulShepherdGameplayConfig, baseline
		),
		[] as Array[String]
	)


func test_a_soul_too_tough_for_its_flight_is_reported() -> void:
	# Flug (800 − 60) / 80 = 9,25 s; 13 Leben brauchen 13 / 2,1 × 1,5 = 9,29 s.
	var config := _config()
	config.sacrifice_soul.hp = 13.0
	config.sacrifice_soul.pair_in_phase_three = false

	assert_string_contains(_problems(config), "sacrifice_soul: Die Opferseele")


func test_a_pair_too_tough_for_its_flight_is_reported() -> void:
	# 9,25 s + 5 s = 14,25 s; zwei Seelen mit 10 Leben brauchen 2 × 10 / 2,1 × 1,5 = 14,29 s.
	var config := _config()
	config.sacrifice_soul.hp = 10.0

	var problems := _problems(config)

	assert_string_contains(problems, "sacrifice_soul: Das Seelen-Paar")
	assert_false(problems.contains("sacrifice_soul: Die Opferseele"))


func test_no_pair_rule_without_the_pair() -> void:
	var config := _config()
	config.sacrifice_soul.hp = 10.0
	config.sacrifice_soul.pair_in_phase_three = false

	assert_eq(_problems(config), "")


func test_too_many_anchors_for_the_cast_are_reported() -> void:
	# Ernte II: 30 s; 5 Anker × 8 brauchen 5 × 8 / 2,1 × 1,5 = 28,57 s, 6 Anker 34,29 s.
	var config := _config()
	config.soul_harvest.anchor_count = [3, 6] as Array[int]

	var problems := _problems(config)

	assert_string_contains(problems, "soul_harvest: Ernte II")
	assert_false(problems.contains("Ernte I:"))


func test_an_anchor_that_heals_between_two_shots_is_reported() -> void:
	var config := _config()
	config.soul_harvest.anchor_regen_delay_s = 1.0

	assert_string_contains(_problems(config), "soul_harvest: anchor_regen_delay_s")


func test_a_cage_too_tough_for_its_fuse_is_reported() -> void:
	# 7 Leben brauchen 7 / 2,1 × 1,5 = 5 s, der Zünder hat 4,5 s.
	var config := _config()
	config.bone_cage.hp = 7.0

	assert_string_contains(_problems(config), "bone_cage: Der Käfig ist nicht freischießbar")


func test_a_cage_too_wide_to_blink_out_is_reported() -> void:
	# 232 + 18 = 250 ist nicht kleiner als die Sprungweite 250.
	var config := _config()
	config.bone_cage.radius = 231.0
	assert_false(_problems(config).contains("bone_cage: Der Käfig ist nicht per Blink"))

	config.bone_cage.radius = 232.0

	assert_string_contains(_problems(config), "bone_cage: Der Käfig ist nicht per Blink")


func test_a_flood_too_wide_to_blink_over_is_reported() -> void:
	var config := _config()
	config.soul_flood.width_px = 214.0

	assert_string_contains(_problems(config), "soul_flood:")


func test_a_grave_field_that_cannot_be_left_is_reported() -> void:
	# (110 + 18) / 0,32 = 400 ist nicht kleiner als das Tempo 400.
	var config := _config()
	config.grave_field.warning_s = 0.33
	assert_false(_problems(config).contains("grave_field"))

	config.grave_field.warning_s = 0.32

	assert_string_contains(_problems(config), "grave_field: Das Grabfeld")


func test_anchors_outside_the_arena_are_reported() -> void:
	# 472,5 + 34 = 506,5 ist nicht kleiner als die halbe Höhe 506,5.
	var config := _config()
	config.soul_harvest.anchor_ring_radius = 472.0
	assert_false(_problems(config).contains("anchor_ring_radius"))

	config.soul_harvest.anchor_ring_radius = 472.5

	assert_string_contains(_problems(config), "soul_harvest: anchor_ring_radius")


func test_a_spawn_distance_beyond_half_the_arena_is_reported() -> void:
	var config := _config()
	config.sacrifice_soul.min_spawn_distance = 900.0

	assert_string_contains(_problems(config), "sacrifice_soul: min_spawn_distance")


func test_switched_off_mechanics_are_not_checked() -> void:
	var config := _config()
	config.sacrifice_soul.hp = 50.0
	config.sacrifice_soul.enabled = false
	config.soul_harvest.anchor_hp = 50.0
	config.soul_harvest.enabled = false
	config.bone_cage.hp = 50.0
	config.bone_cage.enabled = false
	config.soul_flood.width_px = 500.0
	config.soul_flood.enabled = false
	config.grave_field.warning_s = 0.1
	config.grave_field.enabled = false

	assert_eq(_problems(config), "")


func test_a_larger_margin_demands_more_time() -> void:
	# Der Käfig: 6 / 2,1 × 1,6 = 4,57 s ist mehr als der Zünder (4,5 s).
	var config := _config()
	config.required_time_margin = 1.6

	assert_string_contains(_problems(config), "bone_cage: Der Käfig ist nicht freischießbar")


func test_a_margin_below_one_is_rejected() -> void:
	var config := _config()
	config.required_time_margin = 0.9

	assert_string_contains(" ".join(config.validate()), "required_time_margin")
