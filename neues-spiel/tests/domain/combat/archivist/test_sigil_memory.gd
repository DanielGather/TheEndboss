extends GutTest

# Neu (PRD Boss4_Archivar, Abschnitte 5.4 und 15): 1 s Ansage, 0,7 s Zeichen, 20 s später
# 4 Kristalle für 8 s, 3 Treffer.

const GAMEPLAY: String = "res://src/config/archivist/archivist_gameplay_config.tres"
const PLAYER: Vector2 = Vector2(900.0, 500.0)

var sigil: SigilMemory
var rng: RandomNumberGenerator
var places: Array[Vector2] = []


func before_each() -> void:
	rng = RandomNumberGenerator.new()
	rng.seed = 5
	places.clear()
	for x in 12:
		for y in 7:
			places.append(Vector2(72.0 + x * 144.0, 72.0 + y * 144.0))
	sigil = _create()


func _create() -> SigilMemory:
	return SigilMemory.create((load(GAMEPLAY) as ArchivistGameplayConfig).sigil, rng)


func _advance(delta_ms: float) -> bool:
	return sigil.advance(delta_ms, places, PLAYER, rng)


func test_the_steps_follow_the_time() -> void:
	assert_eq(sigil.get_step(), SigilMemory.Step.ANNOUNCE)
	_advance(1000.0)
	assert_eq(sigil.get_step(), SigilMemory.Step.SHOW)
	_advance(2200.0)
	assert_eq(sigil.get_step(), SigilMemory.Step.WAIT)
	assert_eq(sigil.get_targets(1).size(), 0)
	_advance(20000.0)
	assert_eq(sigil.get_step(), SigilMemory.Step.CRYSTALS)
	assert_eq(sigil.get_targets(1).size(), 4)
	_advance(4000.0)
	assert_almost_eq(sigil.get_window_share(), 0.5, 0.001)


func test_four_different_signs_and_exactly_one_is_right() -> void:
	for attempt in 50:
		sigil = _create()
		_advance(23200.0)
		var seen: Dictionary[int, bool] = {}
		for crystal in sigil.get_crystal_count():
			seen[sigil.get_crystal_sign(crystal)] = true
		assert_eq(seen.size(), 4)
		assert_true(seen.has(sigil.get_sign()))
		assert_eq(sigil.get_crystal_sign(sigil.get_right_crystal()), sigil.get_sign())


func test_the_crystals_keep_their_distances() -> void:
	for attempt in 50:
		sigil = _create()
		_advance(23200.0)
		for crystal in 4:
			var center := sigil.get_crystal_center(crystal)
			assert_gte(center.distance_to(PLAYER), 200.0)
			for other in crystal:
				assert_gte(center.distance_to(sigil.get_crystal_center(other)), 300.0)


func test_too_little_room_still_grows_crystals() -> void:
	places = [Vector2(890.0, 500.0), Vector2(910.0, 500.0), Vector2(900.0, 520.0)]
	_advance(23200.0)
	assert_eq(sigil.get_crystal_count(), 3)
	assert_gt(sigil.get_right_crystal(), -1)


func test_three_hits_on_the_right_crystal_solve_it() -> void:
	_advance(23200.0)
	var right := sigil.get_right_crystal()
	assert_eq(sigil.register_hit(right), SigilMemory.HitResult.HIT)
	assert_eq(sigil.register_hit(right), SigilMemory.HitResult.HIT)
	assert_eq(sigil.register_hit(right), SigilMemory.HitResult.SOLVED)
	assert_eq(sigil.get_step(), SigilMemory.Step.DONE)
	assert_false(_advance(60000.0), "danach läuft keine Zeit mehr ab")


func test_single_hits_on_a_wrong_crystal_are_allowed() -> void:
	_advance(23200.0)
	var wrong := (sigil.get_right_crystal() + 1) % 4
	assert_eq(sigil.register_hit(wrong), SigilMemory.HitResult.HIT)
	assert_eq(sigil.register_hit(wrong), SigilMemory.HitResult.HIT)
	assert_eq(sigil.register_hit(wrong), SigilMemory.HitResult.WRONG)


func test_the_time_runs_out_once() -> void:
	_advance(23200.0)
	assert_false(_advance(7900.0))
	assert_true(_advance(100.0))
	assert_false(_advance(100.0))
