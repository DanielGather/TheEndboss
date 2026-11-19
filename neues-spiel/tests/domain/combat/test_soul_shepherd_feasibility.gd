extends GutTest

# Neu, ohne Vorbild in TheIdle (PRD Boss3_Seelenhirte, Abschnitt 12): Die Schaffbarkeits-Prüfung
# rechnet mit den Grundwerten der Figur ohne Ausrüstung nach, dass jede Mechanik auszuweichen ist
# und jedes Ziel in der Arena steht. Ob ihr Schaden für die Zeitfenster reicht, prüft sie seit dem
# 19.11.2026 nicht mehr (Daniel: der Seelenhirte darf nur mit Ausrüstung schaffbar sein). Die
# Figur: Tempo 400, Radius 18, Blink 250, Feuerball alle 0,5 s, Arena 1800 × 1013.

const ARENA_SIZE: Vector2 = Vector2(1800.0, 1013.0)


func _baseline() -> PlayerBaseline:
	return PlayerBaseline.create(400.0, 18.0, 250.0, 0.5, ARENA_SIZE)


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

	assert_eq(baseline.move_speed, 400.0)
	assert_eq(
		SoulShepherdFeasibility.find_problems(
			load(SoulShepherdFixture.GAMEPLAY_PATH) as SoulShepherdGameplayConfig, baseline
		),
		[] as Array[String]
	)


func test_targets_too_tough_for_the_naked_character_are_allowed() -> void:
	# Ohne Ausrüstung bräuchte die Figur (2,1 Schaden pro Sekunde) für diese Werte weit länger, als
	# Flug, Zauber und Zünder dauern.
	var config := _config()
	config.sacrifice_soul.hp = 100.0
	config.soul_harvest.anchor_hp = 100.0
	config.bone_cage.hp = 100.0

	assert_eq(_problems(config), "")


func test_an_anchor_that_heals_between_two_shots_is_reported() -> void:
	var config := _config()
	config.soul_harvest.anchor_regen_delay_s = 1.0

	assert_string_contains(_problems(config), "soul_harvest: anchor_regen_delay_s")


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
	config.sacrifice_soul.min_spawn_distance = 900.0
	config.sacrifice_soul.enabled = false
	config.soul_harvest.anchor_regen_delay_s = 1.0
	config.soul_harvest.enabled = false
	config.bone_cage.radius = 232.0
	config.bone_cage.enabled = false
	config.soul_flood.width_px = 500.0
	config.soul_flood.enabled = false
	config.grave_field.warning_s = 0.1
	config.grave_field.enabled = false

	assert_eq(_problems(config), "")
