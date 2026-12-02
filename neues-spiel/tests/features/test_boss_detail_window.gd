extends BossDetailTestCase

# Neu (PRD UI-Überarbeitung, Etappe 6; Stufen aus PRD Balancing-Leiter 7.4): Ein Klick auf eine
# Kachel der Boss-Auswahl öffnet das Detailfenster des Bosses. Links: Bild, Bilanz, Stufenwahl
# (offen ist eine Stufe über der höchsten geschafften, gewählt anfangs die höchste offene), was die
# Stufe erhöht, Affixe als Plaketten, Belohnung, Stärke gegen Ziel als Balken, Bewertung und
# "Kampf beginnen". Die Reiter rechts: test_boss_detail_window_tabs.gd. Echter Inhalt, Warlock:
# Stufe 3 = Gepanzert und Wütend, +1 Karte in "Gut".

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


# Stufen (links)


func test_a_new_character_can_only_choose_tier_one() -> void:
	var window := _open_warlock()

	var buttons := window.get_tier_buttons()
	assert_eq(buttons.size(), 4)
	assert_false(buttons[0].disabled)
	assert_true(buttons[0].button_pressed)
	assert_true(buttons[1].disabled)
	assert_eq(buttons[1].tooltip_text, "Sieg auf Stufe 1 öffnet Stufe 2.")
	assert_eq(window.get_affix_texts(), ["Keine Affixe: der Kampf wie gewohnt"] as Array[String])
	assert_eq(_text(window, "RewardLabel"), "Belohnung: wie gewohnt")
	assert_string_contains(_text(window, "PowerLabel"), "Ziel: 150")
	assert_ne((window.get_node("%RatingBadge") as RatingBadge).get_text(), "")


func test_after_tier_two_the_third_is_chosen_with_its_affixes_and_reward() -> void:
	var window := _open_warlock(2)

	assert_eq(window.get_selected_tier(), 3)
	assert_false(window.get_tier_buttons()[2].disabled)
	assert_true(window.get_tier_buttons()[3].disabled)
	assert_eq(window.get_affix_texts(), ["🛡 Gepanzert", "😡 Wütend"] as Array[String])
	assert_string_contains(window.get_affix_tooltips()[0], "Gepanzert: Boss und Ziele")
	assert_eq(
		_text(window, "RewardLabel"), "Belohnung: +1 Karte zur Auswahl, Beute in Qualität Gut"
	)


func test_choosing_a_tier_shows_it_and_the_fight_takes_it_along() -> void:
	var window := _open_warlock(2)

	window.get_tier_buttons()[1].pressed.emit()
	assert_eq(window.get_affix_texts(), ["🛡 Gepanzert"] as Array[String])
	assert_eq(_text(window, "RewardLabel"), "Belohnung: +1 Karte zur Auswahl")
	window.get_fight_button().pressed.emit()

	assert_eq(BossArena.selected_tier, 2)


func test_the_window_names_what_the_tier_raises() -> void:
	var window := _open_warlock(2)

	assert_eq(_text(window, "ScalingLabel"), "Leben ×1,85  ·  Schaden ×1,46  ·  Tempo ×1,06")
	window.get_tier_buttons()[0].pressed.emit()
	assert_eq(_text(window, "ScalingLabel"), "Leben ×1,00  ·  Schaden ×1,00  ·  Tempo ×1,00")


func test_the_power_bar_compares_power_and_target_in_the_color_of_the_rating() -> void:
	var window := _open_warlock()
	var view := BossTierView.build(
		game_content.boss_encounters[0],
		1,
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
