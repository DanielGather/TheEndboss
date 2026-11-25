extends GutTest

# Neu (PRD Boss4_Archivar, Abschnitte 5.7 und 15): Reihenfolge, Rückschlag, Treffer statt Schaden.
# 4 Siegel zu 8 Treffern, 1,5 s Ansage, 0,5 s je Siegel.

const GAMEPLAY: String = "res://src/config/archivist/archivist_gameplay_config.tres"

var config: ArchivistSealsConfig
var seals: SealOrder
var rng: RandomNumberGenerator


func before_each() -> void:
	config = (load(GAMEPLAY) as ArchivistGameplayConfig).seals
	rng = RandomNumberGenerator.new()
	rng.seed = 5
	seals = _create()


func _create() -> SealOrder:
	var centers: Array[Vector2] = [
		Vector2(100.0, 100.0), Vector2(900.0, 100.0), Vector2(100.0, 900.0), Vector2(900.0, 900.0)
	]
	return SealOrder.create(config, centers, rng)


func _hit(seal: int, count: int) -> SealOrder.HitResult:
	var last := SealOrder.HitResult.IGNORED
	for hit in count:
		last = seals.register_hit(seal)
	return last


func test_the_order_is_shown_once_after_the_announcement() -> void:
	assert_eq(seals.get_lit_seal(), -1)
	seals.advance(1500.0)
	for number in range(1, 5):
		assert_eq(seals.get_step(), SealOrder.Step.SHOW)
		assert_eq(seals.get_number(seals.get_lit_seal()), number)
		seals.advance(500.0)
	assert_eq(seals.get_step(), SealOrder.Step.BREAK)
	assert_eq(seals.get_lit_seal(), -1)


func test_the_order_is_random_and_holds_every_seal() -> void:
	var first_seals: Dictionary[int, bool] = {}
	for attempt in 100:
		seals = _create()
		first_seals[seals.get_next_seal()] = true
		var numbers: Array[int] = []
		for seal in 4:
			numbers.append(seals.get_number(seal))
		numbers.sort()
		assert_eq(numbers, [1, 2, 3, 4] as Array[int])
	assert_eq(first_seals.size(), 4)


func test_nothing_counts_while_the_order_is_shown() -> void:
	seals.advance(3400.0)
	assert_eq(seals.get_targets(1).size(), 0)
	assert_eq(_hit(seals.get_next_seal(), 1), SealOrder.HitResult.IGNORED)


func test_eight_hits_break_a_seal_and_four_seals_solve_it() -> void:
	seals.advance(3500.0)
	assert_eq(seals.get_targets(1).size(), 4)
	for count in 4:
		var seal := seals.get_next_seal()
		assert_eq(_hit(seal, 7), SealOrder.HitResult.HIT)
		assert_eq(seals.get_hits(), 7)
		assert_eq(_hit(seal, 1), SealOrder.HitResult.BROKEN)
		assert_true(seals.is_broken(seal))
		assert_eq(seals.get_targets(1).size(), 3 - count if count < 3 else 0)
	assert_true(seals.is_done())
	assert_eq(seals.get_next_seal(), -1)


func test_a_wrong_seal_makes_all_whole_again() -> void:
	seals.advance(3500.0)
	var first := seals.get_next_seal()
	_hit(first, 8)
	_hit(seals.get_next_seal(), 3)
	var wrong := -1
	for seal in 4:
		if seal != seals.get_next_seal() and not seals.is_broken(seal):
			wrong = seal
	assert_eq(_hit(wrong, 1), SealOrder.HitResult.BACKLASH)
	assert_eq(seals.get_next_seal(), first)
	assert_eq(seals.get_hits(), 0)
	assert_eq(seals.get_targets(1).size(), 4)

	# Was noch fliegt, schlägt nicht noch einmal zurück.
	assert_eq(_hit(wrong, 1), SealOrder.HitResult.IGNORED)
	seals.advance(1000.0)
	assert_eq(_hit(wrong, 1), SealOrder.HitResult.BACKLASH)
	assert_eq(seals.get_step(), SealOrder.Step.BREAK, "die Reihenfolge kommt nicht noch einmal")


func test_the_targets_name_their_seal() -> void:
	seals.advance(3500.0)
	var target := seals.get_targets(1)[2]
	assert_eq(target.target_id, 3)
	assert_eq(target.kind, CombatTarget.Kind.SEAL)
	assert_eq(target.hitbox.center, seals.get_center(2))
	assert_eq(target.hitbox.radius, 36.0)
