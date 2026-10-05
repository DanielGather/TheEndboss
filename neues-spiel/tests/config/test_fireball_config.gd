extends GutTest

# Portiert aus fireball.config.ts (FIREBALL_CONFIG, TheIdle, game/attacks/fireball/), ohne TS-Test
# (die Referenz hat keinen): die Zahlen des Feuerballs, die nicht aus den Charakterwerten kommen
# (Regel 9). Schaden, Krit und Abklingzeit-Verringerung stehen nicht darin; `base_cooldown_s` ist
# nur die ungekürzte Basis-Abklingzeit.
#
# Zwei Werte stehen in der Referenz nicht in dieser Config und sind hier eigene Felder (Regel 8):
# der Trefferradius (`hitboxRadius` 15 mal `scale` 1,5 in fireball.visualConfig.ts, also 22,5;
# bewusst unabhängig von der Größe des Sprites) und der Rand, ab dem ein Feuerball die Arena
# verlassen hat (`30` fest in fireball.behavior.ts). Siehe docs/migration/NOTES.md.
#
# Regel 8: Config-Test, der alle `.tres` der Klasse lädt und `validate()` aufruft, plus die Werte
# der Referenz.

const CONFIG_DIRECTORY: String = "res://src/config"
const FIREBALL_CONFIG_PATH: String = "res://src/config/fireball_config.tres"


func _problems_of(config: FireballConfig) -> String:
	return " ".join(config.validate())


func test_all_fireball_config_files_are_valid() -> void:
	var all_configs := ResourceScan.load_all_of_class(CONFIG_DIRECTORY, FireballConfig)

	assert_gt(all_configs.size(), 0, "Keine FireballConfig-.tres unter %s" % CONFIG_DIRECTORY)
	for config in all_configs:
		assert_eq((config as FireballConfig).validate(), [] as Array[String], config.resource_path)


func test_the_real_config_has_the_values_of_the_reference() -> void:
	# FIREBALL_CONFIG: projectileSpeed 700, cooldown 0.5, trailLength 10, explosionDurationMs 180,
	# explosionRadius 26. Dazu Trefferradius 15 * 1,5 = 22,5 und Rand 30.
	var config := load(FIREBALL_CONFIG_PATH) as FireballConfig
	assert_not_null(config, "%s lässt sich nicht als FireballConfig laden" % FIREBALL_CONFIG_PATH)
	if config == null:
		return

	assert_eq(config.projectile_speed, 700.0)
	assert_eq(config.base_cooldown_s, 0.5)
	assert_eq(config.trail_length, 10)
	assert_eq(config.explosion_duration_ms, 180)
	assert_eq(config.explosion_radius, 26.0)
	assert_eq(config.hit_radius, 22.5)
	assert_eq(config.arena_exit_margin, 30.0)


func test_the_config_has_no_value_for_damage_crit_or_cooldown_reduction() -> void:
	# Regel 9: Dafür gibt es Charakterwerte; ein zweiter Wert in der Config wäre ein Fehler.
	var config := FireballConfig.new()

	for property_name: String in [
		"damage", "attack_damage", "crit_chance", "crit_damage", "cooldown_reduction"
	]:
		assert_false(property_name in config, "FireballConfig darf %s nicht kennen" % property_name)


func test_a_default_config_is_valid() -> void:
	assert_eq(FireballConfig.new().validate(), [] as Array[String])


func test_a_speed_of_zero_below_zero_or_not_finite_is_rejected() -> void:
	for invalid_speed: float in [0.0, -1.0, NAN, INF]:
		var config := FireballConfig.new()
		config.projectile_speed = invalid_speed

		assert_string_contains(_problems_of(config), "projectile_speed", "%s" % invalid_speed)


func test_a_base_cooldown_below_zero_or_not_finite_is_rejected_but_zero_is_valid() -> void:
	for invalid_cooldown: float in [-0.1, NAN, INF]:
		var config := FireballConfig.new()
		config.base_cooldown_s = invalid_cooldown

		assert_string_contains(_problems_of(config), "base_cooldown_s", "%s" % invalid_cooldown)

	var no_cooldown := FireballConfig.new()
	no_cooldown.base_cooldown_s = 0.0
	assert_eq(no_cooldown.validate(), [] as Array[String])


func test_a_negative_trail_length_or_explosion_duration_is_rejected() -> void:
	var config := FireballConfig.new()
	config.trail_length = -1
	config.explosion_duration_ms = -1

	var problems := _problems_of(config)
	assert_string_contains(problems, "trail_length")
	assert_string_contains(problems, "explosion_duration_ms")


func test_an_explosion_radius_below_zero_or_not_finite_is_rejected() -> void:
	for invalid_radius: float in [-1.0, NAN, INF]:
		var config := FireballConfig.new()
		config.explosion_radius = invalid_radius

		assert_string_contains(_problems_of(config), "explosion_radius", "%s" % invalid_radius)


func test_a_hit_radius_of_zero_below_zero_or_not_finite_is_rejected() -> void:
	for invalid_radius: float in [0.0, -1.0, NAN, INF]:
		var config := FireballConfig.new()
		config.hit_radius = invalid_radius

		assert_string_contains(_problems_of(config), "hit_radius", "%s" % invalid_radius)


func test_an_arena_exit_margin_below_zero_or_not_finite_is_rejected_but_zero_is_valid() -> void:
	for invalid_margin: float in [-1.0, NAN, INF]:
		var config := FireballConfig.new()
		config.arena_exit_margin = invalid_margin

		assert_string_contains(_problems_of(config), "arena_exit_margin", "%s" % invalid_margin)

	var no_margin := FireballConfig.new()
	no_margin.arena_exit_margin = 0.0
	assert_eq(no_margin.validate(), [] as Array[String])
