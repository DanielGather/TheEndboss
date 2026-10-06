extends GutTest

# Zu `loot.expOrb` und `loot.itemDrop` (dungeon.config.ts, TheIdle) gibt es in der Referenz keinen
# Test; alle Tests sind neu. Die Werte der echten Config prüft `test_dungeon_config.gd`; hier:
# jede Zahl der beiden Sub-Resources wird einzeln abgelehnt, wenn sie 0, negativ oder keine
# endliche Zahl ist.


func _build_orb() -> ExpOrbLootConfig:
	var orb := ExpOrbLootConfig.new()
	orb.texture = EnemySpriteFixture.build_sheet(1)
	return orb


func test_a_default_exp_orb_with_a_texture_is_valid() -> void:
	assert_eq(_build_orb().validate(), [] as Array[String])


func test_a_default_item_drop_config_is_valid() -> void:
	assert_eq(ItemDropLootConfig.new().validate(), [] as Array[String])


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
			var item_drop := ItemDropLootConfig.new()
			item_drop.set(property_name, invalid_value)

			assert_string_contains(
				" ".join(item_drop.validate()),
				property_name,
				"%s %s" % [property_name, invalid_value]
			)
