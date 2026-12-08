extends DungeonWorldTestCase

# Neu (PRD Karten, Builds und Entwicklungen 13, Etappe A7): Die Dev-Schalter der Wegmarken im
# Dev-Panel (F7): alle Wegmarken freischalten, Level setzen, Zauberrang +1. Sie wirken nur im
# Debug-Build.


func before_each() -> void:
	super.before_each()
	without_waves()


func build_content() -> DungeonContent:
	var content := super.build_content()
	content.waypoints = game_content.dungeon.waypoints
	return content


func _panel(world: DungeonWorld) -> DevUpgradePanel:
	return world.get_node("%DevPanel") as DevUpgradePanel


func _upgrades(world: DungeonWorld) -> RunUpgradeState:
	return world.get_run().get_leveling().get_upgrades()


func test_set_level_jumps_and_the_waypoints_come_first() -> void:
	var world := build_world(true)

	assert_true(_panel(world).set_level(20))

	var leveling := world.get_run().get_leveling()
	assert_eq(leveling.get_level(), 20)
	assert_true(world._level_ups.get_waypoints().is_open(), "erst die Wegmarke von Level 10")
	assert_eq(leveling.get_chosen_upgrade_ids(), [] as Array[String], "keine Wahl je Level")


func test_unlock_all_waypoints_unlocks_every_option() -> void:
	var world := build_world(true)

	_panel(world).unlock_all_waypoints()

	var context: WaypointContext = world._level_ups.get_waypoints()._context
	for option in game_content.dungeon.waypoints.get_all_options():
		assert_true(context.unlocked_ids.has(option.id), option.id)


func test_spell_rank_plus_one_raises_the_rank() -> void:
	var world := build_world(true)
	var before := _upgrades(world).evolutions.get_spell_rank()

	_panel(world).raise_spell_rank()

	assert_eq(_upgrades(world).evolutions.get_spell_rank(), before + 1)


func test_the_switches_do_nothing_outside_the_debug_build() -> void:
	var world := build_world(false)
	var before := _upgrades(world).evolutions.get_spell_rank()

	assert_false(_panel(world).set_level(20))
	assert_false(_panel(world).raise_spell_rank())
	assert_eq(_upgrades(world).evolutions.get_spell_rank(), before)
	assert_eq(world.get_run().get_leveling().get_level(), 1)
