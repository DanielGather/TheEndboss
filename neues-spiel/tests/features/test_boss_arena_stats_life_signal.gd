extends ArenaCombatTestCase

# Das Signal `player_hp_changed` der Arena (`onPlayerHpChange` in BossGame.ts, TheIdle): Es kommt,
# wenn sich das Leben der Spielfigur oder sein Maximum ändert (Regeneration, Lebensraub, Ausrüstung
# bei offener Arena), und nur dann. Eine Lebensleiste (Phase 7d) hört darauf. Die Referenz hat dazu
# keinen Test, alle Tests sind neu. Die Werte der Heilung: test_boss_arena_stats_life.gd.

const TARGET_POINT: Vector2 = Vector2(900.0, 300.0)


func _vitals_of(arena: BossArena) -> PlayerVitals:
	return arena.get_player_vitals()


func _hit_the_target_once(arena: BossArena) -> void:
	Input.action_press(&"fire")
	arena.run_frame_with_aim(FRAME_S, TARGET_POINT)
	Input.action_release(&"fire")
	run_until_resolved(arena, TARGET_POINT)


# Das Signal für die Anzeige (`onPlayerHpChange` der Referenz)


func test_the_hp_signal_comes_when_the_life_changes() -> void:
	use_base_stats({Stats.StatKey.HP_REGEN: 10.0})
	var arena := build_arena()
	_vitals_of(arena).take_damage(50.0)
	watch_signals(arena)

	arena.run_frame_with_aim(0.1, Vector2(100.0, 902.0))

	assert_signal_emit_count(arena, "player_hp_changed", 1)
	var arguments: Array = get_signal_parameters(arena, "player_hp_changed", 0)
	assert_almost_eq(arguments[0] as float, 51.0, 0.0001)
	assert_eq(arguments[1] as float, 100.0)


func test_the_hp_signal_does_not_come_when_nothing_changes() -> void:
	var arena := build_arena()
	watch_signals(arena)

	arena.run_frame_with_aim(0.1, Vector2(100.0, 902.0))

	assert_signal_not_emitted(arena, "player_hp_changed")


func test_the_hp_signal_comes_when_a_hit_heals_by_lifesteal() -> void:
	use_base_stats(
		{
			Stats.StatKey.ATTACK_DAMAGE: 10.0,
			Stats.StatKey.CRIT_CHANCE: 0.0,
			Stats.StatKey.LIFESTEAL: 0.5
		}
	)
	var arena := build_arena()
	_vitals_of(arena).take_damage(50.0)
	watch_signals(arena)

	_hit_the_target_once(arena)

	assert_signal_emit_count(arena, "player_hp_changed", 1)
	var arguments: Array = get_signal_parameters(arena, "player_hp_changed", 0)
	assert_almost_eq(arguments[0] as float, 55.0, 0.0001)


func test_the_hp_signal_comes_when_equipment_raises_only_the_maximum() -> void:
	# Das Leben bleibt (100), nur das Maximum steigt (150): Die Leiste braucht den neuen Bruchteil.
	var base := new_character_with_inventory({})
	var gloves := GridItemEntry.create("gloves-1", "copper_gloves", 6, 0, 0)
	var storage: Array[GridItemEntry] = []
	storage.append_array(base.storage_grid)
	storage.append(gloves)
	start_game_with(base.with_storage_grid(storage))
	var arena := build_arena()
	watch_signals(arena)

	var equip := GridMove.create(
		"gloves-1", GridLayouts.GridName.ACTIVE, GridPlacement.create(0, 0, 0)
	)
	assert_true(GameState.move_grid_item(equip).is_ok)

	assert_signal_emit_count(arena, "player_hp_changed", 1)
	var arguments: Array = get_signal_parameters(arena, "player_hp_changed", 0)
	assert_eq(arguments[0] as float, 100.0)
	assert_eq(arguments[1] as float, 150.0)


func test_the_hp_signal_comes_when_the_maximum_changes_with_the_equipment() -> void:
	start_game_with_active_item("copper_gloves")
	var arena := build_arena()
	watch_signals(arena)

	var unequip := GridMove.create(
		"test-copper_gloves", GridLayouts.GridName.STORAGE, GridPlacement.create(6, 0, 0)
	)
	assert_true(GameState.move_grid_item(unequip).is_ok)

	assert_signal_emit_count(arena, "player_hp_changed", 1)


func test_the_hp_signal_does_not_come_when_the_equipment_changes_nothing_about_the_life() -> void:
	# Die Kupferstiefel geben Tempo und Regeneration, kein Leben: Maximum und Leben bleiben.
	var base := new_character_with_inventory({})
	var boots := GridItemEntry.create("boots-1", "copper_boots", 6, 0, 0)
	var storage: Array[GridItemEntry] = []
	storage.append_array(base.storage_grid)
	storage.append(boots)
	start_game_with(base.with_storage_grid(storage))
	var arena := build_arena()
	watch_signals(arena)

	var equip := GridMove.create(
		"boots-1", GridLayouts.GridName.ACTIVE, GridPlacement.create(0, 0, 0)
	)
	assert_true(GameState.move_grid_item(equip).is_ok)

	assert_signal_not_emitted(arena, "player_hp_changed")
