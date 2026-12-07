extends GutTest

# Neu (Enzyklopädie, Etappe 3): die Seiten, die es nur dort gibt, mit den echten Inhalten. Erwartete
# Werte stehen in den Configs (Glutkohle spart 3 Erz; Meisterwerk +20 %; Krit höchstens 100 %).

const CONFIG_PATH: String = "res://src/config/encyclopedia/encyclopedia_info_config.tres"

var _content: GameContent
var _texts: EncyclopediaInfoConfig


func before_all() -> void:
	_content = SaveFixture.load_content()
	_texts = load(CONFIG_PATH) as EncyclopediaInfoConfig


func _sections() -> Array[InfoSection]:
	var key_texts: Dictionary[StringName, String] = {&"blink": "Leertaste"}
	return EncyclopediaInfoBuilder.build(_content, _texts, key_texts)


func _lines(category: InfoSection.Category) -> Array[String]:
	var lines: Array[String] = []
	for section in _sections():
		if section.category != category:
			continue
		for line in section.lines:
			lines.append(line.text)
	return lines


func _assert_any_contains(category: InfoSection.Category, part: String) -> void:
	assert_string_contains("\n".join(_lines(category)), part)


func test_the_texts_are_valid() -> void:
	assert_eq(_texts.validate(), [] as Array[String])


func test_an_empty_text_is_rejected() -> void:
	var broken := _texts.duplicate() as EncyclopediaInfoConfig
	broken.bags_heading = ""
	broken.recipe_format = "{name}"

	# recipe_format braucht {name}, {inputs}, {stats} und {lock}.
	assert_eq(broken.validate().size(), 4, "ein leerer Text, drei fehlende Platzhalter")


func test_every_control_is_an_action_of_the_input_map() -> void:
	for action in _texts.controls:
		assert_true(InputMap.has_action(action), action)


func test_no_placeholder_stays_open_and_no_section_is_empty() -> void:
	for section in _sections():
		assert_gt(section.lines.size(), 0, section.heading)
		for line in section.lines:
			assert_false(line.text.contains("{"), line.text)


func test_the_controls_name_their_keys() -> void:
	assert_has(_lines(InfoSection.Category.FIRST_STEPS), "Leertaste: Blink")


func test_the_damage_meter_key_stands_under_first_steps() -> void:
	# PRD Damage-Meter A5/A9 (Etappe 8): Taste T blendet das Damage-Meter ein und aus.
	var key_texts: Dictionary[StringName, String] = {&"toggle_damage_meter": "T"}
	var lines: Array[String] = []
	for section in EncyclopediaInfoBuilder.build(_content, _texts, key_texts):
		for line in section.lines:
			lines.append(line.text)

	assert_has(lines, "T: Damage-Meter ein- und ausblenden")


# PRD GUI-Untermenüs P16: Jede Taste ist eine Zeile mit Taste und Wirkung (Tabelle), auch Esc.


func test_every_key_line_carries_its_key_and_its_effect() -> void:
	var key_texts: Dictionary[StringName, String] = {&"blink": "Leertaste", &"ui_cancel": "Esc"}
	var controls: InfoSection = null
	for section in EncyclopediaInfoBuilder.build(_content, _texts, key_texts):
		if section.heading == _texts.controls_heading:
			controls = section
	var keyed: Dictionary[String, String] = {}
	for line in controls.lines:
		if not line.key_text.is_empty():
			keyed[line.key_text] = line.key_effect
	assert_eq(keyed, {"Leertaste": "Blink", "Esc": "Pause, Fenster schließen"})
	assert_eq(controls.lines[0].key_text, "", "der Satz zur Maus steht ohne Taste darüber")


func test_esc_comes_from_the_input_map() -> void:
	assert_true(_texts.controls.has(&"ui_cancel"))
	assert_eq(InputActionText.get_key_text(&"ui_cancel"), "Esc")
	for line in _texts.controls_lines:
		assert_false(line.begins_with("Esc"), "Esc steht nicht mehr als Satz da")


func test_every_stat_has_its_start_and_cap() -> void:
	var lines := _lines(InfoSection.Category.CHARACTER_STATS)

	assert_has(
		lines,
		"Kritische Trefferchance: Chance auf einen kritischen Treffer. Anfangs 5 %, höchstens 100 %."
	)
	assert_has(lines, "Leben: Maximale Gesundheit. Anfangs 100.")


func test_every_recipe_stands_on_the_page_of_its_craft() -> void:
	var recipes_by_category: Dictionary[InfoSection.Category, Array] = {
		InfoSection.Category.SMELTING: _content.smelting_recipes,
		InfoSection.Category.JEWELCRAFTING: _content.jewelcrafting_recipes,
	}
	for category in recipes_by_category:
		for recipe: RecipeDef in recipes_by_category[category]:
			_assert_any_contains(
				category, "%s: " % _content.get_display_name(recipe.output_item_id)
			)


