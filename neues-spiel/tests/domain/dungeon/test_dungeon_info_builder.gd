extends DungeonInfoTestCase

# Neu (PRD Fähigkeiten-Upgrades 11 und 17.21 bis 24): Der Inhalt der Dungeon-Info-Box entsteht aus
# den Inhalten des Spiels: Endbedingung, Modifikatoren, Werte im Dungeon, Heilungsregeln mit
# Geisterbrand, Gegner mit ihrem Effekt, Elite-Chance und Affixe mit Beschreibung, die echten
# Drops mit Häufigkeit, Menge und Quelle, EXP-Orbs und die möglichen Upgrades.


func test_the_title_names_the_dungeon_and_the_tier() -> void:
	assert_eq(_build(3).title, "Krypta · Stufe 3")


func test_the_rules_name_the_end_condition_of_the_dungeon() -> void:
	var rules := _texts_of(_build(), "Regeln")

	assert_eq(rules[0], "Überlebe 5:00 Minuten")


func test_every_kind_of_end_condition_describes_itself() -> void:
	var texts := _game_content.dungeon.info_ui

	assert_eq(
		PlayerDeathEndCondition.new().describe(texts), "Endlos: Nur dein Tod beendet den Lauf"
	)
	assert_eq(DefeatAllEnemiesEndCondition.new().describe(texts), "Besiege alle Gegner")
	assert_eq(BossKilledEndCondition.new().describe(texts), "Besiege den Boss")


func test_modifiers_of_the_tier_are_listed_with_their_description() -> void:
	_dungeon = _dungeon.duplicate() as DungeonDef
	_dungeon.modifiers = PackedStringArray(["swarm"])

	var rules := _texts_of(_build(), "Regeln")

	assert_true(_any_contains(rules, "Schwarm: Mehr Gegner pro Sekunde"), str(rules))


func test_the_modifiers_the_player_can_switch_on_are_listed_with_their_loot_bonus() -> void:
	var rules := _texts_of(_build(), "Regeln")

	assert_true(_any_contains(rules, "Wählbar: Schwarm: Mehr Gegner pro Sekunde"), str(rules))
	assert_true(_any_contains(rules, "(Item-Menge +25 %, Drop-Chance gleich)"), str(rules))


func test_a_fixed_modifier_is_not_listed_a_second_time_as_selectable() -> void:
	_dungeon = _dungeon.duplicate() as DungeonDef
	_dungeon.modifiers = PackedStringArray(["swarm"])

	var rules := _texts_of(_build(), "Regeln")

	assert_false(_any_contains(rules, "Wählbar: Schwarm"), str(rules))


func test_the_values_in_the_dungeon_show_the_loss_through_the_weights() -> void:
	var stats := _texts_of(_build(), "Deine Werte im Dungeon")

	assert_eq(stats.size(), 1, "nur die Regeneration des Eisenhuts ändert sich")
	assert_string_contains(stats[0], "Lebensregeneration")
	assert_string_contains(stats[0], "im Dungeon")


func test_without_equipment_no_value_changes_and_the_section_is_left_out() -> void:
	assert_null(_build(12, false).find_section("Deine Werte im Dungeon"))


func test_the_loss_is_marked_as_a_disadvantage() -> void:
	var line := _build().find_section("Deine Werte im Dungeon").lines[0]

	assert_eq(line.tone, InfoLine.Tone.WORSE)


func test_the_healing_rules_state_the_cap_the_partial_abilities_and_ghostfire() -> void:
	var healing := _texts_of(_build(), "Heilung")

	assert_eq(healing[0], "Lebensraub heilt höchstens 2 % deines Lebens pro Sekunde.")
	assert_true(_any_contains(healing, "Feuerwelle"), str(healing))
	assert_true(_any_contains(healing, "nur teilweise"))
	assert_true(_any_contains(healing, "Geisterbrand: Treffer durch den Strahl"))
	assert_true(_any_contains(healing, "5 s"))
	assert_true(_any_contains(healing, "50 %"))


func test_with_lifesteal_switched_off_the_box_says_so() -> void:
	_game_content.dungeon.lifesteal_rules = _game_content.dungeon.lifesteal_rules.duplicate()
	_game_content.dungeon.lifesteal_rules.enabled = false

	var healing := _texts_of(_build(), "Heilung")

	assert_eq(healing, ["In diesem Dungeon wirkt kein Lebensraub."] as Array[String])


