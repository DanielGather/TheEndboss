extends UiStateTestCase

# Neu (PRD Berufungen und Passivbaum 5.4/5.5/5.9, Etappe 8): die Baum-Ansicht zu Meisterschaften und
# Sektor-Schwellen. Rechts neben dem Baum steht die Leiste der Meisterschaften (je Thema gesperrt,
# offen, gewählt oder ruhend; ein Klick wählt kostenlos), ein vergebener großer Knoten ohne Wahl
# seines Themas trägt ein Zeichen, je Sektor steht ein Zähler am Außenrand, und die Wert-Vorschau
# nennt Sektor-Schwellen, die ein Weg neu erreicht (wirken im Kampf, zählen nicht zur Stärke).

const PageScene = preload("res://src/features/passive_tree/passive_tree_page.tscn")


func _with(nodes: PackedStringArray, choices: Dictionary[String, String] = {}) -> SaveData:
	return SaveData.create_new(game_content).with_meta_progression(
		MetaProgressionState.create(100000).with_passive_nodes(nodes).with_passive_specializations(
			choices
		)
	)


func _path_to(node_ids: Array[String]) -> PackedStringArray:
	return SpecializationFixture.path_to(PassiveTree.build(game_content.passive_tree), node_ids)


func _open_page() -> PassiveTreePage:
	var page := add_child_autofree(PageScene.instantiate()) as PassiveTreePage
	page.size = Vector2(1600, 900)
	page.get_view().size = Vector2(1000, 600)
	page.get_view().reset_view()
	return page


func _card(page: PassiveTreePage, theme_id: String) -> Control:
	return (
		page.get_node("%SpecializationBar").find_child("Theme_" + theme_id, true, false) as Control
	)


func _state_text(page: PassiveTreePage, theme_id: String) -> String:
	return (_card(page, theme_id).find_child("State", true, false) as Label).text


func _option(page: PassiveTreePage, theme_id: String, option_id: String) -> Button:
	return _card(page, theme_id).find_child("Option_" + option_id, true, false) as Button


func _dungeon_only_option() -> PassiveSpecializationDef:
	for theme in game_content.passive_tree.specialization_themes:
		for option in theme.options:
			if option.dungeon_only:
				return option
	return null


# Leiste der Meisterschaften


func test_the_bar_has_a_card_for_each_of_the_eight_themes() -> void:
	start_game_with(_with(PackedStringArray()))
	var page := _open_page()

	for theme in game_content.passive_tree.specialization_themes:
		assert_not_null(_card(page, String(theme.id)), String(theme.id))
	assert_eq(game_content.passive_tree.specialization_themes.size(), 8)


func test_a_theme_without_notable_is_locked_and_says_why() -> void:
	start_game_with(_with(PackedStringArray()))
	var page := _open_page()

	assert_eq(_state_text(page, "angriff"), page.ui_config.specialization_locked_text)
	assert_true(_option(page, "angriff", "wuchtwurf").disabled)


func test_a_notable_opens_its_theme_for_a_choice() -> void:
	start_game_with(_with(_path_to(["glut:notable"] as Array[String])))
	var page := _open_page()

	var option := _option(page, "angriff", "wuchtwurf")

	assert_eq(_state_text(page, "angriff"), page.ui_config.specialization_open_text)
	assert_true(option.is_visible_in_tree())
	assert_false(option.disabled)
	assert_false(option.button_pressed)
	var wuchtwurf := game_content.passive_tree.find_specialization_theme(&"angriff").options[0]
	assert_string_contains(option.text, wuchtwurf.display_name)
	assert_string_contains(option.text, wuchtwurf.get_description())


func test_pressing_an_option_chooses_it_for_free() -> void:
	start_game_with(_with(_path_to(["glut:notable"] as Array[String])))
	var page := _open_page()
	var free_before := GameState.get_available_passive_points()

	_option(page, "angriff", "wuchtwurf").pressed.emit()

	assert_eq(
		GameState.get_passive_specialization_choices(),
		{"angriff": "wuchtwurf"} as Dictionary[String, String]
	)
	assert_eq(GameState.get_available_passive_points(), free_before)
	assert_true(_option(page, "angriff", "wuchtwurf").button_pressed)
	assert_string_contains(_state_text(page, "angriff"), "Wuchtwurf")


func test_the_chosen_card_lights_up_unless_motion_or_flashing_is_reduced() -> void:
	var settings_before := InterfaceService.get_settings()
	var brightness: Array[float] = []
	for settings: UiSettings in [
		settings_before.with_reduce_motion(false).with_reduce_flashing(false),
		settings_before.with_reduce_motion(true).with_reduce_flashing(false),
		settings_before.with_reduce_motion(false).with_reduce_flashing(true),
	]:
		InterfaceService.apply_settings(settings)
		start_game_with(_with(_path_to(["glut:notable"] as Array[String])))
		var page := _open_page()
		_option(page, "angriff", "wuchtwurf").pressed.emit()
		brightness.append(_card(page, "angriff").modulate.r)
		page.free()
	InterfaceService.apply_settings(settings_before)

	assert_gt(brightness[0], 1.0, "leuchtet")
	assert_eq(brightness[1], 1.0, "Animationen reduzieren")
	assert_eq(brightness[2], 1.0, "Blitzen verringern")


func test_a_locked_card_names_its_notables_also_over_its_header() -> void:
	start_game_with(_with(PackedStringArray()))
	var page := _open_page()

	var header := _card(page, "krit").find_child("Header", true, false) as Button

	assert_string_contains(header.tooltip_text, "Scharfes Auge")
	assert_eq(header.tooltip_text, _card(page, "krit").tooltip_text)