func test_no_recipe_names_a_level_or_xp_and_locked_ones_name_their_reason() -> void:
	for category: InfoSection.Category in [
		InfoSection.Category.SMELTING,
		InfoSection.Category.SMITHING,
		InfoSection.Category.JEWELCRAFTING,
	]:
		for line in _lines(category):
			assert_false(line.contains("Level"), line)
			assert_false(line.contains(" EP"), line)
			assert_false(line.contains("XP"), line)
	var smelting := _lines(InfoSection.Category.SMELTING)
	assert_has(smelting, "Kupferbarren: 10 Kupfererz")
	assert_has(smelting, "Eisenbarren: 10 Eisenerz · Schaffe Krypta Stufe 1")
	assert_has(smelting, "Mithril-Barren: 1 Mithril-Erz · Noch nicht verfügbar")


func test_the_smelter_explains_the_coal() -> void:
	_assert_any_contains(InfoSection.Category.SMELTING, "1 Stück spart 3 Erz")


func test_the_qualities_have_their_find_chance_and_bonus_and_no_crafting_chances() -> void:
	# Etappe 11: Qualität würfelt der Fund (`quality_config.tres`: Meisterwerk 4 %, +20 %; Normal
	# der Rest 60 %), nicht mehr das Herstellen.
	var lines := _lines(InfoSection.Category.QUALITY)

	assert_has(lines, "Meisterwerk: 4 % beim Fund · alle Werte +20 %")
	assert_has(lines, "Normal: 60 % beim Fund")
	assert_eq(
		lines.size(),
		ItemQuality.Tier.size() + _texts.quality_lines.size(),
		"die Regeln und je Stufe eine Zeile, sonst nichts"
	)
	_assert_any_contains(InfoSection.Category.QUALITY, "fallen im Dungeon und bei Bossen")
	for line in lines:
		assert_false(line.contains("Level"), line)
		assert_false(line.contains("Spätestens"), line)


func test_the_page_of_the_removed_upgrades_is_empty() -> void:
	assert_eq(_lines(InfoSection.Category.ITEM_UPGRADES), [] as Array[String])


# Item-Umbau Teil 2, Etappe 7: Die Seite der Schmiede baut der `ReforgeInfoBuilder` (mit der
# Werkbank); die Handwerks-Seiten hier haben keine Abschnitte mehr auf ihr.
func test_the_forge_page_comes_from_the_reforge_builder() -> void:
	assert_eq(_lines(InfoSection.Category.SMITHING), [] as Array[String])
	var first_lines: Array[String] = []
	for section in ReforgeInfoBuilder.build(_content):
		if not section.lines.is_empty():
			first_lines.append(section.lines[0].text)
	assert_true(first_lines[0].begins_with("Die Schmiede steht im Lager."))


func test_every_bag_and_station_is_explained() -> void:
	for item in _content.items:
		if item is BagItemDef or item is StationItemDef:
			_assert_any_contains(InfoSection.Category.INVENTORY, item.description)


func test_every_big_node_of_the_passive_tree_is_listed() -> void:
	for node in PassiveTree.build(_content.passive_tree).get_nodes():
		if node.kind in [PassiveNode.Kind.NOTABLE, PassiveNode.Kind.KEYSTONE]:
			_assert_any_contains(InfoSection.Category.PASSIVE_NODES, node.display_name)
		if node.kind == PassiveNode.Kind.KEYSTONE:
			_assert_any_contains(InfoSection.Category.PASSIVE_NODES, node.description)


# Wunsch von Daniel, 05.12.2026: „jedes Level 1 Punkt“, aber „2 Punkte“.
func test_the_level_rule_names_its_points_in_the_right_number() -> void:
	var content := _content.duplicate() as GameContent
	content.passive_tree = _content.passive_tree.duplicate() as PassiveTreeConfig
	for points: int in [1, 2]:
		content.passive_tree.points_per_level = points
		var texts: Array[String] = []
		for section in EncyclopediaInfoBuilder.build(content, _texts, {}):
			for line in section.lines:
				texts.append(line.text)
		var expected := "jedes Level 1 Punkt für" if points == 1 else "jedes Level 2 Punkte für"
		assert_string_contains("\n".join(texts), expected)


func test_the_small_nodes_of_a_cluster_list_every_variant() -> void:
	# Neu (PRD Stäbe/Runen/Passivbaum 7.4): Kleine Knoten wechseln sich ab und geben auch Effekte.
	_assert_any_contains(
		InfoSection.Category.PASSIVE_NODES, "6 kleine Knoten: je +0,02 Angriffsschaden"
	)
	_assert_any_contains(
		InfoSection.Category.PASSIVE_NODES,
		"6 kleine Knoten: je +0,5 % Schaden mit Geschossen oder +1 % Geschosstempo"
	)
	_assert_any_contains(
		InfoSection.Category.PASSIVE_NODES,
		"Großer Knoten Sammler: +2,5 Bewegungstempo, +10 % Aufsammelradius"
	)
