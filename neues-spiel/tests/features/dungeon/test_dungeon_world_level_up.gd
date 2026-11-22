extends DungeonWorldTestCase

# Neu (die Referenz hat keine Tests zu DungeonWorld.ts/LevelUpOverlay.tsx): Ein Level-up pausiert
# den Baum und zeigt das Overlay mit `upgrade_choices_per_level_up` Karten aus
# dem `UpgradeRoller`; eine Wahl (Klick, Enter oder `choose_upgrade`) gilt und setzt fort.
# Config aus `DungeonConfigFixture`: EXP-Schwellen 10, 15, 22.


func _overlay_of(world: DungeonWorld) -> LevelUpOverlay:
	return world.get_node("%LevelUpOverlay") as LevelUpOverlay


func test_a_level_up_pauses_and_shows_the_choices_of_the_config_in_the_overlay() -> void:
	without_waves()
	var world := build_world()
	watch_signals(world)

	world.gain_xp(10)

	assert_true(get_tree().paused)
	assert_eq(
		world.get_offered_choices().size(), game_content.dungeon.upgrade_pool.choices_per_level_up
	)
	assert_signal_emitted(world, "level_up_offered")
	var overlay := _overlay_of(world)
	assert_true(overlay.visible)
	var card_ids: Array[String] = []
	for card in overlay.get_cards():
		card_ids.append(card.get_option_id())
	var offered_ids: Array[String] = []
	for option in world.get_offered_choices():
		offered_ids.append(option.id)
	assert_eq(card_ids, offered_ids, "die Auswahl vom UpgradeRoller")


func test_a_level_up_plays_the_level_up_event_once() -> void:
	AudioTestHelper.install_probe([SoundEvent.Id.LEVEL_UP])
	without_waves()
	var world := build_world()

	world.gain_xp(10)

	assert_eq(AudioTestHelper.count_voices(SoundEvent.Id.LEVEL_UP), 1)
	AudioTestHelper.restore()


func test_rerolling_the_choices_plays_no_second_level_up_sound() -> void:
	AudioTestHelper.install_probe([SoundEvent.Id.LEVEL_UP])
	without_waves()
	var world := build_world()
	world.gain_xp(10)

	_overlay_of(world).reroll_requested.emit()

	assert_eq(AudioTestHelper.count_voices(SoundEvent.Id.LEVEL_UP), 1)
	AudioTestHelper.restore()


func test_a_level_up_without_a_file_for_the_event_plays_nothing() -> void:
	AudioTestHelper.install_probe([])
	without_waves()
	var world := build_world()

	world.gain_xp(10)

	assert_eq(AudioTestHelper.count_voices(SoundEvent.Id.LEVEL_UP), 0)
	AudioTestHelper.restore()


func test_the_overlay_runs_while_the_world_is_paused() -> void:
	without_waves()
	var world := build_world()

	world.gain_xp(10)

	assert_true(_overlay_of(world).can_process())
	assert_false(world.can_process())


func test_choosing_an_upgrade_applies_it_and_resumes() -> void:
	without_waves()
	var world := build_world()
	watch_signals(world)
	world.gain_xp(10)
	var chosen := world.get_offered_choices()[0]

	world.choose_upgrade(chosen.id)

	assert_false(get_tree().paused)
	assert_eq(world.get_run().get_leveling().get_chosen_upgrade_ids(), [chosen.id] as Array[String])
	assert_signal_emitted(world, "run_resumed")
	assert_eq(world.get_offered_choices().size(), 0)
	assert_false(_overlay_of(world).visible)


func test_a_click_on_a_card_chooses_its_upgrade() -> void:
	without_waves()
	var world := build_world()
	world.gain_xp(10)
	var expected_id := world.get_offered_choices()[1].id
	_overlay_of(world).advance(10000.0)

	_overlay_of(world).get_cards()[1].get_button().pressed.emit()

	assert_eq(
		world.get_run().get_leveling().get_chosen_upgrade_ids(), [expected_id] as Array[String]
	)
	assert_false(get_tree().paused)


