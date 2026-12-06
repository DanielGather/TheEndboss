extends GutTest

# PRD_Beute_Fortschrittskette 16 ("keine unbekannten item_ids"): Eine Beute-Tabelle kennt die Items
# nicht; `GameContent.validate()` prüft sie wie die Gegner-Drops (bekannt, keine Ausrüstung) und
# dazu, dass jeder `pity_key` eine Regel hat. Ebenso den Hinweis beim ersten Eisenerz. Aufbau:
# `ContentFixture`; eine geladene `.tres` wird nie verändert.


func _content_with_elite_bonus(entry: LootEntryDef) -> GameContent:
	var content := ContentFixture.build_content()
	var loot := DungeonLootConfig.new()
	loot.elite_bonus_table = LootFixture.table([], [entry])
	content.dungeon.dungeons[0].loot = loot
	return content


func _content_with_boss_material(entry: LootEntryDef) -> GameContent:
	var content := ContentFixture.build_content()
	var encounter := BossEncounterConfig.new()
	encounter.material_loot = LootFixture.table([entry])
	content.boss_encounters = [encounter] as Array[BossEncounterConfig]
	return content


func test_a_known_material_with_a_known_pity_key_is_valid() -> void:
	var iron := LootFixture.entry("raw_ore_copper", 3.0)
	iron.pity_key = "crypt_iron_elite"

	assert_eq(_content_with_elite_bonus(iron).validate(), [] as Array[String])


func test_an_unknown_item_in_the_elite_bonus_is_a_problem() -> void:
	var problems := _content_with_elite_bonus(LootFixture.entry("does_not_exist")).validate()

	assert_eq(
		problems,
		(
			[
				(
					'dungeon: Dungeon "test_dungeon": elite_bonus_table: "does_not_exist" ist ein '
					+ "unbekanntes Item."
				)
			]
			as Array[String]
		)
	)


func test_a_pity_key_without_a_rule_is_a_problem() -> void:
	var entry := LootFixture.entry("raw_ore_copper", 3.0)
	entry.pity_key = "no_such_rule"

	var problems := _content_with_elite_bonus(entry).validate()

	assert_eq(problems.size(), 1, "Probleme: %s" % [problems])
	assert_string_contains(problems[0], 'pity_key "no_such_rule" hat keine Regel.')


func test_equipment_in_the_boss_material_is_a_problem() -> void:
	var problems := _content_with_boss_material(LootFixture.entry("gear_head")).validate()

	assert_has(
		problems,
		'Boss "warlock": material_loot: "gear_head" ist Ausrüstung; nur Rohstoffe können droppen.'
	)


func test_the_loot_feedback_is_required_and_needs_a_known_item() -> void:
	var content := ContentFixture.build_content()
	content.loot_feedback.first_iron_item_id = "does_not_exist"
	assert_has(content.validate(), 'loot_feedback: "does_not_exist" ist ein unbekanntes Item.')

	content.loot_feedback = null
	assert_has(content.validate(), "loot_feedback fehlt.")
