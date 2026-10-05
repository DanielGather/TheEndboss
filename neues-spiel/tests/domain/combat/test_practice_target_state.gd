extends GutTest

# Neu, ohne TS-Vorlage: der Zustand des Übungsziels (Debug-Hilfe der Phase 7b, damit sich die
# Angriffe ohne Boss prüfen lassen): ein Kreis mit Leben, der Treffer zählt, Krit merkt und den
# letzten Schaden. Er hat Zustand und wird verändert (`take_hit`, `register_miss`). Wie beim Boss
# der Referenz (`applyDamageToBoss`) zählt der Schaden voll, auch der Überlauf: Die Summe ist
# dieselbe Zahl, aus der der Lebensraub rechnet. Ist das Leben aufgebraucht, füllt es sich wieder
# (das Ziel bleibt zum Üben stehen) und der Zähler "besiegt" steigt.


func _hit(damage: float, is_crit: bool = false) -> DamageRoll:
	return DamageRoll.create(damage, is_crit)


func test_a_new_target_has_full_life_and_nothing_counted() -> void:
	var target := PracticeTargetState.create(100.0)

	assert_eq(target.max_hp, 100.0)
	assert_eq(target.hp, 100.0)
	assert_eq(target.hit_count, 0)
	assert_eq(target.crit_count, 0)
	assert_eq(target.miss_count, 0)
	assert_eq(target.defeat_count, 0)
	assert_eq(target.total_damage, 0.0)
	assert_false(target.has_been_hit())


func test_a_hit_lowers_the_life_and_is_counted() -> void:
	var target := PracticeTargetState.create(100.0)

	target.take_hit(_hit(12.5))

	assert_eq(target.hp, 87.5)
	assert_eq(target.hit_count, 1)
	assert_eq(target.crit_count, 0)
	assert_true(target.has_been_hit())


func test_the_last_damage_and_crit_are_remembered() -> void:
	var target := PracticeTargetState.create(100.0)

	target.take_hit(_hit(3.0, false))
	assert_eq(target.last_damage, 3.0)
	assert_false(target.last_was_crit)

	target.take_hit(_hit(6.0, true))
	assert_eq(target.last_damage, 6.0)
	assert_true(target.last_was_crit)


func test_crits_are_counted_apart_from_hits() -> void:
	var target := PracticeTargetState.create(1000.0)

	target.take_hit(_hit(1.0, true))
	target.take_hit(_hit(1.0, false))
	target.take_hit(_hit(1.0, true))

	assert_eq(target.hit_count, 3)
	assert_eq(target.crit_count, 2)


func test_the_total_damage_adds_up_every_hit() -> void:
	var target := PracticeTargetState.create(1000.0)

	target.take_hit(_hit(1.5))
	target.take_hit(_hit(2.5, true))
	target.take_hit(_hit(4.0))

	assert_eq(target.total_damage, 8.0)


func test_when_the_life_runs_out_the_target_is_defeated_and_full_again() -> void:
	var target := PracticeTargetState.create(100.0)

	target.take_hit(_hit(60.0))
	target.take_hit(_hit(40.0))

	assert_eq(target.defeat_count, 1)
	assert_eq(target.hp, 100.0)
	assert_eq(target.hit_count, 2)


func test_one_hit_short_of_the_end_is_no_defeat() -> void:
	var target := PracticeTargetState.create(100.0)

	target.take_hit(_hit(99.5))

	assert_eq(target.defeat_count, 0)
	assert_eq(target.hp, 0.5)


func test_the_overflow_still_counts_as_damage_dealt() -> void:
	# Leben 10, Treffer 25: besiegt, die vollen 25 zählen (vor dem Überlauf, wie `damageDealt`).
	var target := PracticeTargetState.create(10.0)

	target.take_hit(_hit(25.0))

	assert_eq(target.total_damage, 25.0)
	assert_eq(target.last_damage, 25.0)
	assert_eq(target.defeat_count, 1)


func test_after_a_defeat_the_next_hit_starts_from_full_life() -> void:
	var target := PracticeTargetState.create(100.0)
	target.take_hit(_hit(150.0))

	target.take_hit(_hit(30.0))

	assert_eq(target.hp, 70.0)
	assert_eq(target.defeat_count, 1)


func test_a_miss_is_counted_and_changes_nothing_else() -> void:
	var target := PracticeTargetState.create(100.0)

	target.register_miss()
	target.register_miss()

	assert_eq(target.miss_count, 2)
	assert_eq(target.hp, 100.0)
	assert_eq(target.hit_count, 0)
	assert_false(target.has_been_hit())


func test_the_life_fraction_is_the_life_over_the_maximum() -> void:
	var target := PracticeTargetState.create(200.0)
	assert_eq(target.get_hp_fraction(), 1.0)

	target.take_hit(_hit(50.0))

	assert_eq(target.get_hp_fraction(), 0.75)
