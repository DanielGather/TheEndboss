extends GutTest

# Neu (PRD Berufungen und Passivbaum 4.3, Etappe 3): Donnerschlag zählt Treffer; jeder zehnte ruft
# einen Blitzschlag, höchstens 2 in jeder Sekunde. Ist die Grenze erreicht, ruft der nächste Treffer
# mit Platz den Schlag.


func _counter() -> ThunderStrikeCounter:
	return ThunderStrikeCounter.create(ThunderStrikeRule.new())


func _count(counter: ThunderStrikeCounter, hits: int, now_ms: float) -> int:
	var strikes := 0
	for _hit in hits:
		strikes += 1 if counter.count_hit(now_ms) else 0
	return strikes


func test_every_tenth_hit_calls_a_strike() -> void:
	var counter := _counter()

	assert_eq(_count(counter, 9, 0.0), 0)
	assert_true(counter.count_hit(0.0), "der zehnte")
	assert_eq(_count(counter, 9, 5000.0), 0)
	assert_true(counter.count_hit(5000.0))


func test_at_most_two_strikes_per_second() -> void:
	var counter := _counter()

	assert_eq(_count(counter, 100, 0.0), 2)
	assert_false(counter.count_hit(999.0), "noch in derselben Sekunde")
	assert_true(counter.count_hit(1000.0), "der wartende Schlag kommt mit dem nächsten Treffer")
	assert_eq(_count(counter, 10, 1000.0), 1, "der nächste zehnte, der zweite in dieser Sekunde")
	assert_eq(_count(counter, 100, 1500.0), 0, "zwei Schläge seit 1000 ms")


func test_without_rule_no_hit_strikes() -> void:
	var counter := ThunderStrikeCounter.create(null)

	assert_eq(_count(counter, 100, 0.0), 0)
