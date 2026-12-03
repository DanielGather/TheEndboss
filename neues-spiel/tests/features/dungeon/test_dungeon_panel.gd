extends UiStateTestCase

# Neu (Wunsch von Daniel; PRD UI-Überarbeitung, Etappe 7): Ein Klick auf die Kachel eines freien
# Dungeons öffnet sein Detailfenster. Links: Fortschritt, die Stufenwahl mit Pfeilen (Wunsch von
# Daniel vom 21.11.2026: ◀ verringert, ▶ erhöht, ▶ erst, wenn die Stufe geschafft ist), die
# Modifikatoren, Stärke gegen Empfehlung mit Bewertung, die Vorbereitung und "Dungeon betreten".
# Rechts Reiter mit den Seiten der gewählten Stufe und "Alle Regeln". Ein gesperrter Dungeon zeigt
# auf der Kachel, was fehlt, und öffnet nichts. Der Knopf bittet um die Welt und merkt Dungeon und
# Stufe. Die Kacheln selbst: test_dungeon_tiles.gd.

const PanelScene = preload("res://src/features/dungeon/panel/dungeon_panel.tscn")

var _panel: DungeonPanel
var _crypt: DungeonDef
var _tower: DungeonDef
var _requested_scene: PackedScene = null
var _requested_start_at_once: bool = false


func before_each() -> void:
	super.before_each()
	_requested_scene = null
	_requested_start_at_once = false
	DungeonWorld.restart_dungeon_id = ""
	DungeonWorld.restart_tier = 0
	DungeonWorld.restart_modifier_ids = PackedStringArray()


func after_each() -> void:
	DungeonWorld.restart_dungeon_id = ""
	DungeonWorld.restart_tier = 0
	DungeonWorld.restart_modifier_ids = PackedStringArray()
	super.after_each()


## Startet das Spiel mit der Krypta und einem gesperrten Turm (Voraussetzung: Krypta Stufe 5) und
## baut das Fenster; `max_tier` ist die höchste Stufe der Krypta (0 = unbegrenzt).
func _build_panel(max_tier: int = 0, has_staff: bool = true) -> DungeonPanel:
	var real_dungeon := game_content.dungeon
	_crypt = real_dungeon.get_first_dungeon().duplicate() as DungeonDef
	_crypt.max_tier = max_tier
	_tower = DungeonConfigFixture.build_dungeon("tower")
	_tower.display_name = "Turm"
	_tower.sort_order = 99
	_tower.unlock_requirement = DungeonUnlockRequirement.new()
	_tower.unlock_requirement.dungeon_id = _crypt.id
	_tower.unlock_requirement.tier = 5
	var content := real_dungeon.duplicate() as DungeonContent
	content.dungeons = [_crypt, _tower] as Array[DungeonDef]
	var content_with_tower := game_content.duplicate() as GameContent
	content_with_tower.dungeon = content
	GameState.setup(content_with_tower, SaveService)
	var save_data := SaveData.create_new(content_with_tower)
	if has_staff:
		save_data = SaveFixture.with_staff(save_data, content_with_tower)
	start_game_with(save_data)

	_panel = PanelScene.instantiate() as DungeonPanel
	_panel.fullscreen_scene_requested.connect(_on_scene_requested)
	return add_child_autofree(_panel) as DungeonPanel


func _on_scene_requested(scene: PackedScene, starts_at_once: bool) -> void:
	_requested_scene = scene
	_requested_start_at_once = starts_at_once


## Bucht, dass diese Stufe geschafft ist (schaltet die nächste frei).
func _clear_tier(tier: int) -> void:
	assert_true(GameState.record_dungeon_result(_crypt, tier, true).is_ok)


## Öffnet das Detailfenster der Krypta (erste Kachel).
func _open_crypt() -> DungeonDetailWindow:
	_panel.get_tiles()[0].activated.emit()
	return _panel.get_detail_window()


func _crypt_bar() -> DungeonBar:
	return _open_crypt().get_bar()


func _tier_label_of(bar: DungeonBar) -> String:
	return (bar.get_node("%TierLabel") as Label).text


func test_a_fresh_character_starts_on_tier_one_and_cannot_go_higher_yet() -> void:
	_build_panel()

	var crypt_bar := _crypt_bar()

	assert_true(_panel.get_detail_window().is_open())
	assert_eq(crypt_bar.get_selected_tier(), 1)
	assert_eq(_tier_label_of(crypt_bar), "Stufe 1")
	assert_true(crypt_bar.get_tier_down_button().disabled)
	assert_true(crypt_bar.get_tier_up_button().disabled)
	assert_eq(crypt_bar.get_tier_up_button().tooltip_text, "Schaffe Stufe 1, um Stufe 2 zu öffnen.")
	assert_eq(crypt_bar.get_status_text(), "Noch keine Stufe geschafft")


