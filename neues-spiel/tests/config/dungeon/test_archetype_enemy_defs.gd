extends GutTest

# Zu den Archetyp-Feldern von `EnemyDef` (enemyTypes.ts, TheIdle: `contactDamage?`,
# `arrowDamage?`, `laserDamage?` und so weiter als optionale Felder einer Union) gibt es in der
# Referenz keinen Test; alle Tests sind neu. Hier hat jede Art ihre Pflichtfelder: Ein Nahkämpfer
# kennt keinen Laser, ein Magier keinen Pfeil (Test unten). Die echten Gegner und ihre Werte:
# `test_dungeon_enemies_config.gd`.


func _problems_of(enemy_def: EnemyDef) -> String:
	return " ".join(enemy_def.validate())


func test_a_melee_enemy_needs_damage_cooldown_and_a_hit_effect() -> void:
	for property_name: String in ["contact_damage", "contact_damage_cooldown_ms"]:
		for invalid_value: float in [0.0, -1.0, NAN, INF]:
			var enemy_def := EnemyFixture.build_melee()
			enemy_def.set(property_name, invalid_value)

			assert_string_contains(
				_problems_of(enemy_def), property_name, "%s %s" % [property_name, invalid_value]
			)


func test_a_melee_hit_effect_must_be_set_and_last_longer_than_zero() -> void:
	var enemy_def := EnemyFixture.build_melee()
	enemy_def.hit_effect = MeleeEnemyDef.HitEffect.UNSET
	assert_string_contains(_problems_of(enemy_def), "hit_effect")

	for effect_kind: MeleeEnemyDef.HitEffect in [
		MeleeEnemyDef.HitEffect.SLASH, MeleeEnemyDef.HitEffect.FLASH
	]:
		enemy_def.hit_effect = effect_kind
		assert_eq(enemy_def.validate(), [] as Array[String])

	for invalid_duration: float in [0.0, -1.0, NAN]:
		enemy_def.hit_effect_duration_ms = invalid_duration
		assert_string_contains(_problems_of(enemy_def), "hit_effect_duration_ms")


func test_a_ranged_enemy_needs_arrow_damage_speed_range_and_cooldown() -> void:
	for property_name: String in [
		"arrow_damage", "arrow_speed_px", "preferred_range_px", "attack_cooldown_ms"
	]:
		for invalid_value: float in [0.0, -1.0, NAN, INF]:
			var enemy_def := EnemyFixture.build_ranged()
			enemy_def.set(property_name, invalid_value)

			assert_string_contains(
				_problems_of(enemy_def), property_name, "%s %s" % [property_name, invalid_value]
			)


func test_a_mage_needs_a_range_and_every_laser_value() -> void:
	for property_name: String in [
		"preferred_range_px",
		"laser_damage",
		"laser_duration_sec",
		"laser_length_px",
		"laser_width_px",
		"laser_telegraph_ms",
		"laser_cooldown_ms",
		"laser_hit_interval_ms",
	]:
		for invalid_value: float in [0.0, -1.0, NAN, INF]:
			var enemy_def := EnemyFixture.build_mage()
			enemy_def.set(property_name, invalid_value)

			assert_string_contains(
				_problems_of(enemy_def), property_name, "%s %s" % [property_name, invalid_value]
			)


func test_an_archetype_has_no_fields_of_the_other_archetypes() -> void:
	# Regel 4: Statt optionaler Felder hat jede Art nur ihre eigenen.
	var melee := EnemyFixture.build_melee()
	var ranged := EnemyFixture.build_ranged()
	var mage := EnemyFixture.build_mage()

	assert_false("laser_damage" in melee)
	assert_false("arrow_damage" in melee)
	assert_false("contact_damage" in ranged)
	assert_false("laser_damage" in ranged)
	assert_false("contact_damage" in mage)
	assert_false("arrow_damage" in mage)
