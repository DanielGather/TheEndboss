extends GutTest

# Neu (PRD Elemente und Zustände 6.5, Etappe 7): Takte (Brand, Feuerpfützen, Aschefelder) eines
# Ziels werden für die Anzeige zusammengezählt: eine Zahl je Intervall und Ziel statt einer je Takt.
# Summen, die gerundet 0 wären, erscheinen nicht. Der Schaden selbst bleibt unberührt.

const INTERVAL_MS: float = 1000.0
const SMALLEST: float = 0.005
const TOLERANCE: float = 0.0001


func _batcher() -> TickNumberBatcher:
	return TickNumberBatcher.create(INTERVAL_MS, SMALLEST)


func test_ticks_within_the_interval_wait_and_come_as_one_number() -> void:
	var batcher := _batcher()
	batcher.add(1, Vector2(10.0, 10.0), 0.5, 0.0)
	batcher.add(1, Vector2(12.0, 10.0), 0.25, 500.0)

	assert_eq(batcher.take_due(999.0).size(), 0, "noch nicht fällig")
	var due := batcher.take_due(INTERVAL_MS)

	assert_eq(due.size(), 1)
	assert_almost_eq(due[0].amount, 0.75, TOLERANCE)
	assert_eq(due[0].position, Vector2(12.0, 10.0), "die letzte Stelle des Ziels")
	assert_eq(batcher.get_pending_count(), 0)


func test_each_target_has_its_own_number() -> void:
	var batcher := _batcher()
	batcher.add(1, Vector2.ZERO, 1.0, 0.0)
	batcher.add(2, Vector2.ZERO, 2.0, 0.0)

	var due := batcher.take_due(INTERVAL_MS)

	assert_eq(due.size(), 2)
	assert_almost_eq(due[0].amount + due[1].amount, 3.0, TOLERANCE)


func test_the_rest_after_the_last_tick_still_comes() -> void:
	var batcher := _batcher()
	for tick in 4:
		batcher.add(1, Vector2.ZERO, 1.0, tick * 500.0)
	var shown := 0.0
	for number in batcher.take_due(1500.0):
		shown += number.amount
	for number in batcher.take_due(1500.0 + INTERVAL_MS):
		shown += number.amount

	assert_almost_eq(shown, 4.0, TOLERANCE, "alle Takte erscheinen, auch der letzte")


func test_a_sum_that_would_round_to_zero_is_not_shown() -> void:
	var batcher := _batcher()
	batcher.add(1, Vector2.ZERO, SMALLEST / 2.0, 0.0)
	batcher.add(1, Vector2.ZERO, SMALLEST / 4.0, 100.0)

	assert_eq(batcher.take_due(INTERVAL_MS).size(), 0)
	assert_eq(batcher.get_pending_count(), 0, "verworfen, nicht aufgehoben")


func test_without_interval_every_tick_is_due_at_once() -> void:
	var batcher := TickNumberBatcher.create(0.0, SMALLEST)
	batcher.add(1, Vector2.ZERO, 1.0, 0.0)

	assert_eq(batcher.take_due(0.0).size(), 1)