func test_enter_on_the_focused_card_chooses_it() -> void:
	without_waves()
	var world := build_world()
	world.gain_xp(10)
	(world.get_node("%LevelUpOverlay") as LevelUpOverlay).advance(10000.0)
	var expected_id := world.get_offered_choices()[0].id
	var enter := InputMap.action_get_events(&"ui_accept")[0].duplicate() as InputEventKey

	enter.pressed = true
	get_viewport().push_input(enter)
	var release := enter.duplicate() as InputEventKey
	release.pressed = false
	get_viewport().push_input(release)

	assert_eq(
		world.get_run().get_leveling().get_chosen_upgrade_ids(), [expected_id] as Array[String]
	)


func test_every_level_of_a_big_xp_gain_gets_its_own_choice_with_its_level() -> void:
	without_waves()
	var world := build_world()
	watch_signals(world)
	world.gain_xp(25)
	var prompt := _overlay_of(world).get_node("%PromptLabel") as Label
	assert_string_contains(prompt.text, "Level 2")

	world.choose_upgrade(world.get_offered_choices()[0].id)

	assert_true(get_tree().paused, "das zweite Level-up")
	assert_string_contains(prompt.text, "Level 3")
	assert_signal_emit_count(world, "level_up_offered", 2)
	assert_signal_not_emitted(world, "run_resumed")


func test_without_pause_on_level_up_the_tree_keeps_running_and_the_overlay_still_works() -> void:
	without_waves()
	config.pause_on_level_up = false
	var world := build_world()

	world.gain_xp(10)

	assert_false(get_tree().paused)
	assert_eq(
		world.get_offered_choices().size(), game_content.dungeon.upgrade_pool.choices_per_level_up
	)
	assert_true(_overlay_of(world).can_process(), "sonst nähme es keine Wahl an")


func test_no_pause_menu_while_a_level_up_waits() -> void:
	without_waves()
	var world := build_world()
	world.gain_xp(10)

	world.pause()

	assert_false(world.is_paused())


func test_the_chosen_upgrades_appear_in_the_upgrade_bar_with_their_stage() -> void:
	without_waves()
	var world := build_world()
	var bar := world.get_node("%UpgradeBar") as UpgradeBar
	assert_eq(bar.get_entries().size(), 0)

	for pick in 2:
		world.gain_xp(world.get_run().get_leveling().get_xp_threshold())
		world.choose_upgrade("glowing_power")

	assert_true(bar.visible)
	assert_eq(bar.get_entries().size(), 1)
	assert_eq(bar.get_entries()[0].get_stack_text(), "2")


func test_the_upgrade_bar_hides_while_a_choice_waits() -> void:
	without_waves()
	var world := build_world()

	world.gain_xp(10)

	assert_false((world.get_node("%UpgradeBar") as UpgradeBar).visible)


func test_ember_heart_heals_on_the_pick_and_raises_the_regeneration_not_the_maximum() -> void:
	without_waves()
	var world := build_world()
	var max_hp := world.get_player_vitals().max_hp
	world.get_player_vitals().hp = max_hp * 0.2
	world.gain_xp(world.get_run().get_leveling().get_xp_threshold())

	world.choose_upgrade("ember_heart")

	assert_almost_eq(world.get_player_vitals().hp, max_hp * 0.2 + max_hp * 0.8 * 0.25, 0.001)
	assert_eq(world.get_player_vitals().max_hp, max_hp, "kein zusätzliches maximales Leben")
	assert_almost_eq(world._hp_regen, final_stats().hp_regen.total + 0.2, 0.0001)


func test_the_exp_filler_gives_exp_on_the_pick() -> void:
	without_waves()
	var world := build_world()
	world.gain_xp(world.get_run().get_leveling().get_xp_threshold())
	var xp_before := world.get_run().get_leveling().get_xp()

	world.choose_upgrade("filler_exp")

	assert_gt(world.get_run().get_leveling().get_xp(), xp_before)


