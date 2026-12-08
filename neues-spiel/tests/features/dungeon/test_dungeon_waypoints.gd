extends DungeonWorldTestCase

# Neu (PRD Karten, Builds und Entwicklungen 10.1, Etappe A7): Die Wegmarken in der echten Welt.
# Erreicht der Lauf Level 10, kommt vor dem Level-up des Levels erst die Zeitlupe, dann das Fenster
# mit den Optionen (ohne Ablehnen); nach der Wahl folgt das Level-up. Springt der Lauf über mehrere
# Wegmarken, kommt jede vor dem Level-up ihres Levels. Eine gewählte Option wirkt wie eine Karte.

const VERSATILITY: String = "waypoint_versatility"


## Die Welt bekommt die echten Wegmarken (die Fixture hat keine).
func build_content() -> DungeonContent:
	var content := super.build_content()
	content.waypoints = game_content.dungeon.waypoints
	return content


func _leveling(world: DungeonWorld) -> RunLeveling:
	return world.get_run().get_leveling()


func _waypoints(world: DungeonWorld) -> DungeonWaypoints:
	return world._level_ups.get_waypoints()


## Wählt die Level-ups (je die erste Karte), bis eine Wegmarke offen ist oder nichts mehr wartet.
## Gibt zurück, ob eine Wegmarke offen ist.
func _choose_until_waypoint(world: DungeonWorld) -> bool:
	for _step in 100:
		if _waypoints(world).is_open():
			return true
		var offered := world.get_offered_choices()
		if offered.is_empty():
			return false
		world.choose_upgrade(offered[0].id)
	return false


## Spielt Frames, bis das Fenster der Wegmarke die Wahl zeigt.
func _finish_slow_motion(world: DungeonWorld) -> void:
	for _frame in 200:
		if _waypoints(world).is_choosing():
			return
		world.run_frame(FRAME_S)


func _gain_levels(world: DungeonWorld, count: int) -> void:
	_leveling(world).add_start_level_ups(count)
	world._level_ups.offer_next()


func test_the_waypoint_of_level_10_comes_before_its_level_up() -> void:
	var world := build_world()
	_gain_levels(world, 9)

	assert_true(_choose_until_waypoint(world), "die Wegmarke öffnet sich")
	assert_eq(_leveling(world).get_offered_level(), 9, "das Level-up von 10 wartet noch")
	assert_true(world.get_offered_choices().is_empty(), "kein Level-up zugleich")

	_finish_slow_motion(world)
	var overlay := world.get_node("%WaypointOverlay") as WaypointOverlay
	assert_true(overlay.visible, "das Fenster ist offen")
	assert_eq(overlay.get_cards().size(), _waypoints(world).get_choices().size())

	world._level_ups.get_waypoints().choose(_waypoints(world).get_choices()[0].id)

	assert_false(_waypoints(world).is_open())
	assert_false(overlay.visible)
	assert_false(world.get_offered_choices().is_empty(), "danach das Level-up von 10")
	assert_eq(_leveling(world).get_offered_level(), 10)


func test_the_slow_motion_runs_the_world_slower_before_the_window_stops_it() -> void:
	var world := build_world()
	_gain_levels(world, 9)
	_choose_until_waypoint(world)

	assert_false(_waypoints(world).is_choosing(), "erst die Zeitlupe")
	assert_false(world._level_ups.is_waiting(), "die Welt läuft weiter")
	var before := world.get_run().get_elapsed_seconds()
	world.run_frame(FRAME_S)
	var slowed := world.get_run().get_elapsed_seconds() - before

	var waypoints := game_content.dungeon.waypoints
	assert_almost_eq(slowed, FRAME_S * waypoints.slow_motion_scale, 0.0001)
	_finish_slow_motion(world)
	assert_true(world._level_ups.is_waiting(), "dann hält das Fenster die Welt an")


func test_crossing_two_waypoints_at_once_offers_both_in_order() -> void:
	var world := build_world()
	_gain_levels(world, 21)
	var opened_at: Array[int] = []

	while _choose_until_waypoint(world):
		opened_at.append(_leveling(world).get_offered_level() + 1)
		_finish_slow_motion(world)
		_waypoints(world).choose(_waypoints(world).get_choices()[0].id)

	assert_eq(opened_at, [10, 20] as Array[int])
	assert_eq(_leveling(world).get_level(), 22)


func test_the_window_has_no_decline_and_a_wrong_id_changes_nothing() -> void:
	var world := build_world()
	_gain_levels(world, 9)
	_choose_until_waypoint(world)
	_finish_slow_motion(world)

	_waypoints(world).choose("not_offered")

	assert_true(_waypoints(world).is_choosing(), "die Wegmarke bleibt offen")


func test_versatility_works_like_a_card_on_the_start_spell_and_the_wave() -> void:
	var world := build_world()
	world._apply_chosen_option(world._content.abilities.get_upgrade("fire_wave"))
	var versatility := game_content.dungeon.waypoints.filler

	world._apply_chosen_option(versatility)

	var start_id := _leveling(world).get_upgrades().build.get_start_ability_id()
	assert_has(world._applicable_effects(start_id), versatility.effect)
	assert_has(world._applicable_effects(DungeonAbility.Id.FIREWAVE), versatility.effect)
	assert_false(
		_leveling(world).get_chosen_upgrade_ids().has(VERSATILITY), "sie zählt nicht als Karte"
	)
	assert_true(_leveling(world).get_upgrades().waypoints.has_picked(VERSATILITY))