func test_a_choice_without_notable_rests_and_says_so() -> void:
	start_game_with(
		_with(PackedStringArray(), {"angriff": "wuchtwurf"} as Dictionary[String, String])
	)
	var page := _open_page()

	assert_eq(
		_state_text(page, "angriff"),
		page.ui_config.specialization_dormant_format.format({"name": "Wuchtwurf"})
	)


func test_an_option_that_only_works_in_the_dungeon_says_so() -> void:
	start_game_with(_with(PackedStringArray()))
	var page := _open_page()
	var option_def := _dungeon_only_option()
	var theme_id := ""
	for theme in game_content.passive_tree.specialization_themes:
		if theme.options.has(option_def):
			theme_id = String(theme.id)

	var option := _option(page, theme_id, String(option_def.id))

	assert_string_contains(option.text, page.ui_config.specialization_dungeon_only_text)


# Zeichen am großen Knoten


func test_an_allocated_notable_without_choice_carries_a_mark_until_chosen() -> void:
	start_game_with(_with(_path_to(["glut:notable"] as Array[String])))
	var page := _open_page()
	var marked := page.get_view().get_open_choice_ids()

	_option(page, "angriff", "wuchtwurf").pressed.emit()

	assert_eq(marked, PackedStringArray(["glut:notable"]))
	assert_eq(page.get_view().get_open_choice_ids(), PackedStringArray())


func test_the_info_box_of_a_notable_names_its_theme_and_the_open_choice() -> void:
	start_game_with(_with(_path_to(["glut:notable"] as Array[String])))
	var page := _open_page()

	var text := "\n".join(_lines_of(page.get_view(), "glut:notable"))

	assert_string_contains(
		text, page.ui_config.specialization_notable_format.format({"theme": "Angriff"})
	)
	assert_string_contains(text, page.ui_config.specialization_pending_text)


func _lines_of(view: PassiveTreeView, node_id: String) -> PackedStringArray:
	var texts := PackedStringArray()
	for line in view.build_tooltip_lines(node_id):
		texts.append(line.text)
	return texts


# Sektor-Schwellen: Wert-Vorschau und Zähler


func test_the_preview_names_a_sector_threshold_the_way_reaches() -> void:
	start_game_with(_with(PackedStringArray()))
	var page := _open_page()
	var config := game_content.passive_tree
	var tree := GameState.get_passive_tree()
	# Der erste große Knoten, dessen Weg vom Start eine Schwelle neu erreicht.
	var target_id := ""
	var reached: Array[PassiveZoneThresholdDef] = []
	for node in tree.get_nodes():
		var path := tree.path_to(PackedStringArray(), node.id)
		reached = PassiveZoneThresholds.get_newly_reached(
			config, [] as Array[PassiveNode], PassiveAllocation.find_nodes(tree, path)
		)
		if not reached.is_empty():
			target_id = node.id
			break
	assert_false(target_id.is_empty(), "ein Weg erreicht eine Schwelle")

	var text := "\n".join(_lines_of(page.get_view(), target_id))

	var bonus := reached[0].bonus
	var bonus_text := ", ".join(
		PassiveBonusText.build_lines(
			bonus.get_stats(), bonus.get_percent_stats(), page.ui_config.bonus_line_format
		)
	)
	assert_string_contains(text, bonus_text)
	assert_string_contains(text, page.ui_config.threshold_preview_note_text)


func test_the_sector_counter_names_points_reached_bonus_and_the_next_step() -> void:
	var config := game_content.passive_tree
	var ui_config := (
		load("res://src/config/meta/passive_tree_ui_config.tres") as PassiveTreeUiConfig
	)
	var nodes: Array[PassiveNode] = []
	for index in 25:
		var node := PassiveNode.create(
			"n%d" % index, PassiveNode.Kind.SMALL, "", Vector2.ZERO, null
		)
		node.zone = PassiveZone.Zone.DESTRUCTION
		nodes.append(node)
	var mixed := PassiveNode.create("m", PassiveNode.Kind.SMALL, "", Vector2.ZERO, null)
	mixed.zone = PassiveZone.Zone.DESTRUCTION_AGILITY
	nodes.append(mixed)

	var counters := PassiveSectorCounter.build_all(config, nodes, ui_config)

	var destruction := counters[PassiveZone.Zone.DESTRUCTION]
	assert_eq(destruction.reached_count, 2)
	assert_eq(destruction.step_count, 3)
	assert_string_contains(destruction.points_text, "25,5")
	assert_string_contains(destruction.next_text, "30")
	var agility := counters[PassiveZone.Zone.AGILITY]
	assert_eq(agility.reached_count, 0)
	assert_string_contains(agility.points_text, "0,5")
	assert_string_contains(agility.next_text, "10")


# Wunsch von Daniel, 05.12.2026: „1 Punkt“, aber „0,5 Punkte“.
func test_the_sector_counter_says_one_point_in_the_singular() -> void:
	var ui_config := PassiveTreeUiConfig.new()
	var whole := PassiveNode.create("w", PassiveNode.Kind.SMALL, "", Vector2.ZERO, null)
	whole.zone = PassiveZone.Zone.DESTRUCTION
	var mixed := PassiveNode.create("m", PassiveNode.Kind.SMALL, "", Vector2.ZERO, null)
	mixed.zone = PassiveZone.Zone.AGILITY_RESILIENCE
	var nodes: Array[PassiveNode] = [whole, mixed]

	var counters := PassiveSectorCounter.build_all(game_content.passive_tree, nodes, ui_config)

	assert_string_starts_with(counters[PassiveZone.Zone.DESTRUCTION].points_text, "1 Punkt")
	assert_false(counters[PassiveZone.Zone.DESTRUCTION].points_text.begins_with("1 Punkte"))
	assert_string_starts_with(counters[PassiveZone.Zone.AGILITY].points_text, "0,5 Punkte")