func test_without_a_staff_with_a_skill_rune_the_dungeon_cannot_be_entered() -> void:
	# PRD Stäbe/Runen/Passivbaum 4.1: Der Knopf ist gesperrt und nennt den Grund.
	_build_panel(0, false)

	var crypt_bar := _crypt_bar()

	assert_true(crypt_bar.get_enter_button().disabled)
	var reason := "Lege einen Stab mit einer Fertigkeits-Rune ins aktive Raster."
	assert_eq(crypt_bar.get_start_block_text(), reason, "über dem Knopf (PRD GUI-Untermenüs P8)")
	assert_eq(crypt_bar.get_enter_button().tooltip_text, reason)


func test_with_a_staff_and_its_skill_rune_the_dungeon_can_be_entered() -> void:
	_build_panel()

	var crypt_bar := _crypt_bar()

	assert_false(crypt_bar.get_enter_button().disabled)
	assert_eq(crypt_bar.get_enter_button().tooltip_text, "")


func test_the_arrows_are_big_enough_to_hit() -> void:
	_build_panel()

	for button: Button in [_crypt_bar().get_tier_down_button(), _crypt_bar().get_tier_up_button()]:
		assert_gte(button.custom_minimum_size.x, 44.0)
		assert_gte(button.custom_minimum_size.y, 44.0)


func test_a_cleared_tier_opens_the_next_and_shows_the_best_tier() -> void:
	_build_panel()
	var crypt_bar := _crypt_bar()

	_clear_tier(1)

	crypt_bar = _panel.get_detail_window().get_bar()
	assert_false(crypt_bar.get_tier_up_button().disabled, "das Fenster aktualisiert sich")
	assert_eq(crypt_bar.get_tier_up_button().tooltip_text, "Eine Stufe schwerer")
	assert_eq(crypt_bar.get_status_text(), "Höchste Stufe: 1")


func test_the_arrows_step_up_to_the_highest_open_tier_and_back_down() -> void:
	_build_panel()
	_clear_tier(2)
	var crypt_bar := _crypt_bar()
	assert_eq(crypt_bar.get_selected_tier(), 2, "zuletzt gespielt")

	crypt_bar.get_tier_up_button().pressed.emit()

	assert_eq(crypt_bar.get_selected_tier(), 3)
	assert_eq(_tier_label_of(crypt_bar), "Stufe 3")
	assert_eq(
		(crypt_bar.get_node("%SelectedLabel") as Label).text,
		"Gewählt: Stufe 3 · höhere Drop-Chancen"
	)
	assert_true(crypt_bar.get_tier_up_button().disabled, "Stufe 3 ist noch nicht geschafft")
	crypt_bar.get_tier_down_button().pressed.emit()
	crypt_bar.get_tier_down_button().pressed.emit()
	assert_eq(crypt_bar.get_selected_tier(), 1)
	assert_true(crypt_bar.get_tier_down_button().disabled)
	assert_eq(crypt_bar.get_tier_down_button().tooltip_text, "")


func test_without_an_upper_limit_the_tiers_go_on_after_every_cleared_one() -> void:
	_build_panel()
	_clear_tier(41)
	var crypt_bar := _crypt_bar()

	crypt_bar.get_tier_up_button().pressed.emit()

	assert_eq(crypt_bar.get_selected_tier(), 42)
	assert_true(crypt_bar.get_tier_up_button().disabled)


func test_a_dungeon_with_an_upper_limit_stops_there() -> void:
	_build_panel(3)
	_clear_tier(3)

	var crypt_bar := _crypt_bar()

	assert_eq(crypt_bar.get_selected_tier(), 3)
	assert_true(crypt_bar.get_tier_up_button().disabled)
	assert_eq(crypt_bar.get_tier_up_button().tooltip_text, "Stufe 3 ist die höchste.")


func test_the_rating_is_shown_as_a_word_and_power_against_recommendation_as_a_bar() -> void:
	_build_panel()

	var crypt_bar := _crypt_bar()

	var rating_text := crypt_bar.get_rating_text()
	var words: Array[String] = ["Sehr schwer", "Schwer", "Angemessen", "Leicht"]
	var shows_a_word := false
	for word in words:
		shows_a_word = shows_a_word or rating_text.contains(word)
	assert_true(shows_a_word, rating_text)
	var power_bar := crypt_bar.get_node("%PowerBar") as ProgressBar
	assert_gt(power_bar.max_value, 0.0)
	assert_gt(power_bar.value, 0.0)


