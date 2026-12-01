extends UiStateTestCase

# Neu (PRD GUI-Untermenüs P3): Der Infokasten steht oben rechts neben dem Baum (gleiche Oberkante,
# höchstens 25 % der Seitenbreite Lücke) und zeigt den Fortschritt (Kills, nächster Rang) und die
# Umskill-Regel; ohne Auswahl steht darunter eine kleine Zeile zur Bedienung. Der gesperrte
# Bestätigen-Knopf nennt seinen Grund, die Kosten stehen daneben. Die Rang-Beschriftungen liegen
# auf einer abgedunkelten Spur, und die Dev-Knöpfe stecken in einer eingeklappten Debug-Zeile.
#
# Erwartete Werte aus dem echten Feuerball-Baum: Rang 1 ab 200 Kills, Umwählen kostet 1 Gold.

const TalentsScreenScene = preload("res://src/features/talents/talents_screen.tscn")
const FIREBALL: StringName = &"fireball"
const PAGE_SIZE := Vector2(1600.0, 1000.0)


func _with_fireball(kills: int, chosen: Array[int] = [], gold: int = 10) -> SaveData:
	var mastery: Dictionary[StringName, AbilityMasteryProgress] = {
		FIREBALL: AbilityMasteryProgress.create(FIREBALL, kills, chosen)
	}
	var save := SaveData.create_new(game_content).with_ability_mastery(mastery)
	return save.with_meta_progression(save.meta_progression.with_economy(EconomyState.create(gold)))


func _build_screen(is_debug_build: bool = false) -> TalentsScreen:
	var screen := TalentsScreenScene.instantiate() as TalentsScreen
	screen.is_debug_build = is_debug_build
	add_child_autofree(screen)
	screen.size = PAGE_SIZE
	return screen


func _node(screen: TalentsScreen, unique_name: String) -> Control:
	return screen.get_node("%" + unique_name) as Control


func _text(screen: TalentsScreen, unique_name: String) -> String:
	return str(_node(screen, unique_name).get(&"text"))


func test_the_detail_box_stands_next_to_the_tree_with_the_same_top_edge() -> void:
	start_game_with(_with_fireball(1200))
	var screen := _build_screen()
	await wait_frames(3)

	var panel := _node(screen, "DetailPanel").get_global_rect()
	var tree_top := _node(screen, "TreeTitleLabel").get_global_rect().position.y
	var glyph := _node(screen, "Glyph").get_global_rect()
	assert_almost_eq(panel.position.y, tree_top, 1.0, "gleiche Oberkante")
	var gap := panel.position.x - glyph.end.x
	assert_between(gap, 0.0, PAGE_SIZE.x * 0.25, "Lücke zwischen Baum und Kasten")


func test_without_a_selection_the_box_shows_progress_rule_and_a_small_hint() -> void:
	start_game_with(_with_fireball(50))
	var screen := _build_screen()
	var panel := _node(screen, "DetailPanel")

	for unique_name: String in ["KillsLabel", "NextRankBar", "NextRankLabel", "RespecHintLabel"]:
		assert_true(panel.is_ancestor_of(_node(screen, unique_name)), unique_name + " im Kasten")
		assert_true(_node(screen, unique_name).visible, unique_name)
	assert_eq(_text(screen, "NextRankLabel"), "Noch 150 Kills bis Rang 1")
	assert_string_contains(_text(screen, "RespecHintLabel"), "Umskillen kostet 1 Gold")
	assert_true(_node(screen, "PickHintLabel").visible)
	assert_eq(
		_text(screen, "PickHintLabel"), "Linksklick wählt ein Talent aus, Rechtsklick wählt es ab."
	)
	assert_false(_node(screen, "DetailTitleLabel").visible, "ohne Auswahl kein Talent")


