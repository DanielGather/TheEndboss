extends DungeonWorldTestCase

# Neu (PRD 14 und Akzeptanzkriterien 22 bis 24): Die Welt baut die Auswahl aus dem
# Spielstand oder der Vormerkung des Dungeon-Fensters, spielt die gewählte Stufe (Gegnerwerte und
# Fortschritt), zeigt sie im HUD und im Ergebnis und startet "Nächste Stufe" als Neustart.


func before_each() -> void:
	super.before_each()
	DungeonWorld.restart_dungeon_id = ""
	DungeonWorld.restart_tier = 0


func after_each() -> void:
	DungeonWorld.restart_dungeon_id = ""
	DungeonWorld.restart_tier = 0
	super.after_each()


func _result_screen_of(world: DungeonWorld) -> DungeonResultScreen:
	return world.get_node("%ResultScreen") as DungeonResultScreen


func _book_progress(cleared_tier: int, selected_tier: int) -> void:
	if cleared_tier > 0:
		GameState.record_dungeon_result(dungeon, cleared_tier, true)
	GameState.record_dungeon_result(dungeon, selected_tier, false)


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


func test_a_new_game_starts_on_tier_one() -> void:
	var world := build_world(true, false)

	assert_eq(world._tier, 1)


func test_the_last_selected_tier_is_preselected_within_the_free_tiers() -> void:
	_book_progress(3, 4)

	var world := build_world(true, false)

	assert_eq(world._tier, 4)


func test_a_saved_tier_above_the_free_ones_is_clamped() -> void:
	_book_progress(1, 9)

	var world := build_world(true, false)

	assert_eq(world._tier, 2, "Stufe 1 geschafft: bis Stufe 2")


func test_a_chosen_tier_makes_the_enemies_stronger_by_the_tier_curve() -> void:
	_book_progress(2, 1)
	without_waves()
	var skeleton := game_content.dungeon.get_enemy("skeleton_melee")

	var world := _build_restarted_world(3)
	var spawned := spawn_enemy_scaled(world, "skeleton_melee")

	assert_almost_eq(spawned.hp, skeleton.hp * pow(1.18, 2.0), 0.001)


func spawn_enemy_scaled(world: DungeonWorld, enemy_id: String) -> DungeonEnemy:
	var scaled_def := world._enemy_scaling.scale(enemy_id, 0.0)
	return world.get_horde().spawn(scaled_def, Vector2.ZERO, seeded(1))


func test_the_hud_shows_dungeon_and_tier() -> void:
	_book_progress(1, 2)
	var world := build_world()

	var hud_label := (world.get_node("%Hud") as DungeonHud).get_node("%TierLabel") as Label

	assert_string_contains(hud_label.text, dungeon.display_name)
	assert_string_contains(hud_label.text, "Stufe 2")


func test_a_won_run_shows_the_cleared_tier_the_new_tier_and_the_next_button() -> void:
	no_enemies_in_the_waves()
	var world := build_world()

	win_the_run(world)

	var result_screen := _result_screen_of(world)
	assert_eq((result_screen.get_node("%TierOutcomeLabel") as Label).text, "Stufe geschafft")
	assert_eq(
		(result_screen.get_node("%TierUnlockedLabel") as Label).text, "Stufe 2 freigeschaltet!"
	)
	assert_string_contains((result_screen.get_node("%TierLabel") as Label).text, "Stufe 1")
	assert_true((result_screen.get_node("%NextTierButton") as Button).visible)


func test_a_lost_run_shows_no_next_tier() -> void:
	var world := build_world()

	give_up(world)

	var result_screen := _result_screen_of(world)
	assert_eq((result_screen.get_node("%TierOutcomeLabel") as Label).text, "Stufe nicht geschafft")
	assert_false((result_screen.get_node("%TierUnlockedLabel") as Label).visible)
	assert_false((result_screen.get_node("%NextTierButton") as Button).visible)


func test_clearing_a_lower_tier_again_unlocks_nothing_new() -> void:
	_book_progress(3, 1)
	no_enemies_in_the_waves()
	var world := build_world()

	win_the_run(world)

	assert_false((_result_screen_of(world).get_node("%TierUnlockedLabel") as Label).visible)
	assert_true(
		(_result_screen_of(world).get_node("%NextTierButton") as Button).visible,
		"Stufe 2 ist frei, also gibt es eine nächste"
	)


func test_next_tier_restarts_with_the_next_tier_selected() -> void:
	no_enemies_in_the_waves()
	var world := build_world()
	win_the_run(world)
	watch_signals(world)

	(_result_screen_of(world).get_node("%NextTierButton") as Button).pressed.emit()

	assert_signal_emitted(world, "restart_requested")
	var restarted := DungeonWorldScene.instantiate() as DungeonWorld
	restarted.content_override = build_content()
	restarted.opened_as_restart = true
	restarted.rng_override = seeded(4)
	add_child_autofree(restarted)
	restarted.set_process(false)
	assert_eq(restarted._tier, 2)
	assert_eq(DungeonWorld.restart_tier, 0, "vorgemerkt wird nur einmal gelesen")


func test_retry_restarts_the_same_tier() -> void:
	_book_progress(1, 2)
	var world := build_world()
	give_up(world)

	var restarted := DungeonWorldScene.instantiate() as DungeonWorld
	restarted.content_override = build_content()
	restarted.opened_as_restart = true
	restarted.rng_override = seeded(4)
	add_child_autofree(restarted)
	restarted.set_process(false)

	assert_eq(restarted._tier, 2)
