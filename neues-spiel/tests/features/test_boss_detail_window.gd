extends BossDetailTestCase

# Neu (PRD UI-Überarbeitung, Etappe 6; Bedingungen aus PRD Boss-Bedingungen, Etappe 2): Ein Klick
# auf eine Kachel der Boss-Auswahl öffnet das Detailfenster des Bosses. Links: Bild, Bilanz, die
# Bedingungen zum Anhaken (frei ab dem ersten Sieg, anfangs keine), was sie erhöhen, Belohnung,
# Stärke gegen Ziel als Balken, Bewertung und "Kampf beginnen". Die Reiter rechts:
# test_boss_detail_window_tabs.gd. Echter Inhalt, Warlock: Gepanzert (+40 % Leben) und Wütend
# (+25 % Schaden) geben je +20 % Beute, zwei Bedingungen +1 Karte in "Gut".

const WARLOCK_ARENA_PATH: String = "res://src/features/boss_arena/boss_arena.tscn"
const DEATHKNIGHT_ARENA_PATH: String = "res://src/features/boss_arena/deathknight_arena.tscn"

# Öffnen und Kopf


func test_activating_a_tile_opens_the_window_of_that_boss() -> void:
	var window := _open_with(SaveData.create_new(game_content), 1)

	assert_true(window.is_open())
	assert_eq(_text(window, "Modal/%TitleLabel"), "Deathknight")


func test_the_window_shows_the_record_with_the_best_time() -> void:
	var records: Dictionary[String, BossRecord] = {
		"warlock": BossRecord.create(5, 2, 90000, 1, "0.1.0")
	}
	var window := _open_with(SaveData.create_new(game_content).with_boss_records(records))

	assert_eq(_text(window, "RecordLabel"), "Versuche: 5  ·  Siege: 2  ·  Bestzeit: 1:30")


func test_the_portrait_of_the_boss_moves_while_the_window_is_open() -> void:
	var window := _open_warlock()

	assert_eq(window.get_portrait().get_clip(), _panel.roster.get_entry("warlock").portrait)
	assert_true(window.get_portrait().playing)


func test_the_portrait_uses_the_zoom_of_the_detail_window() -> void:
	var window := _open_warlock()
	var entry := _panel.roster.get_entry("warlock")

	assert_eq(
		window.get_portrait().get_draw_scale(),
		entry.portrait_scale * _panel.ui_config.detail_portrait_zoom
	)


func test_the_window_wears_the_accent_of_the_boss() -> void:
	# Regel 14: Fensterkopf und Reiter-Strich in der Akzentfarbe (Warlock Violett).
	var window := _open_warlock()
	var accent := _panel.roster.get_entry("warlock").accent_color

	assert_eq((window.get_node("%Modal/%AccentLine") as ColorRect).color, accent)
	var marker_style := (window.get_node("%Tabs") as UiTabs).get_marker().get_theme_stylebox(
		&"panel"
	)
	assert_eq((marker_style as StyleBoxFlat).bg_color, accent)


func test_with_reduced_motion_the_portrait_stays_still() -> void:
	InterfaceService.apply_settings(InterfaceService.get_settings().with_reduce_motion(true))

	var window := _open_warlock()

	assert_false(window.get_portrait().playing)


# Bedingungen (links)


func test_before_the_first_win_the_conditions_are_shown_but_locked() -> void:
	var window := _open_warlock()

	var boxes := window.get_condition_boxes()
	assert_eq(boxes.size(), 6)
	for box in boxes:
		assert_true(box.disabled, box.text)
		assert_false(box.button_pressed, box.text)
	assert_eq(_text(window, "ConditionHintLabel"), _panel.ui_config.conditions_locked_text)
	assert_eq(_text(window, "RewardLabel"), "Belohnung: wie gewohnt")
	assert_string_contains(_text(window, "PowerLabel"), "Ziel: 150")
	assert_ne((window.get_node("%RatingBadge") as RatingBadge).get_text(), "")


func test_after_the_first_win_all_conditions_are_free_and_none_is_chosen() -> void:
	var window := _open_warlock(1)

	for box in window.get_condition_boxes():
		assert_false(box.disabled, box.text)
		assert_false(box.button_pressed, box.text)
	assert_eq(window.get_condition_boxes()[0].text, "🛡 Gepanzert  +20 %")
	assert_eq(_text(window, "ConditionHintLabel"), _panel.ui_config.conditions_hint)


func test_chosen_conditions_change_fight_reward_and_target_at_once() -> void:
	var window := _open_warlock(1)

	_toggle(window, 0)
	assert_eq(_text(window, "RewardLabel"), "Belohnung: +20 % Beute, +1 Karte zur Auswahl")
	_toggle(window, 1)

	assert_eq(_text(window, "ScalingLabel"), "Leben ×1,40  ·  Schaden ×1,25  ·  Tempo ×1,00")
	assert_eq(
		_text(window, "RewardLabel"),
		"Belohnung: +40 % Beute, +1 Karte zur Auswahl, Beute in Qualität Gut"
	)
	assert_almost_eq(_power_bar(window).max_value, 150.0 * 1.18 * 1.12, 0.01)
	assert_string_contains(_text(window, "PowerLabel"), "Ziel: 198")

	_toggle(window, 0)
	_toggle(window, 1)
	assert_eq(_text(window, "ScalingLabel"), "Leben ×1,00  ·  Schaden ×1,00  ·  Tempo ×1,00")
	assert_eq(_text(window, "RewardLabel"), "Belohnung: wie gewohnt")