func test_a_locked_dungeon_says_on_its_tile_what_is_missing_and_opens_nothing() -> void:
	_build_panel()

	var tower_tile := _panel.get_tiles()[1]
	tower_tile.activated.emit()

	assert_string_contains(tower_tile.get_record_text(), "Gesperrt")
	assert_string_contains(tower_tile.get_record_text(), "Krypta")
	assert_string_contains(tower_tile.get_record_text(), "5")
	assert_true(tower_tile.is_locked)
	assert_false(_panel.get_detail_window().is_open())


func test_entering_asks_for_the_world_remembers_dungeon_and_tier_and_closes() -> void:
	_build_panel()
	_clear_tier(2)
	var crypt_bar := _crypt_bar()

	crypt_bar.get_enter_button().pressed.emit()

	assert_eq(_requested_scene, _panel.world_scene)
	assert_true(_requested_start_at_once, "ohne Start-Bildschirm")
	assert_eq(DungeonWorld.restart_dungeon_id, _crypt.id)
	assert_eq(DungeonWorld.restart_tier, 2)
	assert_false(_panel.get_detail_window().is_open())


func test_the_last_played_tier_is_selected_when_the_window_opens() -> void:
	_build_panel()
	_clear_tier(3)
	assert_true(GameState.record_dungeon_result(_crypt, 2, false).is_ok)

	assert_eq(_crypt_bar().get_selected_tier(), 2)


func test_a_refresh_keeps_the_tier_chosen_in_the_window() -> void:
	_build_panel()
	_clear_tier(3)
	_crypt_bar().get_tier_down_button().pressed.emit()

	GameState.stats_changed.emit()

	assert_eq(_panel.get_detail_window().get_bar().get_selected_tier(), 2)


func test_without_a_loaded_game_a_hint_replaces_the_tiles() -> void:
	_panel = PanelScene.instantiate() as DungeonPanel
	GameState.setup(game_content, SaveService)

	add_child_autofree(_panel)

	assert_eq(_panel.get_tiles().size(), 0)
	assert_true((_panel.get_node("%NotLoadedLabel") as Label).visible)


# Reiter und alle Regeln (PRD Fähigkeiten-Upgrades 11.1 und 17.21, PRD UI-Überarbeitung 5.3)


func test_the_tabs_are_the_pages_of_the_tier() -> void:
	_build_panel()
	var window := _open_crypt()
	var info := DungeonInfoSource.build(_crypt, 1)

	var expected: Array[String] = []
	for category in info.get_categories():
		if DungeonDetailWindow.TAB_CATEGORIES.has(category):
			expected.append(game_content.dungeon.info_ui.get_category_label(category))
	assert_gt(expected.size(), 1)
	assert_eq(window.get_tab_titles(), expected)


func test_the_tabs_follow_the_tier() -> void:
	_build_panel()
	_clear_tier(2)
	var window := _open_crypt()
	var last_tab := window.get_tab_titles().size() - 1
	window.select_tab(last_tab)

	window.get_bar().get_tier_up_button().pressed.emit()

	var info := DungeonInfoSource.build(_crypt, 3)
	var tab_categories: Array[InfoSection.Category] = []
	for category in DungeonDetailWindow.TAB_CATEGORIES:
		if info.get_categories().has(category):
			tab_categories.append(category)
	var expected: Array[String] = []
	for section in info.get_sections([tab_categories[last_tab]] as Array[InfoSection.Category]):
		expected.append(section.heading)
	assert_eq(window.get_selected_tab(), last_tab)
	assert_eq(window.get_info_panel().get_section_headings(), expected)


func test_all_rules_pins_the_whole_box_for_the_selected_tier() -> void:
	_build_panel()
	_clear_tier(2)
	var window := _open_crypt()

	window.get_rules_button().pressed.emit()

	var popup := _panel.get_info_popup()
	assert_not_null(popup)
	assert_true(popup.visible)
	assert_eq((popup.get_panel().get_node("%TitleLabel") as Label).text, "Krypta · Stufe 2")
	popup.get_close_button().pressed.emit()
	assert_false(popup.visible)


func test_the_window_wears_the_accent_of_the_dungeon() -> void:
	_build_panel()

	var window := _open_crypt()

	assert_eq((window.get_node("%Modal/%AccentLine") as ColorRect).color, _crypt.accent_color)
	assert_eq((window.get_node("%Modal/%TitleLabel") as Label).text, "Krypta")
