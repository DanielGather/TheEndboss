extends GutTest

# Neu (PRD Karten, Builds und Entwicklungen, Etappe A1): Prüfungen der neuen Kartenfelder, der
# Element-Wörter, der Plätze und des Mehr-Topfs.


func _option() -> AbilityUpgradeOption:
	var option := UpgradeRollFixture.option("card")
	option.effect.set("percent", 10.0)
	return option


func _real_abilities() -> DungeonAbilitiesConfig:
	return load("res://src/config/dungeon/dungeon_abilities.tres") as DungeonAbilitiesConfig


func _problems_of(problems: Array[String]) -> String:
	return " ".join(problems)


func test_a_plain_option_with_new_fields_is_valid() -> void:
	assert_eq(_option().validate(), [] as Array[String])


func test_the_element_count_must_be_between_zero_and_three() -> void:
	var option := _option()
	option.required_element_count = 4

	assert_false(option.validate().is_empty())


func test_a_tag_cannot_be_required_and_excluded() -> void:
	var option := _option()
	option.required_all_tags = AbilityTag.Tag.FIRE
	option.excluded_tags = AbilityTag.Tag.FIRE

	assert_false(option.validate().is_empty())


func test_a_template_needs_a_placeholder() -> void:
	var option := _option()
	option.label_template = "Macht"

	assert_false(option.validate().is_empty())


func test_element_words_need_adjective_and_area() -> void:
	var words := ElementCardWords.new()
	words.element = Element.Kind.FIRE

	assert_false(words.validate().is_empty())


func test_element_words_fill_the_template() -> void:
	var words := ElementCardWords.new()
	words.element = Element.Kind.LIGHTNING
	words.adjective = "Geladene"
	words.area = "Weites Feld"

	assert_eq(words.fill("{element_adjective} Macht"), "Geladene Macht")
	assert_eq(words.fill("{element_area}"), "Weites Feld")


func test_the_real_config_has_words_for_fire_frost_and_lightning() -> void:
	var abilities := _real_abilities()

	assert_eq(abilities.validate(), [] as Array[String])
	for element: Element.Kind in [Element.Kind.FIRE, Element.Kind.FROST, Element.Kind.LIGHTNING]:
		assert_not_null(abilities.get_card_words(element))


func test_a_template_without_words_is_reported() -> void:
	var abilities := _real_abilities().duplicate() as DungeonAbilitiesConfig
	abilities.card_words = []

	assert_string_contains(_problems_of(abilities.validate()), "card_words")


func test_the_slot_weights_and_the_resonance_are_checked() -> void:
	var pool := UpgradePoolConfig.new()
	assert_eq(pool.resonance_per_match, 0.25)
	assert_eq(pool.resonance_max_factor, 2.0)
	pool.resonance_max_factor = 0.5
	pool.free_weight_general = -1.0

	assert_gte(pool.validate().size(), 2)


func test_the_more_damage_limit_must_be_at_least_one() -> void:
	var limits := UpgradeLimits.new()
	assert_eq(limits.max_more_damage_factor, 3.0)
	limits.max_more_damage_factor = 0.5

	assert_false(limits.validate().is_empty())


func test_a_more_damage_effect_needs_a_positive_percent() -> void:
	var effect := MoreDamageEffect.new()
	effect.percent = 0.0

	assert_false(effect.validate().is_empty())