func test_the_fight_takes_exactly_the_chosen_conditions_along() -> void:
	var window := _open_warlock(1)

	_toggle(window, 0)
	_toggle(window, 2)
	window.get_fight_button().pressed.emit()

	assert_eq(BossArena.selected_condition_ids, PackedStringArray(["armored", "hasty"]))


func test_each_boss_remembers_its_own_conditions() -> void:
	var records: Dictionary[String, BossRecord] = {
		"warlock": BossRecord.create(1, 1, 1000, 1, "", 1),
		"deathknight": BossRecord.create(1, 1, 1000, 1, "", 1),
	}
	var window := _open_with(SaveData.create_new(game_content).with_boss_records(records))
	_toggle(window, 3)
	window.close()

	_panel.get_tiles()[1].activated.emit()
	assert_false(window.get_condition_boxes()[3].button_pressed, "Deathknight: keine")
	window.close()
	_panel.get_tiles()[0].activated.emit()

	assert_true(window.get_condition_boxes()[3].button_pressed, "Warlock: gemerkt")


func test_the_effect_of_the_condition_under_the_mouse_is_shown() -> void:
	var window := _open_warlock()
	var box := window.get_condition_boxes()[0]

	box.mouse_entered.emit()
	assert_eq(
		_text(window, "ConditionHintLabel"), "Gepanzert: Boss und Ziele haben 40 % mehr Leben."
	)
	box.mouse_exited.emit()

	assert_eq(_text(window, "ConditionHintLabel"), _panel.ui_config.conditions_locked_text)


func test_the_power_bar_compares_power_and_target_in_the_color_of_the_rating() -> void:
	var window := _open_warlock()
	var view := BossTierView.build(
		game_content.boss_encounters[0],
		BossConditionSet.create(
			PackedStringArray(), game_content.boss_encounters[0].tiers, game_content.boss_affixes
		),
		game_content,
		GameState.get_final_stats(),
		_panel.ui_config,
		GameState.get_allocated_passive_node_list()
	)

	assert_eq(_power_bar(window).max_value, 150.0)
	assert_eq(_power_bar(window).value, 100.0)
	var fill := _power_bar(window).get_theme_stylebox(&"fill") as StyleBoxFlat
	assert_eq(fill.bg_color, view.rating_color)


func test_the_shown_power_leaves_out_the_talents() -> void:
	# Entscheidung mit Daniel (14.11.2026): Talente wirken im Boss-Kampf noch nicht, die Bewertung
	# rechnet ohne sie. Glutkraft (+10 % Schaden) ändert die Stärke hier also nicht.
	var mastery: Dictionary[StringName, AbilityMasteryProgress] = {
		&"fireball": AbilityMasteryProgress.create(&"fireball", 200, [0] as Array[int])
	}
	var window := _open_with(SaveData.create_new(game_content).with_ability_mastery(mastery))

	assert_string_starts_with(_text(window, "PowerLabel"), "Deine Stärke: 100 ")


# Kampf


func test_the_fight_button_asks_for_the_arena_of_its_boss_and_closes_the_window() -> void:
	var window := _open_with(SaveData.create_new(game_content), 1)
	watch_signals(_panel)

	window.get_fight_button().pressed.emit()

	assert_signal_emit_count(_panel, "fullscreen_scene_requested", 1)
	var requested: PackedScene = get_signal_parameters(_panel, "fullscreen_scene_requested")[0]
	assert_eq(requested.resource_path, DEATHKNIGHT_ARENA_PATH)
	assert_false(window.is_open())


func test_the_warlock_fight_asks_for_the_warlock_arena() -> void:
	var window := _open_warlock()
	watch_signals(_panel)

	window.get_fight_button().pressed.emit()

	var requested: PackedScene = get_signal_parameters(_panel, "fullscreen_scene_requested")[0]
	assert_eq(requested.resource_path, WARLOCK_ARENA_PATH)


func test_the_fight_button_has_the_focus_so_enter_starts_the_fight() -> void:
	# PRD GUI-Untermenüs P9: mit Stab, denn ein gesperrter Start legt den Fokus auf den ersten Reiter.
	var window := _open_with(
		SaveFixture.with_staff(SaveData.create_new(game_content), game_content)
	)

	assert_true(window.get_fight_button().has_focus())
	assert_eq(window.get_fight_button().text, "Kampf beginnen")


func test_opening_and_fighting_change_nothing_in_the_game_state() -> void:
	start_game_with(SaveData.create_new(game_content))
	var state_before := GameState.save_data
	_panel = add_child_autofree(BossSelectPanelScene.instantiate()) as BossSelectPanel

	_panel.get_tiles()[0].activated.emit()
	_panel.get_detail_window().get_fight_button().pressed.emit()

	assert_same(GameState.save_data, state_before)
	assert_eq(repository.saved_documents.size(), 0)
