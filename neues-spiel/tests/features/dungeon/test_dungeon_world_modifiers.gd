extends DungeonWorldTestCase

# Neu (PRD_Dungeon_Skalierung 8.4, 9, 14.1 bis 14.3 und Akzeptanzkriterien 18 und 19): Modifikatoren
# des Dungeons gelten im Lauf (Figur, Gegner, Gegnergrenze); die Anzeige vor dem Lauf steht in
# test_dungeon_panel.gd; die Druckphase und eine feste Welle zeigen ihren Hinweis im HUD.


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


func _build_restarted_world(tier: int) -> DungeonWorld:
	DungeonWorld.restart_dungeon_id = dungeon.id
	DungeonWorld.restart_tier = tier
	var world := DungeonWorldScene.instantiate() as DungeonWorld
	world.content_override = build_content()
	world.opened_as_restart = true
	world.rng_override = seeded(4)
	add_child_autofree(world)
	world.set_process(false)
	return world


func test_a_tier_modifier_is_active_only_on_that_tier() -> void:
	var tier_override := ScalingFixture.build_tier_override(2)
	tier_override.add_modifiers = PackedStringArray(["fragile"])
	dungeon.tier_overrides = [tier_override] as Array[TierOverrideDef]
	GameState.record_dungeon_result(dungeon, 1, true)
	without_waves()

	var world_on_tier_two := _build_restarted_world(2)
	var world_on_tier_one := _build_restarted_world(1)

	assert_almost_eq(
		world_on_tier_two.get_player_vitals().max_hp, final_stats().max_hp.total * 0.8, 0.001
	)
	assert_eq(
		world_on_tier_one.get_player_vitals().max_hp, final_stats().max_hp.total, "Stufe 1 ohne"
	)


func test_a_chosen_modifier_is_active_in_the_run_and_is_read_only_once() -> void:
	without_waves()
	DungeonWorld.restart_modifier_ids = PackedStringArray(["fragile"])

	var world_with_choice := _build_restarted_world(1)
	var world_after_it := _build_restarted_world(1)

	assert_almost_eq(
		world_with_choice.get_player_vitals().max_hp, final_stats().max_hp.total * 0.8, 0.001
	)
	assert_eq(
		world_after_it.get_player_vitals().max_hp,
		final_stats().max_hp.total,
		"Die Wahl gilt nur für diesen Start"
	)
	assert_eq(DungeonWorld.restart_modifier_ids, PackedStringArray())


func test_a_run_that_ends_keeps_the_chosen_modifiers_for_a_repeat() -> void:
	no_enemies_in_the_waves()
	DungeonWorld.restart_modifier_ids = PackedStringArray(["swarm"])
	var world := _build_restarted_world(1)
	win_the_run(world)

	(world.get_node("%ResultScreen") as DungeonResultScreen).next_tier_requested.emit()

	assert_eq(DungeonWorld.restart_modifier_ids, PackedStringArray(["swarm"]))
	DungeonWorld.restart_modifier_ids = PackedStringArray()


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