func test_every_affix_possible_on_the_tier_has_a_dot_in_its_color_and_a_description() -> void:
	var section := _build().find_section("Affixe")

	var affix_lines: Array[InfoLine] = []
	for line in section.lines:
		if line.has_swatch:
			affix_lines.append(line)
	assert_eq(section.category, InfoSection.Category.AFFIXES)
	assert_eq(affix_lines.size(), _game_content.dungeon.affixes.size())
	assert_string_contains(
		affix_lines[0].text, "Explosiv: Explodiert kurz nach dem Tod im Umkreis von 270"
	)
	assert_eq(affix_lines[0].swatch_color, _game_content.dungeon.affixes[0].color)


func test_an_affix_above_the_tier_is_left_out() -> void:
	var late := _game_content.dungeon.affixes[0].duplicate() as AffixDef
	late.id = "late"
	late.display_name = "Spät"
	late.min_tier = 50
	_game_content.dungeon.affixes = _game_content.dungeon.affixes.duplicate()
	_game_content.dungeon.affixes.append(late)

	assert_false(_any_contains(_texts_of(_build(12), "Affixe"), "Spät"))
	assert_true(_any_contains(_texts_of(_build(60), "Affixe"), "Spät"))


func test_a_new_affix_appears_without_a_change_in_the_code() -> void:
	var fresh := _game_content.dungeon.affixes[1].duplicate() as AffixDef
	fresh.id = "fresh"
	fresh.display_name = "Neu"
	fresh.description = "Ganz neu."
	_game_content.dungeon.affixes = _game_content.dungeon.affixes.duplicate()
	_game_content.dungeon.affixes.append(fresh)

	assert_true(_any_contains(_texts_of(_build(), "Affixe"), "Neu: Ganz neu."))


func test_the_config_texts_are_valid_and_the_affixes_have_descriptions() -> void:
	var content := _game_content.dungeon

	assert_eq(content.info_ui.validate(), [] as Array[String])
	assert_eq(content.drop_display.validate(), [] as Array[String])
	for affix in content.affixes:
		assert_false(affix.describe().is_empty(), affix.id)
		assert_false(affix.describe().contains("{"), "alle Platzhalter ersetzt: %s" % affix.id)


func test_a_template_without_its_placeholder_is_rejected() -> void:
	var texts := DungeonInfoUiConfig.new()
	texts.drop_line_format = "{item} fehlt der Rest"
	texts.close_button_text = ""

	var problems := " ".join(texts.validate())

	assert_string_contains(problems, "drop_line_format")
	assert_string_contains(problems, "close_button_text")


func test_the_firestorm_card_names_its_vulnerability_from_the_config() -> void:
	var percent := _game_content.dungeon.abilities.firestorm.vulnerability_percent
	var firestorm_texts := _texts_of(_build(), "Feuersturm")

	assert_true(
		firestorm_texts.has("Gegner im Wirbel: +%s %% Schaden" % int(percent)), str(firestorm_texts)
	)


# Neu (Blink im Dungeon, 15.11.2026, Regel 12): eine Karte auf der Seite der Fähigkeiten mit den
# Zahlen der echten BlinkConfig (250 weit, 5 s Abklingzeit, 0,2 s unverwundbar).


func test_blink_has_a_card_on_the_abilities_page_with_the_numbers_of_its_config() -> void:
	var section := _build().find_section("Blink (Leertaste)")

	assert_not_null(section)
	assert_eq(section.category, InfoSection.Category.ABILITIES)
	var text := " ".join(_texts_of(_build(), "Blink (Leertaste)"))
	assert_string_contains(text, "250 weit")
	assert_string_contains(text, "0,2 s unverwundbar")
	assert_string_contains(text, "Abklingzeit 5 s")


# Neu (Passivbaum, 15.11.2026, Regel 12): eine eigene Seite mit Level-Regel und Schlüsselknoten.


func test_the_passive_tree_has_its_own_page_with_the_level_rule_and_the_keystones() -> void:
	var data := _build()
	var intro := data.find_section("So funktioniert der Passivbaum")

	assert_not_null(intro)
	assert_eq(intro.category, InfoSection.Category.PASSIVE_TREE)
	assert_string_contains(" ".join(_texts_of(data, "So funktioniert der Passivbaum")), "1 EP")
	var keystones := " ".join(_texts_of(data, "Schlüsselknoten"))
	assert_string_contains(keystones, "Blinkfeuer: Nach jedem Blink sind deine nächsten 2")
	assert_string_contains(
		keystones,
		(
			"Glaskanone: Tauscht Leben gegen kritische Treffer. (+10 % Kritische Trefferchance,"
			+ " +40 % Kritischer Schaden, -40 % Leben)"
		)
	)
