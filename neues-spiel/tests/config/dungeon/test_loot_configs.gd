extends GutTest

# Zu `loot.expOrb` und `loot.itemDrop` (dungeon.config.ts, TheIdle) gibt es in der Referenz keinen
# Test; alle Tests sind neu. Die Werte der echten Config prüft `test_dungeon_config.gd`; hier:
# jede Zahl der beiden Sub-Resources wird einzeln abgelehnt, wenn sie 0, negativ oder keine
# endliche Zahl ist. Seit 8b dazu die Bewegung (`LootMotionConfig`, aus Phase 9 vorgezogen) mit den
# Werten aus effects.config.ts (`expOrb`, `itemDrop`) und die Obergrenze der Orbs.

const CONFIG_PATH: String = "res://src/config/dungeon/dungeon_config.tres"


func _build_orb() -> ExpOrbLootConfig:
	var orb := ExpOrbLootConfig.new()
	orb.texture = EnemySpriteFixture.build_sheet(1)
	orb.motion = LootMotionConfig.new()
	return orb


func _build_item_drop() -> ItemDropLootConfig:
	var item_drop := ItemDropLootConfig.new()
	item_drop.motion = LootMotionConfig.new()
	item_drop.glow = LootGlowConfig.new()
	return item_drop


func test_a_default_exp_orb_with_a_texture_is_valid() -> void:
	assert_eq(_build_orb().validate(), [] as Array[String])


func test_a_default_item_drop_config_is_valid() -> void:
	assert_eq(_build_item_drop().validate(), [] as Array[String])


func test_an_exp_orb_without_a_texture_is_invalid() -> void:
	assert_string_contains(" ".join(ExpOrbLootConfig.new().validate()), "texture")


func test_every_number_of_the_exp_orb_must_be_above_zero_and_finite() -> void:
	for property_name: String in ["sprite_scale", "fallback_radius_px", "pickup_radius_px"]:
		for invalid_value: float in [0.0, -1.0, NAN, INF]:
			var orb := _build_orb()
			orb.set(property_name, invalid_value)

			assert_string_contains(
				" ".join(orb.validate()), property_name, "%s %s" % [property_name, invalid_value]
			)


func test_every_number_of_the_item_drop_config_must_be_above_zero_and_finite() -> void:
	for property_name: String in ["sprite_scale", "pickup_radius_px", "fallback_radius_px"]:
		for invalid_value: float in [0.0, -1.0, NAN, INF]:
			var item_drop := _build_item_drop()
			item_drop.set(property_name, invalid_value)

			assert_string_contains(
				" ".join(item_drop.validate()),
				property_name,
				"%s %s" % [property_name, invalid_value]
			)


func test_the_real_motion_values_are_those_of_the_reference() -> void:
	# effects.config.ts, expOrb und itemDrop gleich: pop (20, 300, 24), bobbing (2, 900),
	# magnet (1400, 900, 12); Schrumpfen 0,8 (im Code der Controller); expOrb.maxAlive 60.
	var config := load(CONFIG_PATH) as DungeonConfig
	for motion: LootMotionConfig in [config.exp_orb.motion, config.item_drop.motion]:
		assert_eq(motion.pop_arc_height_px, 20.0)
		assert_eq(motion.pop_duration_ms, 300.0)
		assert_eq(motion.landing_spread_px, 24.0)
		assert_eq(motion.bob_amplitude_px, 2.0)
		assert_eq(motion.bob_period_ms, 900.0)
		assert_eq(motion.magnet_acceleration, 1400.0)
		assert_eq(motion.magnet_max_speed, 900.0)
		assert_eq(motion.magnet_reach_distance_px, 12.0)
		assert_almost_eq(motion.shrink_fraction, 0.8, 0.0001)
	assert_ne(config.exp_orb.motion, config.item_drop.motion, "je eine eigene")
	assert_eq(config.exp_orb.max_alive, 60)


func test_a_missing_motion_and_its_problems_are_reported() -> void:
	var orb := _build_orb()
	orb.motion = null
	assert_string_contains(" ".join(orb.validate()), "motion fehlt")
	var item_drop := _build_item_drop()
	item_drop.motion = LootMotionConfig.new()
	item_drop.motion.magnet_max_speed = 0.0
	assert_string_contains(" ".join(item_drop.validate()), "motion: magnet_max_speed")


func test_at_least_one_orb_may_be_alive() -> void:
	var orb := _build_orb()
	orb.max_alive = 0

	assert_string_contains(" ".join(orb.validate()), "max_alive")


func test_the_motion_numbers_are_checked() -> void:
	for property_name: String in [
		"pop_arc_height_px",
		"pop_duration_ms",
		"landing_spread_px",
		"bob_amplitude_px",
		"bob_period_ms"
	]:
		var motion := LootMotionConfig.new()
		motion.set(property_name, -1.0)
		assert_string_contains(" ".join(motion.validate()), property_name)
	for property_name: String in [
		"magnet_acceleration", "magnet_max_speed", "magnet_reach_distance_px"
	]:
		var motion := LootMotionConfig.new()
		motion.set(property_name, 0.0)
		assert_string_contains(" ".join(motion.validate()), property_name)
	var shrink := LootMotionConfig.new()
	shrink.shrink_fraction = 1.1
	assert_string_contains(" ".join(shrink.validate()), "shrink_fraction")
	assert_eq(LootMotionConfig.new().validate(), [] as Array[String])


func test_an_item_drop_config_needs_its_glow() -> void:
	var item_drop := _build_item_drop()
	item_drop.glow = null

	assert_has(item_drop.validate(), "glow fehlt.")


## Etappe 10 (NOTES): Normal leuchtet nicht, ab Gut leuchtet jeder Fund.
func test_the_glow_starts_above_normal() -> void:
	var glow := (
		(load("res://src/config/dungeon/dungeon_config.tres") as DungeonConfig).item_drop.glow
	)

	assert_eq(glow.validate(), [] as Array[String])
	assert_false(glow.glows(ItemQuality.Tier.NORMAL))
	for quality: ItemQuality.Tier in [
		ItemQuality.Tier.GOOD,
		ItemQuality.Tier.FINE,
		ItemQuality.Tier.MASTERWORK,
		ItemQuality.Tier.ARTWORK
	]:
		assert_true(glow.glows(quality))


func test_glow_numbers_outside_their_range_are_rejected() -> void:
	var glow := LootGlowConfig.new()
	glow.radius_px = 0.0
	glow.strength = 1.5
	glow.pulse_amount = -0.1

	var problems := glow.validate()

	assert_eq(problems.size(), 3, str(problems))
