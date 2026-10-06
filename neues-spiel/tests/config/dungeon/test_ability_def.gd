extends GutTest

# Zu `AbilityDef` (abilityTypes.ts, TheIdle) gibt es in der Referenz keinen eigenen Test; der Test
# `dungeon-abilities.config.test.ts` (2 Tests) steht in `test_dungeon_abilities_config.gd`. Hier:
# Pflichtfelder und `validate()`. Anders als die Referenz hat die Def keinen festen `baseDamage`,
# sondern ein Vielfaches des Basiswerts von `attack_damage` (`base_damage_factor`): So bleibt die
# Kopplung an den Charakterwert (Regel 9) auch in einer `.tres` erhalten. `behavior` und
# `aoeRadiusPx` der Referenz liest nichts; sie sind nicht portiert (NOTES.md).


func _build_def() -> AbilityDef:
	var ability_def := AbilityDef.new()
	ability_def.display_name = "Feuerball"
	ability_def.description = "Feuert automatisch auf den nächsten Gegner in Reichweite."
	ability_def.icon = "🔥"
	ability_def.base_damage_factor = 1.0
	ability_def.base_cooldown_ms = 500.0
	ability_def.base_range_px = 750.0
	ability_def.projectile_speed_px = 700.0
	return ability_def


func _problems_of(ability_def: AbilityDef) -> String:
	return " ".join(ability_def.validate())


func test_a_complete_def_is_valid() -> void:
	assert_eq(_build_def().validate(), [] as Array[String])


func test_a_fresh_def_is_invalid() -> void:
	assert_false(AbilityDef.new().validate().is_empty())


func test_a_missing_name_description_or_icon_is_reported() -> void:
	for property_name: String in ["display_name", "description", "icon"]:
		var ability_def := _build_def()
		ability_def.set(property_name, "")

		assert_string_contains(_problems_of(ability_def), property_name)


func test_the_base_damage_is_the_factor_times_the_baseline_of_attack_damage() -> void:
	var ability_def := _build_def()
	ability_def.base_damage_factor = 1.5

	assert_eq(ability_def.get_base_damage(100.0), 150.0)
	assert_eq(ability_def.get_base_damage(1.0), 1.5)


func test_a_damage_factor_cooldown_or_range_of_zero_below_zero_or_not_finite_is_reported() -> void:
	for property_name: String in ["base_damage_factor", "base_cooldown_ms", "base_range_px"]:
		for invalid_value: float in [0.0, -1.0, NAN, INF]:
			var ability_def := _build_def()
			ability_def.set(property_name, invalid_value)

			assert_string_contains(
				_problems_of(ability_def), property_name, "%s %s" % [property_name, invalid_value]
			)


func test_a_projectile_speed_of_zero_means_instant_but_below_zero_is_reported() -> void:
	var ability_def := _build_def()
	ability_def.projectile_speed_px = 0.0
	assert_eq(ability_def.validate(), [] as Array[String])

	for invalid_speed: float in [-1.0, NAN, INF]:
		ability_def.projectile_speed_px = invalid_speed
		assert_string_contains(_problems_of(ability_def), "projectile_speed_px")
