extends UiStateTestCase

# Neu (PRD UI-Überarbeitung, Etappe 5): Die Boss-Auswahl zeigt oben eine Kachel je Boss: Bild
# (ruht, spielt bei Hover), Akzentfarbe, Name, höchste freie Stufe, Bilanz und die Bewertung der
# höchsten freien Stufe als Plakette. Ein Klick wählt den Boss; bis das Detailfenster kommt
# (Etappe 6), steht darunter seine Zeile mit Stufen und "Kampf beginnen". Beim Zeigen erscheinen
# die Kacheln nacheinander.

const BossSelectPanelScene = preload("res://src/features/boss_arena/boss_select_panel.tscn")


func after_each() -> void:
	InterfaceService.setup(InterfaceService.interface_config)
	super.after_each()


func _build_started_panel() -> BossSelectPanel:
	start_game_with(SaveData.create_new(game_content))
	return add_child_autofree(BossSelectPanelScene.instantiate()) as BossSelectPanel


func _motion() -> UiMotionConfig:
	return InterfaceService.interface_config.motion


func _visible_rows(panel: BossSelectPanel) -> Array[BossSelectRow]:
	var rows: Array[BossSelectRow] = []
	for row in panel.get_rows():
		if row.visible:
			rows.append(row)
	return rows


func test_there_is_one_tile_per_boss_in_the_order_of_the_content() -> void:
	var panel := _build_started_panel()

	var names: Array[String] = []
	for tile in panel.get_tiles():
		names.append(tile.get_name_text())

	var expected: Array[String] = []
	for encounter in game_content.boss_encounters:
		expected.append(encounter.display_name)
	assert_eq(names, expected)


func test_a_tile_shows_the_highest_free_tier_and_the_record() -> void:
	var panel := _build_started_panel()
	var tile := panel.get_tiles()[0]
	var encounter := game_content.boss_encounters[0]

	assert_eq(
		tile.get_tier_text(),
		panel.ui_config.tile_tier_format.format(
			{"tier": "1", "count": str(encounter.tiers.get_tier_count())}
		)
	)
	assert_eq(tile.get_record_text(), panel.ui_config.record_format % [0, 0])


func test_the_badge_rates_the_highest_free_tier() -> void:
	var panel := _build_started_panel()
	var encounter := game_content.boss_encounters[0]
	var view := BossTierView.build(
		encounter,
		GameState.get_highest_unlocked_boss_tier(encounter.boss_id),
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


func test_at_the_start_the_first_boss_is_chosen_and_only_its_row_shows() -> void:
	var panel := _build_started_panel()

	assert_true(panel.get_tiles()[0].is_selected)
	assert_false(panel.get_tiles()[1].is_selected)
	assert_eq(_visible_rows(panel), [panel.get_rows()[0]] as Array[BossSelectRow])


func test_activating_a_tile_chooses_that_boss_and_shows_its_row() -> void:
	var panel := _build_started_panel()

	panel.get_tiles()[1].activated.emit()

	assert_false(panel.get_tiles()[0].is_selected)
	assert_true(panel.get_tiles()[1].is_selected)
	assert_eq(_visible_rows(panel), [panel.get_rows()[1]] as Array[BossSelectRow])


func test_the_choice_stays_when_the_numbers_change() -> void:
	var panel := _build_started_panel()
	panel.get_tiles()[2].activated.emit()

	GameState.boss_records_changed.emit()

	assert_true(panel.get_tiles()[2].is_selected)
	assert_eq(_visible_rows(panel), [panel.get_rows()[2]] as Array[BossSelectRow])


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
