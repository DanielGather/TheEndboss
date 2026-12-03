extends GutTest

# Neu (PRD Elemente und Zustände 6.3, Etappe 4): Frost-Treffer füllen die Kälte eines Gegners (0 bis
# 100) im Verhältnis zu seinem Leben: Schaden / maximales Leben × `chill_buildup_factor`. Kälte
# macht langsamer, nach einer Pause sinkt sie; bei 100 friert der Gegner ein, danach ist die Kälte 0
# und er nimmt eine Zeit lang keine an. Elite sind halb so lange eingefroren. Werte aus der echten
# Config.

const CONFIG_PATH: String = "res://src/config/combat/status_effect_config.tres"
const MAX_HP: float = 1000.0
const TOLERANCE: float = 0.0001

var _rules: StatusEffectConfig


func before_all() -> void:
	_rules = load(CONFIG_PATH) as StatusEffectConfig


func _status() -> StatusParams:
	var hit := AbilityHit.create("1", 1.0)
	hit.element = Element.Kind.FROST
	return StatusParams.for_hit(_rules, hit)


## Die Kälte, die dieser Frostschaden an einem Gegner mit `MAX_HP` Leben füllt, aus der Config.
func _cold_of(damage: float) -> float:
	return damage / MAX_HP * _rules.chill_buildup_factor


func _chilled(damage: float, is_elite: bool = false) -> EnemyChill:
	var chill := EnemyChill.new()
	chill.add(_status(), damage, MAX_HP, is_elite)
	return chill


## Schaden, der die Kälte genau füllt.
func _freezing_damage() -> float:
	return EnemyChill.MAX_CHILL / _rules.chill_buildup_factor * MAX_HP


func test_a_frost_hit_carries_the_chill_status_and_no_other_element_does() -> void:
	assert_eq(_status().element, Element.Kind.FROST)
	assert_eq(_status().chill_buildup_factor, _rules.chill_buildup_factor)
	for kind: Element.Kind in [Element.Kind.NONE, Element.Kind.LIGHTNING]:
		var hit := AbilityHit.create("1", 1.0)
		hit.element = kind
		var status := StatusParams.for_hit(_rules, hit)
		assert_true(status == null or status.element != Element.Kind.FROST)


func test_twenty_weak_frost_hits_fill_as_much_cold_as_one_as_big() -> void:
	var weak := EnemyChill.new()
	for _hit in 20:
		weak.add(_status(), 5.0, MAX_HP, false)
	var strong := _chilled(100.0)

	assert_almost_eq(strong.chill, _cold_of(100.0), TOLERANCE)
	assert_almost_eq(weak.chill, strong.chill, TOLERANCE)
	assert_false(strong.is_frozen(), "noch keine volle Kälte")


func test_cold_slows_in_proportion_up_to_the_max_slow() -> void:
	var chill := _chilled(100.0)

	var slow_percent := _cold_of(100.0) / EnemyChill.MAX_CHILL * _rules.chill_max_slow_percent
	assert_almost_eq(chill.get_speed_factor(), 1.0 - slow_percent / 100.0, TOLERANCE)
	assert_eq(EnemyChill.new().get_speed_factor(), 1.0, "ohne Kälte volles Tempo")


func test_cold_waits_after_the_last_frost_hit_then_decays() -> void:
	var chill := _chilled(200.0)
	var start := chill.chill

	chill.advance(_rules.chill_decay_delay_ms)
	assert_almost_eq(chill.chill, start, TOLERANCE, "in der Pause bleibt sie")
	chill.advance(1000.0)
	assert_almost_eq(chill.chill, start - _rules.chill_decay_per_s, TOLERANCE)

	var long_frame := _chilled(200.0)
	long_frame.advance(_rules.chill_decay_delay_ms + 500.0)
	assert_almost_eq(
		long_frame.chill, start - _rules.chill_decay_per_s * 0.5, TOLERANCE, "ein langes Bild"
	)
	long_frame.advance(100000.0)
	assert_eq(long_frame.chill, 0.0, "nie unter 0")


func test_a_new_frost_hit_restarts_the_pause() -> void:
	var chill := _chilled(100.0)
	chill.advance(_rules.chill_decay_delay_ms - 1.0)

	chill.add(_status(), 100.0, MAX_HP, false)
	chill.advance(_rules.chill_decay_delay_ms - 1.0)

	assert_almost_eq(chill.chill, 2.0 * _cold_of(100.0), TOLERANCE)


func test_full_cold_freezes_for_the_duration() -> void:
	var chill := _chilled(_freezing_damage())

	assert_true(chill.is_frozen())
	assert_eq(chill.get_speed_factor(), 0.0, "eingefroren steht er")
	chill.advance(_rules.freeze_duration_ms - 1.0)
	assert_true(chill.is_frozen())
	chill.advance(1.0)
	assert_false(chill.is_frozen())
	assert_eq(chill.chill, 0.0, "nach dem Auftauen ist die Kälte 0")
	assert_eq(chill.get_speed_factor(), 1.0)


func test_after_thawing_it_takes_no_cold_for_the_immunity_time() -> void:
	var chill := _chilled(_freezing_damage())
	chill.add(_status(), 100.0, MAX_HP, false)
	assert_almost_eq(chill.freeze_remaining_ms, _rules.freeze_duration_ms, TOLERANCE)
	chill.advance(_rules.freeze_duration_ms)

	chill.add(_status(), _freezing_damage(), MAX_HP, false)
	assert_eq(chill.chill, 0.0, "immun")
	assert_false(chill.is_frozen(), "auch 20 Geschosse frieren ihn nicht gleich wieder ein")
	chill.advance(_rules.freeze_immunity_ms - 1.0)
	chill.add(_status(), 100.0, MAX_HP, false)
	assert_eq(chill.chill, 0.0, "noch immun")

	chill.advance(1.0)
	chill.add(_status(), 100.0, MAX_HP, false)
	assert_almost_eq(chill.chill, _cold_of(100.0), TOLERANCE, "danach wieder")


func test_one_long_frame_thaws_and_runs_down_the_immunity() -> void:
	var chill := _chilled(_freezing_damage())

	chill.advance(_rules.freeze_duration_ms + _rules.freeze_immunity_ms)
	chill.add(_status(), 100.0, MAX_HP, false)

	assert_almost_eq(chill.chill, _cold_of(100.0), TOLERANCE)


func test_an_elite_stays_frozen_only_half_as_long() -> void:
	var chill := _chilled(_freezing_damage(), true)

	var expected := _rules.freeze_duration_ms * _rules.freeze_elite_duration_factor
	assert_almost_eq(chill.freeze_remaining_ms, expected, TOLERANCE)
	assert_eq(_rules.freeze_elite_duration_factor, 0.5, "PRD: halb so lang")
	chill.advance(expected)
	assert_false(chill.is_frozen())
