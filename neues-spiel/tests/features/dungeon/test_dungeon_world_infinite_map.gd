extends DungeonWorldTestCase

# PRD_Dungeon2_Friedhof, Etappe 4: Mit Karte (`DungeonDef.map`) läuft der Spielbereich mit der
# Figur, die Kamera folgt ihr, Boden und Deko werden nachgeladen; Gegner kommen weiter von allen
# Seiten des mitlaufenden Bereichs. Ohne Karte bleibt alles wie in der Krypta.

const GRAVEYARD_MAP: InfiniteMapDef = preload("res://src/config/dungeon/map/graveyard_map.tres")
const STEP_S: float = 0.1


func _use_director() -> void:
	var timer := SurvivalTimerEndCondition.new()
	timer.duration_sec = 1000.0
	dungeon.end_condition = timer
	dungeon.spawn_mode = DungeonDef.SpawnMode.DIRECTOR
	dungeon.enemy_pool = [DirectorFixture.build_entry("skeleton_melee")] as Array[EnemyPoolEntry]


func _walk_right(world: DungeonWorld, seconds: float) -> void:
	Input.action_press(&"move_right")
	for step in roundi(seconds / STEP_S):
		world.run_frame(STEP_S)
		world.get_player_vitals().grant_invulnerability(1000.0)
	Input.action_release(&"move_right")


func _map_view(world: DungeonWorld) -> InfiniteMapView:
	for child in world.get_node("World").get_children():
		if child is InfiniteMapView:
			return child as InfiniteMapView
	return null


func test_on_a_map_the_player_walks_far_beyond_the_old_edge_and_the_camera_follows() -> void:
	_use_director()
	dungeon.map = GRAVEYARD_MAP
	var world := build_world()

	_walk_right(world, 20.0)

	var player := world.get_player()
	var area := world.get_horde().play_area
	assert_gt(player.position.x, config.world_size.x * 2.0, "weit über den alten Rand hinaus")
	assert_true(area.follows_player)
	assert_almost_eq(area.rect.get_center(), player.position, Vector2.ONE * 0.01)
	assert_eq((world.get_node("%Camera") as Camera2D).position, player.position)
	assert_between(player.z_index, 0, roundi(config.world_size.y), "Tiefe relativ zum Bereich")


func test_on_a_map_enemies_keep_coming_around_the_moving_area() -> void:
	_use_director()
	dungeon.map = GRAVEYARD_MAP
	var world := build_world()

	_walk_right(world, 20.0)

	var enemies := world.get_horde().get_enemies()
	assert_gt(enemies.size(), 0)
	var reach := world.get_horde().play_area.rect.grow(
		GRAVEYARD_MAP.recycle_margin_px + config.spawn_margin_px + 50.0
	)
	for enemy in enemies:
		assert_true(reach.has_point(enemy.position), "zurückgekehrt: %s" % enemy.position)
	var right_of_start := 0
	for enemy in enemies:
		right_of_start += 1 if enemy.position.x > config.world_size.x else 0
	assert_gt(right_of_start, 0, "auch vor der Figur, nicht nur hinter ihr")


func test_on_a_map_ground_and_decorations_load_around_the_player() -> void:
	_use_director()
	dungeon.map = GRAVEYARD_MAP
	var world := build_world()
	_walk_right(world, 10.0)

	var map_view := _map_view(world)
	assert_not_null(map_view)
	var cell := Vector2i((world.get_player().position / GRAVEYARD_MAP.tile_size_px).floor())
	assert_ne(map_view.get_ground().get_cell_source_id(cell), -1, "Boden unter der Figur")
	assert_between(map_view.get_loaded_chunk_count(), 4, 40)
	assert_false((world.get_node("%Floor") as ColorRect).visible, "kein fester Boden")