func test_a_reroll_offers_new_cards_and_uses_up_one_attempt() -> void:
	without_waves()
	var world := build_world()
	world.gain_xp(10)
	var pool_config := game_content.dungeon.upgrade_pool
	var used_before := world.get_run().get_leveling().get_upgrades().rerolls_used

	_overlay_of(world).reroll_requested.emit()

	assert_eq(world.get_run().get_leveling().get_upgrades().rerolls_used, used_before + 1)
	assert_eq(world.get_offered_choices().size(), pool_config.choices_per_level_up)
	assert_eq(_overlay_of(world).get_cards().size(), pool_config.choices_per_level_up)
	assert_true(get_tree().paused, "das Level-up bleibt offen")


func test_a_reroll_does_not_count_as_another_level_up_for_the_pity() -> void:
	without_waves()
	var world := build_world()
	world.gain_xp(10)
	var upgrades := world.get_run().get_leveling().get_upgrades()
	var pity_after_first_offer := upgrades.pity_counter

	_overlay_of(world).reroll_requested.emit()
	_overlay_of(world).reroll_requested.emit()

	assert_eq(upgrades.pity_counter, pity_after_first_offer)


func test_no_reroll_is_possible_once_all_attempts_are_used() -> void:
	without_waves()
	var world := build_world()
	world.gain_xp(10)
	var upgrades := world.get_run().get_leveling().get_upgrades()
	upgrades.rerolls_used = game_content.dungeon.upgrade_pool.rerolls_per_run
	var offered_before := world.get_offered_choices()

	_overlay_of(world).reroll_requested.emit()

	assert_eq(upgrades.rerolls_used, game_content.dungeon.upgrade_pool.rerolls_per_run)
	assert_eq(world.get_offered_choices(), offered_before)


func test_the_reroll_button_shows_the_attempts_left_and_asks_for_a_reroll() -> void:
	without_waves()
	var world := build_world()
	world.gain_xp(10)
	var overlay := _overlay_of(world)
	overlay.advance(10000.0)
	var total := game_content.dungeon.upgrade_pool.rerolls_per_run
	var button := overlay.get_node("%RerollButton") as Button
	assert_string_contains(button.text, "noch %d von %d" % [total, total])
	watch_signals(overlay)

	button.pressed.emit()

	assert_signal_emitted(overlay, "reroll_requested")
	assert_string_contains(button.text, "noch %d von %d" % [total - 1, total])


# Wandlungs-Angebot (PRD Fähigkeiten-Wandlung 3 und 7)


func _level_up_and_choose(world: DungeonWorld, option_id: String) -> void:
	world.gain_xp(world.get_run().get_leveling().get_xp_threshold())
	world.choose_upgrade(option_id)


func test_the_meteor_on_stage_5_brings_its_transformations_and_decline_draws_normal_cards() -> void:
	without_waves()
	var world := build_world()
	for stage in 5:
		_level_up_and_choose(world, "unlock_meteor_shower")

	world.gain_xp(world.get_run().get_leveling().get_xp_threshold())

	var offered := world.get_offered_choices()
	assert_gt(offered.size(), 0)
	for option in offered:
		assert_true(option.is_transformation(), option.id)
	assert_true(_overlay_of(world).is_decline_shown())

	_overlay_of(world).decline_requested.emit()

	var normal := world.get_offered_choices()
	assert_eq(normal.size(), game_content.dungeon.upgrade_pool.choices_per_level_up)
	for option in normal:
		assert_false(option.is_transformation(), option.id)
	assert_false(_overlay_of(world).is_decline_shown())
	assert_true(
		world.get_run().get_leveling().get_upgrades().transformations.is_decided(
			"unlock_meteor_shower"
		)
	)
