extends DungeonWorldTestCase

# Neu (Wunsch von Daniel): Ist die Stufe geschafft, fragt der Lauf "Endlos weiterspielen oder
# beenden". Weiterspielen: Der Lauf geht weiter, nur der Tod beendet ihn, die Druckphase beginnt
# und die Stufe zählt als geschafft. Beenden: Der Lauf endet als Sieg.


func _endless_world() -> DungeonWorld:
	dungeon.allows_endless_continuation = true
	no_enemies_in_the_waves()
	return build_world()


func _offer_of(world: DungeonWorld) -> EndlessOfferOverlay:
	return world.get_node("%EndlessOffer") as EndlessOfferOverlay


func test_a_won_run_asks_instead_of_ending() -> void:
	var world := _endless_world()

	win_the_run(world)

	assert_true(_offer_of(world).visible)
	assert_true(get_tree().paused, "der Lauf wartet auf die Antwort")
	assert_eq(world.get_run().get_phase(), DungeonRun.Phase.RUNNING)


func test_the_question_is_not_asked_before_the_stage_is_cleared() -> void:
	var world := _endless_world()

	play_frames(world, 10)

	assert_false(_offer_of(world).visible)


func test_finishing_ends_the_run_as_a_win() -> void:
	var world := _endless_world()
	win_the_run(world)

	_offer_of(world).finish_requested.emit()
	world.run_frame(FRAME_S)

	assert_false(_offer_of(world).visible)
	assert_false(get_tree().paused)
	assert_eq(world.get_run().get_phase(), DungeonRun.Phase.ENDED)
	assert_eq(world.get_run().get_ending(), DungeonRun.Ending.COMPLETED)


func test_continuing_keeps_the_run_going_past_the_end_condition_and_asks_only_once() -> void:
	var world := _endless_world()
	win_the_run(world)

	_offer_of(world).continue_requested.emit()
	for _second in 20:
		world.run_frame(1.0)

	assert_false(get_tree().paused)
	assert_false(_offer_of(world).visible)
	assert_eq(world.get_run().get_phase(), DungeonRun.Phase.RUNNING, "keine Bedingung mehr")
	assert_gt(world.get_run().get_elapsed_seconds(), 60.0)


func test_continuing_starts_the_overtime_with_its_banner() -> void:
	var world := _endless_world()
	win_the_run(world)

	_offer_of(world).continue_requested.emit()
	world.run_frame(FRAME_S)

	var overtime := world._enemy_scaling.get_overtime()
	assert_true(overtime.enabled)
	assert_almost_eq(overtime.start_at_sec, 60.0, 1.5)
	assert_eq((world.get_node("%Hud") as DungeonHud).get_banner_text(), overtime.banner_text)


func test_an_endless_run_that_ends_by_death_counts_the_stage_as_cleared() -> void:
	var world := _endless_world()
	win_the_run(world)
	_offer_of(world).continue_requested.emit()
	world.run_frame(FRAME_S)

	kill_the_player(world)
	wait_for_the_death(world)

	assert_eq(world.get_run().get_ending(), DungeonRun.Ending.DIED)
	var entry: DungeonProgressEntry = GameState.save_data.dungeon_progress[dungeon.id]
	assert_eq(entry.highest_cleared_tier, dungeon.min_tier)


func test_after_declining_nothing_asks_again() -> void:
	var world := _endless_world()
	win_the_run(world)
	_offer_of(world).finish_requested.emit()
	world.run_frame(FRAME_S)

	world.run_frame(FRAME_S)

	assert_false(_offer_of(world).visible)


func test_a_dungeon_that_does_not_allow_it_ends_at_once() -> void:
	dungeon.allows_endless_continuation = false
	no_enemies_in_the_waves()
	var world := build_world()

	win_the_run(world)

	assert_false(_offer_of(world).visible)
	assert_eq(world.get_run().get_phase(), DungeonRun.Phase.ENDED)


func test_the_overlay_uses_the_texts_of_the_config() -> void:
	var world := _endless_world()
	var overlay := _offer_of(world)

	assert_eq((overlay.get_node("%ContinueButton") as Button).text, "Endlos weiterspielen")
	assert_eq((overlay.get_node("%FinishButton") as Button).text, "Beenden")
	assert_eq((overlay.get_node("%Panel") as TitledPanel).title, "Geschafft!")
