extends GutTest

# Portiert aus player.config.ts (PLAYER_CONFIG, TheIdle, game/arena/), ohne TS-Test (die Referenz
# hat keinen): die Zahlen des Spielers in der Boss-Arena, die nicht aus den Charakterwerten kommen.
# `maxHp` und `speed` stehen nicht darin (Regel 9: `get_final_stats()`). Nicht übernommen: `radius`
# (30) und `spriteScale` (3). Der Radius galt nur als Rückfall, wenn `hitbox.radiusPx` der Figur
# `null` ist; er ist dort 6, der Rückfall greift nie, die Hitbox steht in `WizardSpriteConfig`.
# `spriteScale` benutzt in der Referenz nichts (die Größe der Figur ist `scale` in
# `wizard.config.ts`). Siehe docs/migration/NOTES.md.
#
# Regel 8: Config-Test, der alle `.tres` der Klasse lädt und `validate()` aufruft, plus die Werte
# der Referenz.

const CONFIG_DIRECTORY: String = "res://src/config"
const PLAYER_COMBAT_CONFIG_PATH: String = "res://src/config/player_combat_config.tres"


func _build_valid_config() -> PlayerCombatConfig:
	var config := PlayerCombatConfig.new()
	config.health_bar = HealthBarConfig.new()
	config.boss_fight_health_bar = HealthBarConfig.new()
	config.barrier = BarrierConfig.new()
	return config


func test_all_player_combat_config_files_are_valid() -> void:
	var all_configs := ResourceScan.load_all_of_class(CONFIG_DIRECTORY, PlayerCombatConfig)

	assert_gt(all_configs.size(), 0, "Keine PlayerCombatConfig-.tres unter %s" % CONFIG_DIRECTORY)
	for config in all_configs:
		assert_eq(
			(config as PlayerCombatConfig).validate(), [] as Array[String], config.resource_path
		)


func test_the_real_config_has_the_values_of_the_reference() -> void:
	# PLAYER_CONFIG: contactDamage 10, contactInvulnerabilitySeconds 1, hpRegenEnabledInBossFight
	# true, healthBar { width 50, height 6, offsetY 50, cornerRadius 3, backgroundColor 0x000000,
	# backgroundAlpha 0.35, fillColor 0xb33a3a }.
	var config := load(PLAYER_COMBAT_CONFIG_PATH) as PlayerCombatConfig
	assert_not_null(
		config, "%s lässt sich nicht als PlayerCombatConfig laden" % PLAYER_COMBAT_CONFIG_PATH
	)
	if config == null:
		return

	assert_eq(config.contact_damage, 10.0)
	assert_eq(config.contact_invulnerability_s, 1.0)
	assert_true(config.hp_regen_enabled_in_boss_fight)
	assert_eq(config.health_bar.width, 50.0)
	assert_eq(config.health_bar.height, 6.0)
	assert_eq(config.health_bar.offset_y, 50.0)
	assert_eq(config.health_bar.corner_radius, 3.0)
	assert_eq(config.health_bar.background_color, Color(0.0, 0.0, 0.0, 0.35))
	assert_eq(config.health_bar.fill_color, Color8(0xb3, 0x3a, 0x3a))


func test_the_real_config_has_the_flicker_values_of_the_reference() -> void:
	# In BossGame.updateInvulnerability standen sie fest im Code: `Math.floor(rest / 100) % 2` und
	# die Deckkraft 0.4 der abgeblendeten Abschnitte.
	var config := load(PLAYER_COMBAT_CONFIG_PATH) as PlayerCombatConfig
	if config == null:
		return

	assert_eq(config.invulnerability_flicker_period_ms, 100.0)
	assert_eq(config.invulnerability_flicker_alpha, 0.4)


func test_a_flicker_period_of_zero_below_zero_or_not_finite_is_rejected() -> void:
	# Die Periode ist der Teiler der Restzeit: Bei 0 gäbe es eine Division durch 0.
	for invalid_period: float in [0.0, -100.0, NAN, INF]:
		var config := _build_valid_config()
		config.invulnerability_flicker_period_ms = invalid_period

		assert_string_contains(
			" ".join(config.validate()), "invulnerability_flicker_period_ms", "%s" % invalid_period
		)


func test_a_flicker_alpha_outside_zero_to_one_or_not_a_number_is_rejected() -> void:
	for invalid_alpha: float in [-0.1, 1.1, NAN]:
		var config := _build_valid_config()
		config.invulnerability_flicker_alpha = invalid_alpha

		assert_string_contains(
			" ".join(config.validate()), "invulnerability_flicker_alpha", "%s" % invalid_alpha
		)


func test_the_edges_of_the_flicker_alpha_are_valid() -> void:
	for edge_alpha: float in [0.0, 1.0]:
		var config := _build_valid_config()
		config.invulnerability_flicker_alpha = edge_alpha

		assert_eq(config.validate(), [] as Array[String], "%s" % edge_alpha)


func test_a_valid_config_has_no_problems() -> void:
	assert_eq(_build_valid_config().validate(), [] as Array[String])


func test_a_missing_health_bar_is_reported() -> void:
	var config := _build_valid_config()
	config.health_bar = null

	assert_string_contains(" ".join(config.validate()), "health_bar")


func test_a_broken_health_bar_is_reported_with_its_name() -> void:
	var config := _build_valid_config()
	config.health_bar.width = 0.0

	assert_string_contains(" ".join(config.validate()), "health_bar: width")


func test_a_contact_damage_below_zero_or_not_a_number_is_rejected() -> void:
	for invalid_damage: float in [-1.0, NAN]:
		var config := _build_valid_config()
		config.contact_damage = invalid_damage

		assert_string_contains(" ".join(config.validate()), "contact_damage", "%s" % invalid_damage)


func test_a_contact_damage_of_zero_is_valid() -> void:
	var config := _build_valid_config()
	config.contact_damage = 0.0

	assert_eq(config.validate(), [] as Array[String])


func test_an_invulnerability_below_zero_or_not_a_number_is_rejected() -> void:
	for invalid_seconds: float in [-0.5, NAN]:
		var config := _build_valid_config()
		config.contact_invulnerability_s = invalid_seconds

		assert_string_contains(
			" ".join(config.validate()), "contact_invulnerability_s", "%s" % invalid_seconds
		)


func test_the_boss_fight_bar_is_thicker_and_shows_the_life_as_a_number() -> void:
	var config := load(PLAYER_COMBAT_CONFIG_PATH) as PlayerCombatConfig
	if config == null:
		return

	assert_eq(config.boss_fight_health_bar.width, 90.0)
	assert_eq(config.boss_fight_health_bar.height, 16.0)
	assert_true(config.boss_fight_health_bar.shows_value)
	assert_false(config.health_bar.shows_value, "der Dungeon behält die dezente Leiste")


func test_a_missing_boss_fight_bar_is_reported() -> void:
	var config := _build_valid_config()
	config.boss_fight_health_bar = null

	assert_string_contains(" ".join(config.validate()), "boss_fight_health_bar fehlt")


# Neu (PRD Barriere, Schwarzglut und Verderben 4.1): Die Barriere gilt in beiden Kampfarten; ihre
# Werte hängen an dieser Config, weil Dungeon und Arena sie beide haben.
func test_a_missing_or_broken_barrier_is_reported() -> void:
	var missing := _build_valid_config()
	missing.barrier = null
	var broken := _build_valid_config()
	broken.barrier.recharge_per_s_percent = 0.0

	assert_string_contains(" ".join(missing.validate()), "barrier fehlt")
	assert_string_contains(" ".join(broken.validate()), "barrier: recharge_per_s_percent")
