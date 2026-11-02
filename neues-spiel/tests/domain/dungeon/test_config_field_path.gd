extends GutTest

# Neu (PRD_Dungeon_Skalierung 4): Pfade zu Feldern einer Config mit Punkten, die Grundlage der
# Überschreibungen. Nur Felder aus dem Inspector (`@export`) zählen.


func test_a_single_name_is_a_field_of_the_root_itself() -> void:
	var elite := ScalingFixture.build_elite()

	assert_true(ConfigFieldPath.has_field(elite, "base_chance"))
	assert_same(ConfigFieldPath.find_owner(elite, "base_chance"), elite)
	assert_eq(ConfigFieldPath.get_leaf_name("base_chance"), "base_chance")


func test_a_path_leads_through_nested_resources() -> void:
	var scaling := ScalingFixture.build_scaling()

	assert_true(ConfigFieldPath.has_field(scaling, "hp.per_tier"))
	assert_same(ConfigFieldPath.find_owner(scaling, "hp.per_tier"), scaling.hp)
	assert_eq(ConfigFieldPath.get_leaf_name("hp.per_tier"), "per_tier")
	assert_true(ConfigFieldPath.has_field(scaling, "limits.move_speed_px_max"))


func test_a_path_can_end_inside_a_curve() -> void:
	var scaling := ScalingFixture.build_scaling()
	scaling.hp = ScalingFixture.build_stat(ScalingFixture.build_exponential(1.18))

	assert_true(ConfigFieldPath.has_field(scaling, "hp.per_tier.factor"))
	assert_false(
		ConfigFieldPath.has_field(scaling, "damage.per_tier.factor"),
		"Das ist keine Exponential-Kurve"
	)


func test_an_unknown_field_or_a_typo_is_not_a_field() -> void:
	var scaling := ScalingFixture.build_scaling()

	assert_false(ConfigFieldPath.has_field(scaling, "hpp.per_tier"))
	assert_false(ConfigFieldPath.has_field(scaling, "hp.per_tir"))
	assert_null(ConfigFieldPath.find_owner(scaling, "hpp.per_tier"))


func test_an_empty_link_or_a_non_resource_link_ends_the_path() -> void:
	var scaling := ScalingFixture.build_scaling()
	scaling.hp = null

	assert_false(ConfigFieldPath.has_field(scaling, "hp.per_tier"), "hp ist leer")
	assert_false(ConfigFieldPath.has_field(ScalingFixture.build_elite(), "base_chance.x"), "Zahl")


func test_a_field_that_is_not_in_the_inspector_is_not_a_field() -> void:
	var path_resolver := ResolvedValues.new()

	assert_false(ConfigFieldPath.has_field(path_resolver, "_origins"))
