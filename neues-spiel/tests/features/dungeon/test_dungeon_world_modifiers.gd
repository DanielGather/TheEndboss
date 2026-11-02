extends DungeonWorldTestCase

# Neu (PRD_Dungeon_Skalierung 8.4, 9, 14.1 bis 14.3 und Akzeptanzkriterien 18 und 19): Modifikatoren
# des Dungeons gelten im Lauf (Figur, Gegner, Gegnergrenze) und stehen auf Karte und
# Start-Bildschirm;
# die Druckphase und eine feste Welle zeigen ihren Hinweis im HUD.


func _start_screen_of(world: DungeonWorld) -> DungeonStartScreen:
	return world.get_node("%StartScreen") as DungeonStartScreen


func _hud_of(world: DungeonWorld) -> DungeonHud:
	return world.get_node("%Hud") as DungeonHud


func test_the_fragile_modifier_lowers_the_max_hp_of_the_player_in_the_run_only() -> void:
	dungeon.modifiers = PackedStringArray(["fragile"])
	without_waves()
	var world := build_world()

	assert_almost_eq(world.get_player_vitals().max_hp, final_stats().max_hp.total * 0.8, 0.001)
	assert_eq(GameState.get_final_stats().max_hp.total, final_stats().max_hp.total)
	assert_eq(
		GameState.save_data.to_dict(),
		SaveData.create_new(game_content).to_dict(),
		"der Spielstand bleibt unberührt"
	)


func test_without_a_modifier_the_player_has_the_full_hp() -> void:
	without_waves()
	var world := build_world()

	assert_eq(world.get_player_vitals().max_hp, final_stats().max_hp.total)


func test_the_start_screen_lists_the_modifiers_with_their_description() -> void:
	dungeon.modifiers = PackedStringArray(["swarm", "fragile"])
	var world := build_world(true, false)

	var label := _start_screen_of(world).get_node("%ModifiersLabel") as Label

	assert_true(label.visible)
	assert_string_contains(label.text, "Modifikatoren")
	assert_string_contains(label.text, "Schwarm: Mehr Gegner pro Sekunde")
	assert_string_contains(label.text, "Zerbrechlich: Deine Figur hat 20 % weniger")


func test_the_start_screen_hides_the_line_without_modifiers() -> void:
	var world := build_world(true, false)

	assert_false((_start_screen_of(world).get_node("%ModifiersLabel") as Label).visible)


func test_the_card_of_the_dungeon_names_its_modifiers() -> void:
	dungeon.modifiers = PackedStringArray(["swarm"])
	var world := build_world(true, false)

	var card_text := _start_screen_of(world).get_dungeon_cards()[0].text

	assert_string_contains(card_text, "Modifikatoren: Schwarm")


func test_a_tier_modifier_is_active_only_on_that_tier() -> void:
	var tier_override := ScalingFixture.build_tier_override(2)
	tier_override.add_modifiers = PackedStringArray(["fragile"])
	dungeon.tier_overrides = [tier_override] as Array[TierOverrideDef]
	GameState.record_dungeon_result(dungeon, 1, true)
	without_waves()
	var world := build_world(true, false)
	assert_false((_start_screen_of(world).get_node("%ModifiersLabel") as Label).visible)

	_start_screen_of(world).selection_changed.emit(dungeon, 2)

	assert_true((_start_screen_of(world).get_node("%ModifiersLabel") as Label).visible)
	assert_almost_eq(world.get_player_vitals().max_hp, final_stats().max_hp.total * 0.8, 0.001)
	_start_screen_of(world).selection_changed.emit(dungeon, 1)
	assert_eq(world.get_player_vitals().max_hp, final_stats().max_hp.total, "Stufe 1 ohne")


func test_the_overtime_shows_its_banner_once_when_it_starts() -> void:
	var values := OvertimeConfig.new()
	values.enabled = true
	values.start_at_sec = 5.0
	values.banner_text = "Die Dunkelheit erwacht …"
	var overtime_override := OvertimeOverride.new()
	overtime_override.values = values
	overtime_override.overridden_fields = PackedStringArray(["enabled", "start_at_sec"])
	dungeon.overtime = overtime_override
	without_waves()
	var world := build_world()

	play_frames(world, 20)
	assert_eq(_hud_of(world).get_banner_text(), "", "vor dem Beginn kein Hinweis")

	for _second in 6:
		world.run_frame(1.0)
	assert_eq(_hud_of(world).get_banner_text(), "Die Dunkelheit erwacht …")


func test_a_wave_with_a_label_shows_it_when_it_begins() -> void:
	no_enemies_in_the_waves()
	dungeon.scripted_waves[1].label = "Horde!"
	var world := build_world()

	for _second in 31:
		world.run_frame(1.0)

	assert_eq(_hud_of(world).get_banner_text(), "Horde!")


func test_a_wave_without_a_label_shows_no_banner() -> void:
	no_enemies_in_the_waves()
	var world := build_world()

	for _second in 31:
		world.run_frame(1.0)

	assert_eq(_hud_of(world).get_banner_text(), "")


func test_a_banner_is_replaced_by_the_next_one() -> void:
	var hud_scene := load("res://src/features/dungeon/ui/dungeon_hud.tscn") as PackedScene
	var hud := hud_scene.instantiate() as DungeonHud
	add_child_autofree(hud)

	hud.show_banner("Erster")
	hud.show_banner("Zweiter")

	assert_eq(hud.get_banner_text(), "Zweiter")
