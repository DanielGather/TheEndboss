extends DungeonInfoTestCase

# Neu (PRD Talentbäume der Zauber 9, Etappe 7): Regeln-Fenster und Enzyklopädie verdecken den Baum
# eines Zaubers, dessen Fertigkeits-Rune der Spieler nie hatte („???“), samt seinen Meisterkarten
# auf der Seite der Upgrades. Bekannt heißt dasselbe wie in der Zauber-Leiste (`TalentSpellEntry`).

const HIDDEN: Array[StringName] = [&"chain_lightning"]


func _build_hidden(hidden_ids: Array[StringName]) -> DungeonInfoData:
	var full := CharacterStats.compute_final_stats([] as Array[GridItemEntry], {}, _game_content)
	var weighted := DungeonStatCalc.compute_dungeon_stats(full, _game_content)
	return DungeonInfoBuilder.build(
		_game_content, _dungeon, 12, full, weighted, _list_ui, PackedStringArray(), hidden_ids
	)


func _headings(data: DungeonInfoData) -> Array[String]:
	var headings: Array[String] = []
	for section in data.get_sections([InfoSection.Category.TALENTS] as Array[InfoSection.Category]):
		headings.append(section.heading)
	return headings


func test_a_hidden_tree_keeps_its_place_but_shows_only_the_hidden_text() -> void:
	var texts := _game_content.dungeon.info_ui
	var data := _build_hidden(HIDDEN)

	assert_eq(
		_headings(data),
		(
			[
				texts.talents_heading,
				"Feuerball-Talente",
				texts.talent_tree_hidden_heading,
				"Pulsschlag-Talente",
				"Frostlanze-Talente",
				"Glutstrahl-Talente",
				"Glutgeister-Talente",
				"Runenmine-Talente",
			]
			as Array[String]
		)
	)
	assert_eq(
		_texts_of(data, texts.talent_tree_hidden_heading),
		[texts.talent_tree_hidden_text] as Array[String]
	)


func test_a_hidden_tree_does_not_reveal_its_talents_anywhere() -> void:
	var all_texts: Array[String] = []
	var data := _build_hidden(HIDDEN)
	for section in data.sections:
		all_texts.append(section.heading)
		for line in section.lines:
			all_texts.append(line.text)

	for name: String in [
		"Kettenblitz-Talente", "Wanderfunke", "Endlosfunke", "Weltendonner", "Sturmwand"
	]:
		assert_false(_any_contains(all_texts, name), "%s ist verdeckt" % name)
	assert_true(_any_contains(all_texts, "Lawine"), "der Pulsschlag bleibt lesbar")


func test_the_master_cards_of_a_hidden_tree_are_one_hidden_line_each() -> void:
	var texts := _game_content.dungeon.info_ui
	var lines := _texts_in(_build_hidden(HIDDEN), InfoSection.Category.UPGRADES)

	assert_eq(
		lines.count(texts.upgrade_hidden_card_text), 3, "Endlosfunke, Weltendonner, Sturmwand"
	)


func test_without_hidden_trees_nothing_changes() -> void:
	assert_eq(_headings(_build_hidden([] as Array[StringName])).size(), 8)


func test_unknown_spells_with_a_tree_are_the_hidden_ones() -> void:
	var content := load("res://src/config/game_content.tres") as GameContent
	var save := StaffStarter.ensure(SaveData.create_new(content), content)

	assert_eq(
		TalentSpellEntry.list_hidden_tree_ids(save, content),
		(
			[
				&"chain_lightning",
				&"pulse",
				&"frost_lance",
				&"ember_beam",
				&"ember_spirits",
				&"rune_mine",
			]
			as Array[StringName]
		),
		"jeder Zauber hat einen Baum (Etappe 12: Runenmine)"
	)
	var mastery := save.ability_mastery.duplicate()
	mastery[&"pulse"] = AbilityMasteryProgress.create(&"pulse", 5)
	assert_eq(
		TalentSpellEntry.list_hidden_tree_ids(save.with_ability_mastery(mastery), content),
		(
			[&"chain_lightning", &"frost_lance", &"ember_beam", &"ember_spirits", &"rune_mine"]
			as Array[StringName]
		)
	)
