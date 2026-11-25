extends GutTest

# Neu (PRD Boss4_Archivar, Abschnitte 5.3 und 15): die Runenfolge. Phase 1: 3 × 3 Felder zu 144 ab
# (672, 288), 4 Schritte (Daniel, 25.11.2026: je Phase 4, 5, 6),
# Ansage 2 s, Leuchten 1,1 s je Feld, Sammeln 2,5 s, Wellen alle 1,3 s.

const GAMEPLAY: String = "res://src/config/archivist/archivist_gameplay_config.tres"
const FIRST_WAVE_MS: float = 2000.0 + 4 * 1100.0 + 2500.0

var gameplay: ArchivistGameplayConfig
var arena_floor: ArenaFloor
var rng: RandomNumberGenerator


func before_each() -> void:
	gameplay = (load(GAMEPLAY) as ArchivistGameplayConfig).duplicate(true)
	arena_floor = ArenaFloor.create(Vector2.ZERO, gameplay.arena_tiles, gameplay.tile_size)
	rng = RandomNumberGenerator.new()
	rng.seed = 7


func _create(phase_index: int = 0) -> RuneSequence:
	var config := gameplay.rune_sequence
	return RuneSequence.create(config.phases[phase_index], config, arena_floor, rng)


func _cell(field: int, grid_size: int) -> Vector2i:
	return Vector2i(field % grid_size, floori(float(field) / grid_size))


func test_the_path_keeps_the_step_width_and_never_stays() -> void:
	for phase_index in 3:
		var phase := gameplay.rune_sequence.phases[phase_index]
		for attempt in 50:
			var shown := _create(phase_index).get_shown_fields()
			assert_eq(shown.size(), phase.length)
			for step in range(1, shown.size()):
				var offset := (
					(_cell(shown[step], phase.grid_size) - _cell(shown[step - 1], phase.grid_size))
					. abs()
				)
				assert_between(maxi(offset.x, offset.y), 1, phase.max_step_fields)


func test_the_fields_lie_on_the_tiles_of_the_prd() -> void:
	var runes := _create()

	assert_eq(runes.get_field_count(), 9)
	assert_eq(runes.get_grid(), Rect2(672.0, 288.0, 432.0, 432.0))
	assert_eq(runes.get_field_rect(5), Rect2(960.0, 432.0, 144.0, 144.0))
	assert_eq(_create(1).get_grid(), Rect2(624.0, 288.0, 576.0, 576.0))


func test_the_steps_follow_the_time() -> void:
	var runes := _create()
	var outside := Vector2.ZERO
	assert_eq(runes.get_step(), RuneSequence.Step.ANNOUNCE)
	runes.advance(2000.0, outside)
	assert_eq(runes.get_step(), RuneSequence.Step.SHOW)
	for shown_field in runes.get_shown_fields():
		assert_eq(runes.get_lit_field(), shown_field)
		runes.advance(1100.0, outside)
	assert_eq(runes.get_step(), RuneSequence.Step.GATHER)
	assert_eq(runes.get_lit_field(), -1)
	assert_false(runes.advance(2400.0, outside))
	runes.advance(100.0, outside)
	assert_eq(runes.get_step(), RuneSequence.Step.WAVES)
	runes.advance(3 * 1300.0, outside)
	assert_eq(runes.get_step(), RuneSequence.Step.BURN)
	runes.advance(1500.0, outside)
	assert_true(runes.is_done())


func test_a_wave_kills_only_outside_the_safe_field() -> void:
	var runes := _create()
	assert_false(runes.advance(FIRST_WAVE_MS - 1.0, Vector2.ZERO))
	for wave in 4:
		var safe_rect := runes.get_field_rect(runes.get_safe_field(wave))
		assert_false(runes.advance(1.0, safe_rect.get_center()), "Welle %d" % wave)
		assert_eq(runes.consume_waves(), [runes.get_safe_field(wave)] as Array[int])
		assert_false(runes.advance(1299.0, Vector2.ZERO), "zwischen den Wellen")

	runes = _create()
	var wrong := runes.get_field_rect(runes.get_safe_field(1)).get_center()
	assert_true(runes.advance(FIRST_WAVE_MS, wrong), "das übernächste Feld ist noch nicht sicher")


func test_reversed_waves_run_from_behind() -> void:
	gameplay.rune_sequence.phases[0].reverse_chance = 1.0
	var runes := _create()
	var shown := runes.get_shown_fields()

	assert_true(runes.is_reversed())
	for wave in shown.size():
		assert_eq(runes.get_safe_field(wave), shown[shown.size() - 1 - wave])
	assert_false(_is_ever_reversed_without_chance())


func _is_ever_reversed_without_chance() -> bool:
	gameplay.rune_sequence.phases[0].reverse_chance = 0.0
	for attempt in 50:
		if _create().is_reversed():
			return true
	return false


func test_the_ring_closes_just_before_a_wave() -> void:
	var runes := _create()
	runes.advance(FIRST_WAVE_MS - 400.0, Vector2.ZERO)
	assert_eq(runes.get_ring_field(), -1)
	runes.advance(225.0, Vector2.ZERO)
	assert_eq(runes.get_ring_field(), runes.get_safe_field(0))
	assert_almost_eq(runes.get_ring_progress(), 0.5, 0.001)


func test_a_long_frame_plays_every_wave() -> void:
	var runes := _create()
	assert_true(runes.advance(60000.0, Vector2.ZERO))
	assert_eq(runes.consume_waves().size(), 4)
	assert_true(runes.is_done())


func test_fields_over_the_void_stay_out_and_shorten_the_path() -> void:
	# Die linke Spalte und das mittlere Feld der oberen Reihe fehlen: 5 heil, 3 zu wenig, 4 - 3 = 1,
	# mindestens 4.
	for tile: Vector2i in [Vector2i(15, 7), Vector2i(15, 10), Vector2i(15, 13), Vector2i(18, 7)]:
		arena_floor.set_cell(tile, ArenaFloor.CellKind.VOID)
	for attempt in 30:
		var shown := _create().get_shown_fields()
		assert_eq(shown.size(), 4)
		for field: int in [0, 1, 3, 6]:
			assert_does_not_have(shown, field)


func test_without_intact_fields_there_is_no_sequence() -> void:
	arena_floor.fill(ArenaFloor.CellKind.VOID)
	assert_null(_create())


# Phase 2 und 3 (Daniel, 25.11.2026): Jedes Feld liegt genau auf einer Platte, der Rand ist
# waagerecht 4 Kacheln breit.
func test_the_fields_of_the_breaking_arena_are_whole_plates() -> void:
	var plates := gameplay.floor_collapse
	for phase_index: int in [1, 2]:
		var origin := gameplay.rune_sequence.phases[phase_index].origin_tile
		assert_eq((origin.x - plates.edge_plate_tiles) % plates.plate_tiles, 0)
		assert_eq(origin.y % plates.plate_tiles, 0)
