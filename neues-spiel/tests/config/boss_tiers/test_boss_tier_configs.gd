extends GutTest

# Neu (PRD Balancing-Leiter 7): Boss-Affixe und die Stufen der Bosse prüfen sich selbst; jeder
# Boss hat 4, Stufe 1 ist der Kampf wie bisher. `GameContent` meldet Affixe, die es nicht gibt.


func _affix(affix_id: String) -> BossAffixDef:
	var affix := BossAffixDef.new()
	affix.id = affix_id
	affix.display_name = "Test"
	affix.icon = "x"
	affix.description = "Test"
	return affix


func test_the_real_affix_pool_and_tier_files_are_valid() -> void:
	var pool := load("res://src/config/boss_tiers/boss_affixes.tres") as BossAffixPoolConfig
	assert_eq(pool.validate(), [] as Array[String])
	assert_eq(pool.affixes.size(), 6)
	for config in ResourceScan.load_all_of_class("res://src/config/boss_tiers", BossTierConfig):
		assert_eq(config.validate(), [] as Array[String], config.resource_path)


func test_every_boss_has_four_reward_levels_and_conditions_to_choose() -> void:
	# PRD Boss-Bedingungen: Die Auswahl baut auf beides, auch beim Archivar.
	var content := SaveFixture.load_content()

	for encounter in content.boss_encounters:
		var tiers := encounter.tiers
		assert_not_null(tiers, encounter.boss_id)
		assert_eq(tiers.get_tier_count(), 4, encounter.boss_id)
		assert_gte(tiers.condition_ids.size(), 3, "%s: genug für alle" % encounter.boss_id)
		assert_eq(tiers.hp_curve.evaluate(0), 1.0, "Stufe 1 wie bisher")
		assert_eq(tiers.damage_curve.evaluate(0), 1.0)
		assert_eq(tiers.speed_curve.evaluate(0), 1.0)


func test_the_archivist_promises_no_item_choice_he_does_not_have() -> void:
	# Er hat keine Beutetabelle, also auch keine Karten; seine Bedingungen geben nur Prozente.
	var content := SaveFixture.load_content()
	var tiers := content.get_boss_encounter("archivist").tiers

	assert_null(content.get_boss_loot_table("archivist"))
	for tier_def in tiers.tiers:
		assert_eq(tier_def.extra_offered_items, 0)
		assert_eq(tier_def.loot_quality, ItemQuality.Tier.NORMAL)
	assert_false(tiers.condition_ids.has("tenacious"), "er heilt sich nicht an Fehlschüssen")


func test_impatient_begins_after_two_and_a_half_minutes() -> void:
	var content := SaveFixture.load_content()
	var impatient := content.boss_affixes.get_affix("impatient")

	assert_eq(impatient.enrage_after_s, 150.0)
	assert_string_contains(impatient.description, "150 s")


func test_the_real_content_knows_the_affix_pool() -> void:
	var content := load("res://src/config/game_content.tres") as GameContent

	assert_not_null(content.boss_affixes)
	assert_eq(content.validate(), [] as Array[String])


func test_an_affix_needs_texts_and_sane_factors() -> void:
	var affix := BossAffixDef.new()
	affix.target_hp_multiplier = 0.0
	affix.player_healing_multiplier = 1.5
	affix.enrage_after_s = -1.0

	var problems := affix.validate()

	for expected: String in [
		"id fehlt.",
		"display_name fehlt.",
		"icon fehlt.",
		"description fehlt.",
		"target_hp_multiplier muss endlich und größer als 0 sein (ist 0.0).",
		"player_healing_multiplier muss zwischen 0.0 und 1.0 liegen (ist 1.5).",
		"enrage_after_s muss endlich und mindestens 0 sein (ist -1.0).",
	]:
		assert_true(problems.has(expected), expected)
	assert_eq(problems.size(), 7)


func test_the_pool_rejects_double_ids_and_finds_an_affix() -> void:
	var pool := BossAffixPoolConfig.new()
	pool.affixes = [_affix("a"), _affix("a"), _affix("b")] as Array[BossAffixDef]

	assert_eq(pool.validate(), ['Affix-ID "a" kommt mehrfach vor.'] as Array[String])
	assert_eq(pool.get_affix("b").id, "b")
	assert_null(pool.get_affix("c"))


func test_a_tier_config_needs_tiers_curves_and_a_target_power() -> void:
	var config := BossTierConfig.new()
	config.base_recommended_power = 0.0
	var doubled := BossTierDef.new()
	doubled.affix_ids = PackedStringArray(["a", "a", " "])
	config.tiers = [doubled] as Array[BossTierDef]

	var problems := config.validate()

	for expected: String in [
		'Stufe 1: Affix "a" steht doppelt auf der Stufe.',
		"Stufe 1: affix_ids enthält eine leere ID.",
		"hp_curve fehlt.",
		"damage_curve fehlt.",
		"speed_curve fehlt.",
		"base_recommended_power muss endlich und größer als 0 sein (ist 0.0).",
	]:
		assert_true(problems.has(expected), expected)
	config.tiers = [] as Array[BossTierDef]
	assert_true(config.validate().has("tiers braucht mindestens eine Stufe."))


func test_the_game_content_reports_an_affix_that_does_not_exist() -> void:
	var content := SaveFixture.load_content()
	var encounters: Array[BossEncounterConfig] = []
	for encounter in content.boss_encounters:
		encounters.append(encounter)
	var broken := encounters[0].duplicate() as BossEncounterConfig
	broken.tiers = broken.tiers.duplicate() as BossTierConfig
	var tier := BossTierDef.new()
	tier.affix_ids = PackedStringArray(["gibt_es_nicht"])
	broken.tiers.tiers = [tier] as Array[BossTierDef]
	encounters[0] = broken
	content.boss_encounters = encounters

	assert_true(
		content.validate().has(
			'Boss "%s", Stufe 1: Affix "gibt_es_nicht" gibt es nicht.' % broken.boss_id
		)
	)


func test_a_tier_cannot_offer_fewer_cards() -> void:
	var tier := BossTierDef.new()
	tier.extra_offered_items = -1

	assert_eq(
		tier.validate(), ["extra_offered_items muss mindestens 0 sein (ist -1)."] as Array[String]
	)


func test_the_real_tiers_reward_more_cards_and_better_quality() -> void:
	var tiers := load("res://src/config/boss_tiers/warlock_tiers.tres") as BossTierConfig

	assert_eq(tiers.get_tier(1).extra_offered_items, 0)
	assert_eq(tiers.get_tier(2).extra_offered_items, 1)
	assert_eq(tiers.get_tier(3).loot_quality, ItemQuality.Tier.GOOD)
	assert_eq(tiers.get_tier(4).extra_offered_items, 2)
