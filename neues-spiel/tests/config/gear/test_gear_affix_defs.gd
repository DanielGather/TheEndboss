extends GutTest
## Die Affixe der Ausrüstung (PRD Item-Affixe 4.4): eine Klasse je Träger (Charakterwert, Schaden je
## Tag, Schaden je Zielart, Tempo, Stückzahl), Wertebereiche je Tier, `validate()`. Gebaute
## Instanzen; die echten Werte prüft `test_gear_affix_config.gd`.


## Sechs aufsteigende Bereiche nach der Schablone des PRDs (T6 = 2–5, je Tier 2 höher),
## Index 0 = T1.
func _fill_tiers(affix: GearAffixDef, unit: float) -> void:
	for tier in range(1, GearAffixDef.TIER_COUNT + 1):
		var steps_above_worst := GearAffixDef.TIER_COUNT - tier
		affix.tier_min_values.append(unit * (2.0 + 2.0 * steps_above_worst))
		affix.tier_max_values.append(unit * (5.0 + 2.0 * steps_above_worst))


func _stat_affix() -> StatGearAffixDef:
	var affix := StatGearAffixDef.new()
	affix.id = &"life"
	affix.display_name = "Leben"
	affix.description = "+{w} Leben"
	affix.stat_key = Stats.StatKey.MAX_HP
	affix.step = 1.0
	_fill_tiers(affix, 3.0)
	return affix


func _tag_affix() -> TagDamageGearAffixDef:
	var affix := TagDamageGearAffixDef.new()
	affix.id = &"frost_damage"
	affix.display_name = "Frostschaden"
	affix.description = "+{w} % Frostschaden"
	affix.affected_tags = AbilityTag.Tag.FROST
	affix.step = 0.1
	_fill_tiers(affix, 1.0)
	return affix


func _count_affix() -> CountGearAffixDef:
	var affix := CountGearAffixDef.new()
	affix.id = &"extra_projectile"
	affix.display_name = "+1 Geschoss"
	affix.description = "+{w} Geschoss"
	affix.description_plural = "+{w} Geschosse"
	affix.kind = CountGearAffixDef.Kind.PROJECTILE
	affix.count = 1
	affix.extra_projectile_damage_percent = 50.0
	affix.angle_offset_deg = 12.0
	return affix


func test_a_stat_affix_with_six_ranges_is_valid() -> void:
	assert_eq(_stat_affix().validate(), [] as Array[String])


func test_the_range_of_a_tier_is_read_by_its_number_one_to_six() -> void:
	var affix := _stat_affix()

	assert_eq(affix.get_tier_range(6), Vector2(6.0, 15.0), "T6 = 2–5 mal Einheit 3")
	assert_eq(affix.get_tier_range(5), Vector2(12.0, 21.0), "T5 = 4–7 mal Einheit 3")
	assert_eq(affix.get_tier_range(1), Vector2(36.0, 45.0), "T1 = 12–15 mal Einheit 3")


func test_a_tier_outside_one_to_six_has_no_range() -> void:
	var affix := _stat_affix()

	assert_eq(affix.get_tier_range(0), Vector2.ZERO)
	assert_eq(affix.get_tier_range(7), Vector2.ZERO)


func test_an_affix_needs_id_name_and_a_description_with_its_value() -> void:
	var affix := _stat_affix()
	affix.id = &""
	affix.display_name = " "
	affix.description = "Leben"

	var problems := affix.validate()

	assert_has(problems, "id darf nicht leer sein.")
	assert_has(problems, "display_name darf nicht leer sein.")
	assert_has(problems, 'description braucht den Platzhalter "{w}".')


func test_a_tiered_affix_needs_exactly_six_ranges() -> void:
	var affix := _stat_affix()
	affix.tier_min_values.remove_at(0)

	assert_has(affix.validate(), "tier_min_values braucht 6 Werte (hat 5).")


func test_a_range_whose_minimum_is_above_its_maximum_is_rejected() -> void:
	var affix := _stat_affix()
	affix.tier_min_values[5] = 20.0

	assert_has(affix.validate(), "T6: Kleinstwert (20.0) liegt über dem Größtwert (15.0).")


func test_a_better_tier_must_not_be_weaker_than_the_tier_below() -> void:
	var affix := _stat_affix()
	affix.tier_max_values[0] = 30.0
	affix.tier_min_values[0] = 20.0

	assert_has(affix.validate(), "T1 darf nicht schwächer sein als T2.")


func test_the_step_must_be_positive() -> void:
	var affix := _stat_affix()
	affix.step = 0.0

	assert_has(affix.validate(), "step muss endlich und größer als 0 sein (ist 0.0).")


func test_a_tag_damage_affix_needs_a_tag_and_stays_within_the_damage_bonus() -> void:
	var affix := _tag_affix()
	assert_eq(affix.validate(), [] as Array[String])
	affix.affected_tags = 0
	affix.tier_max_values[0] = 250.0

	var problems := affix.validate()

	assert_has(problems, "affected_tags darf nicht leer sein.")
	assert_has(problems, "T1: Größtwert (250.0) liegt über 200.0.")


func test_a_target_damage_affix_needs_at_least_one_kind_of_target() -> void:
	var affix := TargetDamageGearAffixDef.new()
	affix.id = &"elite_boss_damage"
	affix.display_name = "Schaden gegen Elite und Bosse"
	affix.description = "+{w} % Schaden gegen Elite und Bosse"
	affix.step = 0.1
	_fill_tiers(affix, 1.0)

	assert_has(affix.validate(), "Mindestens eine Zielart muss gewählt sein.")

	affix.applies_to_elite = true
	affix.applies_to_boss = true
	assert_eq(affix.validate(), [] as Array[String])


func test_a_speed_affix_stays_at_or_below_one_hundred_percent() -> void:
	var affix := SpeedGearAffixDef.new()
	affix.id = &"projectile_speed"
	affix.display_name = "Geschosstempo"
	affix.description = "+{w} % Geschosstempo"
	affix.kind = SpeedGearAffixDef.Kind.PROJECTILE_SPEED
	affix.step = 0.1
	_fill_tiers(affix, 2.0)
	assert_eq(affix.validate(), [] as Array[String])
	affix.tier_max_values[0] = 120.0

	assert_has(affix.validate(), "T1: Größtwert (120.0) liegt über 100.0.")


func test_a_count_affix_has_no_tiers_and_a_fixed_count() -> void:
	var affix := _count_affix()

	assert_eq(affix.validate(), [] as Array[String])
	assert_false(affix.has_tiers())
	assert_true(_stat_affix().has_tiers())


func test_a_count_affix_rejects_tiers_a_count_below_one_and_a_projectile_without_angle() -> void:
	var affix := _count_affix()
	affix.tier_min_values.append(1.0)
	affix.count = 0
	affix.angle_offset_deg = 0.0

	var problems := affix.validate()

	assert_has(problems, "Ein Stückzahl-Affix hat keine Tiers.")
	assert_has(problems, "count muss mindestens 1 sein (ist 0).")
	assert_has(problems, "angle_offset_deg muss endlich und größer als 0 sein (ist 0.0).")


func test_a_count_affix_needs_a_plural_with_its_value() -> void:
	var affix := _count_affix()
	affix.description_plural = "Geschosse"

	assert_has(affix.validate(), 'description_plural braucht den Platzhalter "{w}".')
