extends UiStateTestCase

# Neu (PRD UI-Überarbeitung, Etappe 5): Die Boss-Auswahl zeigt eine Kachel je Boss: Bild (ruht,
# spielt bei Hover), Akzentfarbe, Name, bester Sieg (PRD Boss-Bedingungen), Bilanz und die
# Bewertung der Grundform als Plakette. Beim Zeigen erscheinen die Kacheln nacheinander.
# Ein Klick öffnet das Detailfenster (test_boss_detail_window.gd).

const BossSelectPanelScene = preload("res://src/features/boss_arena/boss_select_panel.tscn")


func after_each() -> void:
	InterfaceService.setup(InterfaceService.interface_config)
	super.after_each()


func _build_started_panel() -> BossSelectPanel:
	start_game_with(SaveData.create_new(game_content))
	return add_child_autofree(BossSelectPanelScene.instantiate()) as BossSelectPanel


func _motion() -> UiMotionConfig:
	return InterfaceService.interface_config.motion


func test_there_is_one_tile_per_boss_in_the_order_of_the_content() -> void:
	var panel := _build_started_panel()

	var names: Array[String] = []
	for tile in panel.get_tiles():
		names.append(tile.get_name_text())

	var expected: Array[String] = []
	for encounter in game_content.boss_encounters:
		expected.append(encounter.display_name)
	assert_eq(names, expected)


func test_a_tile_names_the_best_win_by_its_number_of_conditions() -> void:
	var expected: Dictionary[int, String] = {
		0: "Bedingungen gesperrt",
		1: "Bester Sieg: ohne Bedingung",
		2: "Bester Sieg: 1 Bedingung",
		3: "Bester Sieg: 2 Bedingungen",
		4: "Bester Sieg: 3+ Bedingungen",
	}
	for cleared_tier in expected:
		var records: Dictionary[String, BossRecord] = {}
		if cleared_tier > 0:
			records["warlock"] = BossRecord.create(1, 1, 1000, 1, "", cleared_tier)
		start_game_with(SaveData.create_new(game_content).with_boss_records(records))
		var panel := add_child_autofree(BossSelectPanelScene.instantiate()) as BossSelectPanel

		assert_eq(panel.get_tiles()[0].get_tier_text(), expected[cleared_tier])


func test_a_tile_shows_the_record() -> void:
	var panel := _build_started_panel()

	assert_eq(panel.get_tiles()[0].get_record_text(), panel.ui_config.record_format % [0, 0])


func test_the_badge_rates_the_fight_without_conditions() -> void:
	var panel := _build_started_panel()
	var encounter := game_content.boss_encounters[0]
	var view := BossTierView.build(
		encounter,
		BossConditionSet.create(PackedStringArray(), encounter.tiers, game_content.boss_affixes),
		game_content,
		GameState.get_final_stats(),
		panel.ui_config,
		GameState.get_allocated_passive_node_list()
	)

	var tile := panel.get_tiles()[0]

	assert_eq(tile.get_rating_text(), view.rating_word)
	assert_eq(tile.get_rating_color(), view.rating_color)


func test_a_tile_shows_the_portrait_and_accent_of_its_roster_entry() -> void:
	var panel := _build_started_panel()

	for tile_index in panel.get_tiles().size():
		var tile := panel.get_tiles()[tile_index]
		var entry := panel.roster.get_entry(game_content.boss_encounters[tile_index].boss_id)
		assert_eq(tile.get_portrait().get_clip(), entry.portrait, entry.boss_id)
		assert_eq(tile.get_portrait().get_draw_scale(), entry.portrait_scale, entry.boss_id)
		assert_eq(tile.get_accent_color(), entry.accent_color, entry.boss_id)


func test_hovering_a_tile_plays_its_portrait_and_leaving_stops_it() -> void:
	var panel := _build_started_panel()
	var tile := panel.get_tiles()[0]

	tile.mouse_entered.emit()
	assert_true(tile.get_portrait().playing)

	tile.mouse_exited.emit()
	assert_false(tile.get_portrait().playing)


func test_with_reduced_motion_the_portrait_stays_still() -> void:
	InterfaceService.apply_settings(InterfaceService.get_settings().with_reduce_motion(true))
	var panel := _build_started_panel()
	var tile := panel.get_tiles()[0]

	tile.mouse_entered.emit()

	assert_false(tile.get_portrait().playing)


func test_showing_the_panel_lets_the_tiles_appear_one_after_another() -> void:
	var panel := _build_started_panel()
	panel.visible = false

	panel.visible = true

	var tiles := panel.get_tiles()
	assert_lt(tiles[-1].modulate.a, 1.0, "die letzte Kachel kommt noch")
	var total_s := _motion().tile_appear_duration_s + _motion().tile_stagger_step_s * tiles.size()
	await wait_seconds(total_s + 0.1)
	for tile in tiles:
		assert_almost_eq(tile.modulate.a, 1.0, 0.001)