func test_on_a_map_magnets_appear_in_the_moving_area() -> void:
	_use_director()
	dungeon.map = GRAVEYARD_MAP
	var world := build_world()
	_walk_right(world, 20.0)
	var area := world.get_horde().play_area.rect

	var magnets := world.get_node("%Magnets") as DungeonMagnets
	magnets.spawn_now()
	world.run_frame(STEP_S)
	for magnet in magnets.get_field().get_magnets():
		assert_true(
			area.grow(50.0).has_point(magnet.pickup.rest_position), str(magnet.pickup.rest_position)
		)


func test_without_a_map_the_arena_stays_fixed() -> void:
	_use_director()
	var world := build_world()

	_walk_right(world, 20.0)

	assert_lte(world.get_player().position.x, config.world_size.x)
	assert_false(world.get_horde().play_area.follows_player)
	assert_eq(
		(world.get_node("%Camera") as Camera2D).position, config.world_size / 2.0, "Mitte der Welt"
	)
	assert_null(_map_view(world))


func test_the_real_graveyard_runs_far_from_the_origin_until_its_timer_ends() -> void:
	dungeon = GameState.game_content.dungeon.get_dungeon("graveyard").duplicate(true) as DungeonDef
	var timer := SurvivalTimerEndCondition.new()
	timer.duration_sec = 30.0
	dungeon.end_condition = timer
	dungeon.scripted_waves[0].start_at_sec = 12.0
	dungeon.scripted_waves[0].end_at_sec = 16.0
	dungeon.scripted_waves[1].start_at_sec = 17.0
	dungeon.scripted_waves[1].end_at_sec = 21.0
	var world := build_world()

	_walk_right(world, 12.0)
	var area := world.get_horde().play_area.rect
	assert_false(area.intersects(Rect2(Vector2.ZERO, config.world_size)), "weg vom Ursprung")
	var target := spawn_enemy(world, "ghoul", world.get_player().position + Vector2(250.0, 0.0))
	target.hp = 1.0
	for step in 60:
		if world.get_run().get_kills() > 0:
			break
		_walk_right(world, STEP_S)

	assert_gt(world.get_run().get_kills(), 0, "Feuerbälle treffen auch fern vom Ursprung")
	var orbs := world.get_loot().get_exp_orbs().get_orbs()
	assert_gt(orbs.size(), 0)
	for orb in orbs:
		assert_lt(orb.pickup.rest_position.distance_to(world.get_player().position), 600.0)
	_walk_right(world, 6.0)
	var reach := world.get_horde().play_area.rect.grow(
		GRAVEYARD_MAP.recycle_margin_px + config.spawn_margin_px + 50.0
	)
	var enemies := world.get_horde().get_enemies()
	assert_gt(enemies.size(), 10, "die Ghul-Horde kommt")
	for enemy in enemies:
		assert_true(reach.has_point(enemy.position), "um den Bereich: %s" % enemy.position)
	_walk_right(world, 14.0)
	(world.get_node("%EndlessOffer") as EndlessOfferOverlay).finish_requested.emit()
	world.run_frame(STEP_S)

	assert_eq(world.get_run().get_ending(), DungeonRun.Ending.COMPLETED)
	var loot := world.get_loot()
	var near := world.get_horde().play_area.rect.grow(GRAVEYARD_MAP.recycle_margin_px + 100.0)
	for orb in loot.get_exp_orbs().get_orbs():
		assert_true(near.has_point(orb.pickup.rest_position), "Orb %s" % orb.pickup.rest_position)
	for drop in loot.get_item_drops().get_drops():
		# Das Start-Teil des ersten Toten bleibt liegen, wo er starb (die Figur läuft weiter).
		if drop.drop.gear != null and drop.drop.gear.is_starter:
			continue
		assert_true(near.has_point(drop.pickup.rest_position), str(drop.pickup.rest_position))
	for chest in loot.get_chest_field().get_chests():
		assert_true(near.has_point(chest.rest_position), "Truhe %s" % chest.rest_position)
