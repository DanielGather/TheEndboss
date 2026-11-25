extends GutTest

# Neu (PRD Boss4_Archivar, Abschnitte 5.9 und 15): Labyrinth aus 12 × 6 Zellen, Weg 4200 bis 6000
# lang (Mindestlänge: Daniel, 25.11.), 5 % Schleifen, 15 % der übrigen Wände blinkbar, Suchstrahl
# ab 2 s mit 170 je Sekunde.

const GAMEPLAY: String = "res://src/config/archivist/archivist_gameplay_config.tres"
const VIEW: Rect2 = Rect2(8832.0, 1112.0, 1824.0, 1008.0)

var gameplay: ArchivistGameplayConfig


func before_each() -> void:
	gameplay = (load(GAMEPLAY) as ArchivistGameplayConfig).duplicate(true)


func _create(seed_value: int) -> MazeRun:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return MazeRun.create(gameplay.maze, VIEW, gameplay.tile_size, rng)


func _count(layout: MazeLayout, wall: MazeLayout.Wall) -> int:
	var count := 0
	for x in layout.size.x:
		for y in layout.size.y:
			for direction: Vector2i in [Vector2i.RIGHT, Vector2i.DOWN]:
				var cell := Vector2i(x, y)
				if layout.is_inside(cell + direction) and layout.get_wall(cell, direction) == wall:
					count += 1
	return count


func _describe(layout: MazeLayout) -> String:
	var text := str(layout.exit)
	for x in layout.size.x:
		for y in layout.size.y:
			text += str(layout.get_wall(Vector2i(x, y), Vector2i.RIGHT))
			text += str(layout.get_wall(Vector2i(x, y), Vector2i.DOWN))
	return text


func test_the_same_seed_gives_the_same_maze() -> void:
	assert_eq(_describe(_create(1).get_layout()), _describe(_create(1).get_layout()))
	assert_ne(_describe(_create(1).get_layout()), _describe(_create(2).get_layout()))


func test_every_maze_has_a_fitting_way_and_its_shares() -> void:
	for seed_value in 60:
		var layout := _create(seed_value).get_layout()
		assert_eq(layout.size, Vector2i(12, 6))
		assert_eq(layout.entrance, Vector2i(0, 3))
		assert_eq(layout.exit.x, 11)
		var path := layout.find_path()
		assert_gte((path.size() - 1) * 144.0, 4200.0)
		assert_lte((path.size() - 1) * 144.0, 6000.0)
		# 126 innere Wände, 71 fallen bei der Tiefensuche: 55 stehen, 3 fallen,
		# 15 % von 52 sind 8.
		assert_eq(_count(layout, MazeLayout.Wall.OPEN), 74)
		assert_eq(_count(layout, MazeLayout.Wall.BLINK), 8)


## Kachel-Flutung über den Boden, unabhängig von `find_path`.
func test_the_exit_can_be_walked_to_on_the_floor() -> void:
	for seed_value in 10:
		var run := _create(seed_value)
		var arena_floor := run.get_floor()
		assert_eq(run.get_play_rect(), Rect2(8856.0, 1160.0, 1776.0, 912.0))
		var open: Array[Vector2i] = [arena_floor.get_cell_at(run.get_start_position())]
		var seen: Dictionary[Vector2i, bool] = {open[0]: true}
		while not open.is_empty():
			var cell: Vector2i = open.pop_back()
			for direction in MazeLayout.DIRECTIONS:
				var next := cell + direction
				if not arena_floor.is_inside(next) or seen.has(next):
					continue
				if arena_floor.get_cell(next) == ArenaFloor.CellKind.FLOOR:
					seen[next] = true
					open.append(next)
		var exit_center := run.get_cell_rect(run.get_layout().exit).get_center()
		assert_true(seen.has(arena_floor.get_cell_at(exit_center)))
		for x in arena_floor.size.x:
			assert_eq(arena_floor.get_cell(Vector2i(x, 0)), ArenaFloor.CellKind.WALL)


func test_the_beam_comes_late_and_is_slower_than_the_figure() -> void:
	var run := _create(1)
	var player := CircleHitbox.create(run.get_start_position(), 18.0)
	run.advance(1900.0, player)
	assert_false(run.is_beam_active())
	run.advance(100.0, player)
	assert_true(run.is_beam_active())
	var before := run.get_beam_center()
	run.advance(1000.0, player)
	assert_almost_eq(run.get_beam_center().distance_to(before), 170.0, 0.01)
	assert_false(run.is_beam_touching())
	run.advance(20000.0, player)
	assert_true(run.is_beam_touching())


func test_the_exit_ends_the_run() -> void:
	var run := _create(1)
	var player := CircleHitbox.create(run.get_start_position(), 18.0)
	run.advance(50.0, player)
	assert_false(run.has_escaped())
	player.center = run.get_cell_rect(run.get_layout().exit).get_center()
	run.advance(50.0, player)
	assert_true(run.has_escaped())


func test_only_blue_walls_let_a_blink_through() -> void:
	var tested: Dictionary[MazeLayout.Wall, bool] = {}
	for seed_value in 5:
		var run := _create(seed_value)
		var layout := run.get_layout()
		for x in 11:
			for y in 6:
				var cell := Vector2i(x, y)
				var wall := layout.get_wall(cell, Vector2i.RIGHT)
				var start := run.get_cell_rect(cell).get_center()
				var target := run.get_cell_rect(cell + Vector2i.RIGHT).get_center()
				var landing := run.get_floor().resolve_blink(start, target, 18.0)
				assert_eq(landing.is_equal_approx(target), wall != MazeLayout.Wall.GOLD)
				tested[wall] = true
	assert_eq(tested.size(), 3)


func test_without_a_fitting_maze_the_nearest_one_counts() -> void:
	gameplay.maze.max_attempts = 5
	gameplay.maze.min_path_length = 100.0
	gameplay.maze.max_path_length = 200.0
	assert_gt(_create(1).get_layout().find_path().size(), 11)
