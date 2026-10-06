extends GutTest

# Portiert aus meteorStrike.test.ts (TheIdle, features/dungeon/model/), 5 Tests. Der Meteor-Zustand
# (`MeteorStrike`, `tickMeteorStrikes`) ist dieselbe Zustandsmaschine wie die Gefahrenzone des
# Boss-Kampfs (`HazardZone`, Phase 7c: Warnung, aktiv, weg, Treffer höchstens einmal); ein eigenes
# `MeteorStrike` gäbe es doppelt (siehe NOTES.md, Phase 8a). Die Tests der Referenz laufen
# deshalb gegen `HazardZone` und halten fest, dass sie das Verhalten der Meteore abdeckt. Die
# Zahlen sind die der Referenz (Warnung 800 ms, aktiv 400 ms, Radius 90).

const WARNING_MS: float = 800.0
const ACTIVE_MS: float = 400.0
const RADIUS: float = 90.0


func _make_warning_strike(strike_id: int = 1, remaining_ms: float = WARNING_MS) -> HazardZone:
	return HazardZone.create(
		strike_id, Vector2.ZERO, RADIUS, HazardZone.State.WARNING, remaining_ms, ACTIVE_MS, false
	)


func _make_active_strike(remaining_ms: float, has_hit: bool) -> HazardZone:
	return HazardZone.create(
		1, Vector2.ZERO, RADIUS, HazardZone.State.ACTIVE, remaining_ms, ACTIVE_MS, has_hit
	)


func _tick(strikes: Array[HazardZone], delta_ms: float) -> Array[HazardZone]:
	return HazardZone.tick_all(strikes, delta_ms)


func test_counts_down_remaining_ms_while_still_warning() -> void:
	var ticked := _tick([_make_warning_strike(1, 800.0)], 300.0)

	assert_eq(ticked[0].state, HazardZone.State.WARNING)
	assert_eq(ticked[0].remaining_ms, 500.0)


func test_transitions_from_warning_to_active_resetting_to_the_active_duration() -> void:
	var ticked := _tick([_make_warning_strike(1, 100.0)], 150.0)

	assert_eq(ticked[0].state, HazardZone.State.ACTIVE)
	assert_eq(ticked[0].remaining_ms, 400.0)
	assert_false(ticked[0].has_hit)


func test_counts_down_remaining_ms_while_active_preserving_has_hit() -> void:
	var ticked := _tick([_make_active_strike(400.0, true)], 150.0)

	assert_eq(ticked[0].state, HazardZone.State.ACTIVE)
	assert_eq(ticked[0].remaining_ms, 250.0)
	assert_true(ticked[0].has_hit)


func test_removes_a_strike_once_its_active_duration_is_exhausted() -> void:
	var ticked := _tick([_make_active_strike(100.0, false)], 150.0)

	assert_eq(ticked.size(), 0)


func test_ticks_multiple_independent_strikes_without_cross_affecting_each_other() -> void:
	var strikes: Array[HazardZone] = [_make_warning_strike(1, 50.0), _make_warning_strike(2, 800.0)]

	var ticked := _tick(strikes, 100.0)

	assert_eq(ticked.size(), 2)
	assert_eq(ticked[0].id, 1)
	assert_eq(ticked[0].state, HazardZone.State.ACTIVE)
	assert_eq(ticked[1].id, 2)
	assert_eq(ticked[1].state, HazardZone.State.WARNING)
