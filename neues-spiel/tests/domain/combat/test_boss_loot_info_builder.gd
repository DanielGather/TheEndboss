extends GutTest

# Wunsch von Daniel vom 20.11.2026 (Regel 12): Jeder Boss zeigt in seinen Regeln eine Seite
# „Beute“, damit man weiß, was dort droppen kann: die Item-Auswahl nach dem Sieg (Zahl der Teile
# und Qualität nach der Stufe, jedes mögliche Teil) und das Material (PRD_Beute_Fortschrittskette
# 4.5). Echte Configs: Warlock 2 Teile, auf Stufe 3 eins mehr in „Gut“; Material wie im PRD.

var _content: GameContent


func before_each() -> void:
	_content = SaveFixture.load_content()


func _build(boss_id: String, tier: int) -> DungeonInfoData:
	var info := DungeonInfoData.new()
	BossLootInfoBuilder.add_sections(info, _content.get_boss_encounter(boss_id), tier, _content)
	return info


func _texts_of(info: DungeonInfoData, heading: String) -> Array[String]:
	var texts: Array[String] = []
	var section := info.find_section(heading)
	assert_not_null(section, heading)
	if section == null:
		return texts
	for line in section.lines:
		texts.append(line.text)
	return texts


func _warlock_item_names() -> Array[String]:
	var names: Array[String] = []
	for drop in _content.get_boss_loot_table("warlock").drops:
		if drop.drop_chance > 0.0:
			names.append(_content.get_item(drop.item_id).display_name)
	return names


func test_the_warlock_lists_his_offer_and_every_item_that_can_drop() -> void:
	var items := _texts_of(_build("warlock", 1), "Beute-Auswahl")

	assert_eq(items[0], "Nach dem Sieg wählst du eins von 2 Teilen aus:")
	assert_eq(items.slice(1), _warlock_item_names())
	assert_gt(_warlock_item_names().size(), 2)


func test_a_higher_tier_offers_more_items_in_a_better_quality() -> void:
	var items := _texts_of(_build("warlock", 3), "Beute-Auswahl")

	assert_eq(items[0], "Nach dem Sieg wählst du eins von 3 Teilen aus:")
	assert_eq(items[1], "Auf dieser Stufe in der Qualität „Gut“.")


func test_the_material_shows_what_always_comes_and_what_has_a_chance() -> void:
	assert_eq(
		_texts_of(_build("warlock", 1), "Material nach dem Sieg"),
		(
			[
				"Kupferbarren – 10–15 Stück, immer",
				"Glutkohle – 3–5 Stück, immer",
				"Eisenerz – 2–3 Stück, mit 30 % Chance",
			]
			as Array[String]
		)
	)


func test_the_soul_shepherd_without_items_shows_only_his_material() -> void:
	var info := _build("soul_shepherd", 1)

	assert_null(info.find_section("Beute-Auswahl"))
	assert_has(_texts_of(info, "Material nach dem Sieg"), "Geisteressenz – 4–6 Stück, immer")


func test_every_boss_has_a_loot_page_and_the_lines_have_icons() -> void:
	for encounter in _content.boss_encounters:
		var info := _build(encounter.boss_id, 1)
		var categories := info.get_categories()
		assert_eq(categories, [InfoSection.Category.BOSS_LOOT] as Array[InfoSection.Category])
		var material := info.find_section("Material nach dem Sieg")
		assert_not_null(material, encounter.boss_id)
		assert_ne(material.lines[0].icon_ref, "", encounter.boss_id)
