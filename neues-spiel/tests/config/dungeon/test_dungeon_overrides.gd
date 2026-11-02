extends GutTest

# Neu (PRD_Dungeon_Skalierung 4 und 10): die Prüfungen der Überschreibungen (`ConfigOverride`,
# `DungeonEnemyOverride`, `TierOverrideDef`) und die Prüfungen von `DungeonDef` und
# `DungeonContent` für Stufen, Überschreibungen und Verweise auf Gegner.


func _problems_of(config: Variant) -> String:
	return " ".join(config.validate())


func test_a_valid_override_has_no_problems() -> void:
	var scaling_override := ScalingFixture.build_hp_tier_override(
		ScalingFixture.build_exponential(1.12)
	)

	assert_eq(scaling_override.find_problems(), [] as Array[String])


func test_an_override_without_values_or_fields_is_reported() -> void:
	var scaling_override := EnemyScalingOverride.new()
	assert_string_contains(" ".join(scaling_override.find_problems()), "values fehlt")

	scaling_override.values = ScalingFixture.build_scaling()
	assert_string_contains(" ".join(scaling_override.find_problems()), "overridden_fields ist leer")


func test_a_typo_in_a_field_path_is_reported() -> void:
	var scaling_override := ScalingFixture.build_hp_tier_override(ScalingFixture.build_linear(0.1))
	scaling_override.overridden_fields = PackedStringArray(["hp.per_tir"])

	assert_string_contains(" ".join(scaling_override.find_problems()), 'Feld "hp.per_tir"')


func test_a_path_through_an_empty_link_is_reported() -> void:
	var values := ScalingFixture.build_scaling()
	values.damage = null
	var scaling_override := ScalingFixture.build_scaling_override(
		values, ["damage.per_tier"] as Array[String]
	)

	assert_string_contains(" ".join(scaling_override.find_problems()), 'Feld "damage.per_tier"')


func test_a_base_field_the_enemy_does_not_have_is_reported_with_the_target() -> void:
	var base_override := EnemyBaseOverride.new()
	base_override.arrow_damage = 3.0
	base_override.overridden_fields = PackedStringArray(["arrow_damage"])

	assert_eq(base_override.find_problems(), [] as Array[String], "ohne Ziel gültig")
	assert_string_contains(
		" ".join(base_override.find_problems(EnemyFixture.build_melee())), "am Ziel nicht"
	)
	assert_eq(base_override.find_problems(EnemyFixture.build_ranged()), [] as Array[String])


func test_a_dungeon_enemy_override_needs_an_id_and_at_least_one_part() -> void:
	var enemy_override := DungeonEnemyOverride.new()
	var problems := _problems_of(enemy_override)

	assert_string_contains(problems, "enemy_id fehlt")
	assert_string_contains(problems, "ändert nichts")

	enemy_override = ScalingFixture.build_enemy_override(
		"skeleton_melee", ScalingFixture.build_base_override(45.0)
	)
	assert_eq(enemy_override.validate(), [] as Array[String])


func test_a_tier_override_needs_a_tier_of_at_least_one_and_reports_its_parts() -> void:
	var tier_override := ScalingFixture.build_tier_override(0)
	tier_override.elite = EliteOverride.new()
	tier_override.enemy_overrides = [null] as Array[DungeonEnemyOverride]
	var problems := _problems_of(tier_override)

	assert_string_contains(problems, "tier muss mindestens 1")
	assert_string_contains(problems, "elite: values fehlt")
	assert_string_contains(problems, "enemy_overrides[0] fehlt")


func test_a_dungeon_checks_its_tier_range() -> void:
	var dungeon := DungeonConfigFixture.build_dungeon()
	dungeon.min_tier = 0
	assert_string_contains(_problems_of(dungeon), "min_tier")

	dungeon.min_tier = 5
	dungeon.max_tier = 3
	assert_string_contains(_problems_of(dungeon), "max_tier")

	dungeon.max_tier = 5
	assert_eq(dungeon.validate(), [] as Array[String], "min = max ist eine Stufe")
	dungeon.max_tier = 0
	assert_eq(dungeon.validate(), [] as Array[String], "0 = unbegrenzt")


func test_a_dungeon_knows_which_tiers_exist() -> void:
	var dungeon := DungeonConfigFixture.build_dungeon()
	dungeon.min_tier = 2
	dungeon.max_tier = 4

	assert_false(dungeon.has_tier(1))
	assert_true(dungeon.has_tier(2))
	assert_true(dungeon.has_tier(4))
	assert_false(dungeon.has_tier(5))
	dungeon.max_tier = 0
	assert_true(dungeon.has_tier(9999), "unbegrenzt")


func test_a_dungeon_needs_an_id_and_a_name() -> void:
	var dungeon := DungeonConfigFixture.build_dungeon()
	dungeon.id = ""
	dungeon.display_name = ""

	assert_string_contains(_problems_of(dungeon), "id fehlt")
	assert_string_contains(_problems_of(dungeon), "display_name fehlt")