func test_a_selection_shows_the_talent_below_the_progress() -> void:
	start_game_with(_with_fireball(200))
	var screen := _build_screen()

	screen.select_node(0, 1)

	assert_true(_node(screen, "DetailTitleLabel").visible)
	assert_string_contains(_text(screen, "DetailTitleLabel"), "Rang 1")
	assert_true(_node(screen, "KillsLabel").visible, "der Fortschritt bleibt")
	assert_false(_node(screen, "PickHintLabel").visible)


func test_the_hint_is_not_larger_than_the_detail_text() -> void:
	start_game_with(_with_fireball(200))
	var screen := _build_screen()

	var hint_size := _node(screen, "PickHintLabel").get_theme_font_size(&"font_size")
	var detail_size := _node(screen, "DetailDescriptionLabel").get_theme_font_size(&"font_size")
	assert_true(hint_size <= detail_size, "%d <= %d" % [hint_size, detail_size])


func test_the_confirm_button_names_why_it_is_disabled() -> void:
	start_game_with(_with_fireball(200))
	var screen := _build_screen()
	var button := _node(screen, "ConfirmButton") as Button

	assert_true(button.disabled)
	assert_eq(button.text, "Keine Änderungen")
	assert_false(_node(screen, "CostLabel").visible, "ohne Kosten keine Kostenzeile")

	screen.select_node(0, 1)

	assert_false(button.disabled)
	assert_eq(button.text, "Talente bestätigen")
	assert_false(_node(screen, "CostLabel").visible, "eine erste Wahl kostet nichts")


func test_missing_gold_stands_in_the_button_and_the_cost_beside_it() -> void:
	start_game_with(_with_fireball(200, [0] as Array[int], 0))
	var screen := _build_screen()
	var button := _node(screen, "ConfirmButton") as Button

	screen.select_node(0, 1)

	assert_true(button.disabled)
	assert_eq(button.text, "Es fehlen 1 Gold")
	assert_eq(_node(screen, "CostLabel").get_parent(), button.get_parent(), "neben dem Knopf")
	assert_true(_node(screen, "CostLabel").visible)
	assert_eq(_text(screen, "CostLabel"), "Kosten: 1 Gold · du hast 0")

	GameState.earn_gold(1)

	assert_false(button.disabled)
	assert_eq(button.text, "Talente bestätigen")
	assert_eq(_text(screen, "CostLabel"), "Kosten: 1 Gold · du hast 1")


func test_the_rank_labels_keep_their_contrast_on_any_background() -> void:
	var ui := load("res://src/config/mastery/mastery_ui_config.tres") as MasteryUiConfig
	for background: Color in [Color.WHITE, Color(0.9, 0.2, 0.1), Color.BLACK]:
		var track := background.lerp(
			Color(ui.rank_label_track_color, 1.0), ui.rank_label_track_color.a
		)
		assert_true(
			_contrast(ui.rank_label_color, track) >= 4.5, "auf %s" % background.to_html(false)
		)


func test_a_track_too_light_for_the_rank_labels_is_a_config_problem() -> void:
	var ui := MasteryUiConfig.new()
	assert_eq(ui.validate(), [] as Array[String])

	ui.rank_label_track_color = Color(0.0, 0.0, 0.0, 0.2)

	assert_eq(ui.validate().size(), 1)


func test_the_dev_tools_sit_in_a_collapsed_debug_row() -> void:
	start_game_with(_with_fireball(0))
	assert_false(_node(_build_screen(false), "DebugBox").visible, "nicht im Release-Build")

	var screen := _build_screen(true)
	assert_true(_node(screen, "DebugBox").visible)
	assert_false(_node(screen, "DevRow").visible, "eingeklappt")

	(_node(screen, "DevToggle") as Button).toggled.emit(true)

	assert_true(_node(screen, "DevRow").visible)


func _contrast(first: Color, second: Color) -> float:
	var first_luminance := first.srgb_to_linear().get_luminance()
	var second_luminance := second.srgb_to_linear().get_luminance()
	return (
		(maxf(first_luminance, second_luminance) + 0.05)
		/ (minf(first_luminance, second_luminance) + 0.05)
	)
