extends DungeonWorldTestCase

# Neu (ohne TS-Vorlage): Die Fähigkeiten-Leiste unten im Dungeon. Die Welt füllt sie mit den Stats,
# die auch den Kampf antreiben: Es erscheint, was freigeschaltet ist; Abklingzeit-Verringerung und
# Upgrades ändern die Zahlen; in der Pause bleibt die Leiste stehen und bedienbar, beim Level-up und
# nach dem Ende ist sie weg.


func before_each() -> void:
	super.before_each()
	without_waves()


func _bar_of(world: DungeonWorld) -> AbilityListBar:
	return world.get_node("%AbilityList") as AbilityListBar


func _unlock(world: DungeonWorld, option_id: String) -> void:
	world.gain_xp(world.get_run().get_leveling().get_xp_threshold())
	world.choose_upgrade(option_id)


func _fireball_entry(world: DungeonWorld) -> AbilityListEntry:
	return _bar_of(world).get_entries()[0]


func test_the_bar_is_hidden_before_the_run_starts() -> void:
	var world := build_world(true, false)

	assert_false(_bar_of(world).visible)


func test_the_run_shows_the_fireball_first() -> void:
	var world := build_world()

	assert_true(_bar_of(world).visible)
	assert_eq(_bar_of(world).get_entries().size(), 1)
	assert_eq(_fireball_entry(world).get_info().ability_id, DungeonAbility.Id.FIREBALL)


func test_the_fireball_entry_shows_the_damage_and_cooldown_of_its_effective_stats() -> void:
	var world := build_world()
	var stats := AbilityStats.compute(
		game_content.dungeon.abilities.fireball,
		AbilityCharacterStats.from_final_stats(final_stats(), game_content.character_config),
		[] as Array[AbilityUpgradeEffect]
	)

	var info := _fireball_entry(world).get_info()

	assert_almost_eq(info.damage, stats.damage_per_hit, 0.0001)
	assert_almost_eq(info.cooldown_ms, stats.cooldown_ms, 0.0001)


func test_an_unlocked_ability_gets_its_entry_after_the_fireball() -> void:
	var world := build_world()

	_unlock(world, "unlock_firewave")

	var entries := _bar_of(world).get_entries()
	assert_eq(entries.size(), 2)
	assert_eq(entries[1].get_info().ability_id, DungeonAbility.Id.FIREWAVE)


func test_the_cooldown_reduction_upgrade_shortens_the_shown_cooldown() -> void:
	var world := build_world()
	var cooldown_before := _fireball_entry(world).get_info().cooldown_ms

	_unlock(world, "fireball_cooldown_reduction")

	assert_lt(_fireball_entry(world).get_info().cooldown_ms, cooldown_before)


func test_the_damage_upgrade_raises_the_shown_damage() -> void:
	var world := build_world()
	var damage_before := _fireball_entry(world).get_info().damage

	_unlock(world, "fireball_damage_boost")

	assert_gt(_fireball_entry(world).get_info().damage, damage_before)


func test_the_radius_upgrade_raises_the_shown_radius_of_the_flame_cloak() -> void:
	var world := build_world()
	_unlock(world, "unlock_flame_cloak")
	var radius_before := _bar_of(world).get_entries()[1].get_info().radius_px

	_unlock(world, "flame_cloak_radius_boost")

	assert_gt(_bar_of(world).get_entries()[1].get_info().radius_px, radius_before)


func test_the_timer_runs_with_the_frames() -> void:
	var world := build_world()
	_unlock(world, "unlock_firewave")
	play_frames(world, 5)
	var entry: AbilityListEntry = _bar_of(world).get_entries()[1]
	var covered_before := entry.get_covered_fraction()

	play_frames(world, 20)

	assert_gt(covered_before, 0.0, "die Feuerwelle hat gepulst, ihre Abklingzeit läuft")
	assert_lt(entry.get_covered_fraction(), covered_before)


func test_the_bar_stays_visible_and_reachable_in_the_pause() -> void:
	var world := build_world()
	var bar := _bar_of(world)

	world.pause()

	assert_true(bar.visible)
	assert_true(bar.can_process(), "die Leiste läuft in der Pause weiter, der Zeiger erreicht sie")
	assert_true(bar.get_entries()[0].can_process())
	assert_false(world.can_process())


func test_the_bar_lies_above_the_dimmer_of_the_pause_menu() -> void:
	var world := build_world()

	var ability_layer := _bar_of(world).get_parent() as CanvasLayer
	var pause_layer := (world.get_node("%PauseMenu") as Control).get_parent() as CanvasLayer

	assert_gt(ability_layer.layer, pause_layer.layer)


func test_the_bar_is_hidden_while_a_level_up_waits_and_back_after_the_choice() -> void:
	var world := build_world()

	world.gain_xp(world.get_run().get_leveling().get_xp_threshold())
	assert_false(_bar_of(world).visible)

	world.choose_upgrade(world.get_offered_choices()[0].id)
	assert_true(_bar_of(world).visible)


func test_the_bar_is_hidden_after_the_run_ends() -> void:
	var world := build_world()

	give_up(world)

	assert_false(_bar_of(world).visible)
