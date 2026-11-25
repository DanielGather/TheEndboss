extends GutTest

# Neu (PRD Boss4_Archivar, Abschnitte 5.5 und 15): 12 × 7 Platten zu 3 × 3 Kacheln, am Rand 4 breit,
# 5 je Schlag, Warnung 2,5 s, Wiederaufbau 2 Platten in 1,5 s, höchstens 45 % Abgrund (37 von 84).

const GAMEPLAY: String = "res://src/config/archivist/archivist_gameplay_config.tres"
const FAR_AWAY: Vector2 = Vector2(-100.0, -100.0)

var arena_floor: ArenaFloor
var collapse: FloorCollapse
var rng: RandomNumberGenerator


func before_each() -> void:
	var gameplay := load(GAMEPLAY) as ArchivistGameplayConfig
	arena_floor = ArenaFloor.create(Vector2.ZERO, gameplay.arena_tiles, gameplay.tile_size)
	collapse = FloorCollapse.create(gameplay.floor_collapse, arena_floor)
	rng = RandomNumberGenerator.new()
	rng.seed = 11


func _count(plate_state: FloorCollapse.PlateState) -> int:
	var count := 0
	for plate in collapse.get_plate_count():
		if collapse.get_state(plate) == plate_state:
			count += 1
	return count


func _strike(kept: Array[Vector2] = [], can_rebuild: bool = false) -> void:
	collapse.strike(FAR_AWAY, kept, can_rebuild, rng)


func test_the_plates_cover_the_arena() -> void:
	assert_eq(collapse.get_plate_count(), 84)
	assert_eq(collapse.get_tiles(0), Rect2i(0, 0, 4, 3))
	assert_eq(collapse.get_tiles(1), Rect2i(4, 0, 3, 3))
	assert_eq(collapse.get_tiles(83), Rect2i(34, 18, 4, 3))
	var area := 0.0
	for plate in 84:
		area += collapse.get_rect(plate).get_area()
		assert_eq(collapse.get_plate_at(collapse.get_rect(plate).get_center()), plate)
	assert_eq(area, 1824.0 * 1008.0)
	assert_eq(collapse.get_plate_at(FAR_AWAY), -1)


func test_plates_crack_then_fall() -> void:
	_strike()
	assert_eq(_count(FloorCollapse.PlateState.CRACKING), 5)
	assert_true(collapse.is_cracking())
	collapse.advance(1250.0)
	assert_false(collapse.consume_floor_change())
	for plate in 84:
		if collapse.get_state(plate) == FloorCollapse.PlateState.CRACKING:
			assert_almost_eq(collapse.get_progress(plate), 0.5, 0.001)
			assert_true(arena_floor.is_walkable_at(collapse.get_rect(plate).get_center()))
	collapse.advance(1250.0)
	assert_true(collapse.consume_floor_change())
	var fallen := collapse.consume_fallen()
	assert_eq(fallen.size(), 5)
	for plate in fallen:
		assert_false(arena_floor.is_walkable_at(collapse.get_rect(plate).get_center()))
	assert_eq(collapse.consume_fallen().size(), 0)


func test_the_void_stays_small_and_the_rest_connected() -> void:
	for attempt in 5:
		before_each()
		rng.seed = attempt
		for count in 20:
			_strike([], count > 3)
			collapse.advance(2500.0)
			assert_lte(84 - collapse.get_whole_centers().size(), 37)
			assert_true(_is_connected(), "Schlag %d" % count)


## Von der ersten heilen Platte aus sind alle anderen über Boden zu erreichen (Kachel-Flutung,
## unabhängig von der Prüfung im Code).
func _is_connected() -> bool:
	var start := arena_floor.get_cell_at(collapse.get_whole_centers()[0])
	var seen: Dictionary[Vector2i, bool] = {start: true}
	var open: Array[Vector2i] = [start]
	while not open.is_empty():
		var cell: Vector2i = open.pop_back()
		for offset: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			var next := cell + offset
			var is_floor := arena_floor.get_cell(next) == ArenaFloor.CellKind.FLOOR
			if arena_floor.is_inside(next) and is_floor and not seen.has(next):
				seen[next] = true
				open.append(next)
	for center in collapse.get_whole_centers():
		if not seen.has(arena_floor.get_cell_at(center)):
			return false
	return true


func test_the_plate_of_the_player_cracks_at_most_every_second_time() -> void:
	var player := collapse.get_rect(40).get_center()
	var hits := 0
	for attempt in 200:
		before_each()
		rng.seed = attempt
		collapse.strike(player, [], false, rng)
		if collapse.get_state(40) != FloorCollapse.PlateState.CRACKING:
			continue
		hits += 1
		# Die nächste Platte der Figur.
		collapse.strike(collapse.get_rect(45).get_center(), [], false, rng)
		assert_false(collapse._did_hit_player_plate)
	assert_gt(hits, 0)


func test_kept_plates_stay_whole() -> void:
	var kept: Array[Vector2] = []
	for plate in range(0, 60):
		kept.append(collapse.get_rect(plate).get_center())
	for count in 4:
		_strike(kept)
		collapse.advance(2500.0)
	for plate in 60:
		assert_eq(collapse.get_state(plate), FloorCollapse.PlateState.WHOLE)


func test_rebuilt_plates_can_be_walked_only_after_the_animation() -> void:
	for count in 3:
		_strike()
		collapse.advance(2500.0)
	_strike([], true)
	assert_eq(_count(FloorCollapse.PlateState.REBUILDING), 2)
	var rebuilding: Array[int] = []
	for plate in 84:
		if collapse.get_state(plate) == FloorCollapse.PlateState.REBUILDING:
			rebuilding.append(plate)
	collapse.advance(1400.0)
	for plate in rebuilding:
		assert_false(arena_floor.is_walkable_at(collapse.get_rect(plate).get_center()))
	collapse.advance(100.0)
	for plate in rebuilding:
		assert_true(arena_floor.is_walkable_at(collapse.get_rect(plate).get_center()))


func test_the_rescue_is_the_nearest_whole_plate() -> void:
	_strike()
	collapse.advance(2500.0)
	var fallen := collapse.consume_fallen()[0]
	var point := collapse.get_rect(fallen).get_center()
	var rescue := collapse.get_rescue_point(point)
	assert_true(arena_floor.is_walkable_at(rescue))
	for center in collapse.get_whole_centers():
		assert_lte(rescue.distance_to(point), center.distance_to(point))
