extends GutTest

# Neu (PRD Stäbe/Runen/Passivbaum 4.4, Etappe 3b): der Schussrhythmus `CastPattern`. Gleichmäßig:
# jede Abklingzeit ist die Basis. Salve mit 3 Schüssen im Abstand von 120 ms bei 500 ms Basis:
# 120, 120, dann 3 × 500 − 2 × 120 = 1260. Über eine Salve vergeht genau 3 × 500 ms, im Mittel
# bleibt die Zahl der Schüsse gleich.


func _cooldowns(
	pattern: CastPattern, base_ms: float, shots: int, interval_ms: float, count: int
) -> Array[float]:
	var cooldowns: Array[float] = []
	for shot_index in count:
		cooldowns.append(pattern.next_cooldown_ms(base_ms, shots, interval_ms))
	return cooldowns


func test_an_even_rhythm_keeps_the_base_cooldown() -> void:
	var pattern := CastPattern.new()

	assert_eq(_cooldowns(pattern, 500.0, 1, 0.0, 3), [500.0, 500.0, 500.0] as Array[float])


func test_a_volley_fires_fast_and_then_reloads_for_the_whole_volley() -> void:
	var pattern := CastPattern.new()

	assert_eq(
		_cooldowns(pattern, 500.0, 3, 120.0, 6),
		[120.0, 120.0, 1260.0, 120.0, 120.0, 1260.0] as Array[float]
	)


func test_a_volley_takes_as_long_as_the_same_shots_in_an_even_rhythm() -> void:
	var pattern := CastPattern.new()
	var total := 0.0
	for cooldown_ms in _cooldowns(pattern, 370.0, 3, 120.0, 3):
		total += cooldown_ms

	assert_almost_eq(total, 3.0 * 370.0, 0.0001)


func test_a_volley_is_never_slower_than_the_even_rhythm() -> void:
	# Mit 100 ms Basis wäre der Abstand von 120 ms ein Nachteil: Es bleibt bei 100 ms.
	var pattern := CastPattern.new()

	assert_eq(_cooldowns(pattern, 100.0, 3, 120.0, 3), [100.0, 100.0, 100.0] as Array[float])


func test_switching_back_to_an_even_rhythm_forgets_the_running_volley() -> void:
	var pattern := CastPattern.new()
	pattern.next_cooldown_ms(500.0, 3, 120.0)

	assert_eq(pattern.next_cooldown_ms(500.0, 1, 0.0), 500.0)
	assert_eq(_cooldowns(pattern, 500.0, 3, 120.0, 3), [120.0, 120.0, 1260.0] as Array[float])