func test_a_dungeon_reports_duplicate_enemy_overrides_and_duplicate_tiers() -> void:
	var dungeon := DungeonConfigFixture.build_dungeon()
	var base_a := ScalingFixture.build_enemy_override(
		"skeleton_melee", ScalingFixture.build_base_override(1.0)
	)
	var base_b := ScalingFixture.build_enemy_override(
		"skeleton_melee", ScalingFixture.build_base_override(2.0)
	)
	dungeon.enemy_overrides = [base_a, base_b] as Array[DungeonEnemyOverride]
	dungeon.tier_overrides = (
		[ScalingFixture.build_tier_override(3), ScalingFixture.build_tier_override(3)]
		as Array[TierOverrideDef]
	)
	dungeon.tier_overrides[0].scaling = ScalingFixture.build_hp_tier_override(
		ScalingFixture.build_linear(0.1)
	)
	dungeon.tier_overrides[1].scaling = ScalingFixture.build_hp_tier_override(
		ScalingFixture.build_linear(0.1)
	)
	var problems := _problems_of(dungeon)

	assert_string_contains(problems, 'doppelter Gegner "skeleton_melee"')
	assert_string_contains(problems, "doppelte Stufe 3")


func test_a_dungeon_finds_its_overrides() -> void:
	var dungeon := DungeonConfigFixture.build_dungeon()
	var enemy_override := ScalingFixture.build_enemy_override(
		"skeleton_melee", ScalingFixture.build_base_override(1.0)
	)
	var tier_override := ScalingFixture.build_tier_override(3)
	dungeon.enemy_overrides = [enemy_override] as Array[DungeonEnemyOverride]
	dungeon.tier_overrides = [tier_override] as Array[TierOverrideDef]

	assert_same(dungeon.find_enemy_override("skeleton_melee"), enemy_override)
	assert_null(dungeon.find_enemy_override("goblin_ranged"))
	assert_same(dungeon.find_tier_override(3), tier_override)
	assert_null(dungeon.find_tier_override(4))


func test_the_content_reports_an_enemy_override_for_an_unknown_enemy() -> void:
	var content := DungeonContentFixture.build_content()
	content.dungeons[0].enemy_overrides = (
		[ScalingFixture.build_enemy_override("ghost", ScalingFixture.build_base_override(1.0))]
		as Array[DungeonEnemyOverride]
	)

	assert_string_contains(_problems_of(content), 'enemy_overrides: Gegner "ghost" ist unbekannt')


func test_the_content_reports_an_enemy_override_of_a_tier_for_an_unknown_enemy() -> void:
	var content := DungeonContentFixture.build_content()
	var tier_override := ScalingFixture.build_tier_override(7)
	tier_override.enemy_overrides = (
		[ScalingFixture.build_enemy_override("ghost", ScalingFixture.build_base_override(1.0))]
		as Array[DungeonEnemyOverride]
	)
	content.dungeons[0].tier_overrides = [tier_override] as Array[TierOverrideDef]

	assert_string_contains(_problems_of(content), "Stufe 7")
	assert_string_contains(_problems_of(content), 'Gegner "ghost" ist unbekannt')


func test_the_content_reports_a_base_field_the_enemy_does_not_have() -> void:
	var content := DungeonContentFixture.build_content()
	var base_override := EnemyBaseOverride.new()
	base_override.arrow_damage = 3.0
	base_override.overridden_fields = PackedStringArray(["arrow_damage"])
	content.dungeons[0].enemy_overrides = (
		[ScalingFixture.build_enemy_override("skeleton_melee", base_override)]
		as Array[DungeonEnemyOverride]
	)

	assert_string_contains(_problems_of(content), 'enemy_overrides "skeleton_melee": base:')
	assert_string_contains(_problems_of(content), "am Ziel nicht")


func test_the_content_accepts_a_matching_enemy_override() -> void:
	var content := DungeonContentFixture.build_content()
	content.dungeons[0].enemy_overrides = (
		[
			ScalingFixture.build_enemy_override(
				"skeleton_melee", ScalingFixture.build_base_override(45.0)
			)
		]
		as Array[DungeonEnemyOverride]
	)

	assert_eq(content.validate(), [] as Array[String])


func test_the_content_needs_dungeons_with_unique_ids_and_the_global_scaling() -> void:
	var content := DungeonContentFixture.build_content()
	content.dungeons.append(DungeonConfigFixture.build_dungeon())
	assert_string_contains(_problems_of(content), 'doppelte Dungeon-ID "test_dungeon"')

	content = DungeonContentFixture.build_content()
	content.dungeons = [] as Array[DungeonDef]
	assert_string_contains(_problems_of(content), "dungeons ist leer")

	content = DungeonContentFixture.build_content()
	content.scaling = null
	content.director = null
	content.elite = null
	var problems := _problems_of(content)
	for expected_part: String in ["scaling fehlt", "director fehlt", "elite fehlt"]:
		assert_string_contains(problems, expected_part)


func test_the_content_reports_a_problem_of_a_dungeon_with_its_id() -> void:
	var content := DungeonContentFixture.build_content()
	content.dungeons[0].min_tier = 0

	assert_string_contains(_problems_of(content), 'Dungeon "test_dungeon": min_tier')


func test_the_first_dungeon_is_the_one_with_the_smallest_sort_order() -> void:
	var content := DungeonContentFixture.build_content()
	var later := DungeonConfigFixture.build_dungeon("later")
	later.sort_order = 5
	var earlier := DungeonConfigFixture.build_dungeon("earlier")
	earlier.sort_order = 2
	content.dungeons = [later, earlier] as Array[DungeonDef]

	assert_same(content.get_first_dungeon(), earlier)
	assert_same(content.get_dungeon("later"), later)
	assert_null(content.get_dungeon("nowhere"))
	content.dungeons = [] as Array[DungeonDef]
	assert_null(content.get_first_dungeon())
