extends GutTest

# Neu (PRD Elemente und Zustände 6.6, Etappe 6a): Im Boss-Kampf setzt Feuer in Brand (Werte wie im
# Dungeon, ohne Talente), Blitz schockt (Krits auf das geschockte Ziel machen mehr), Frost füllt die
# Frostleiste: Schaden / maximales Leben × `boss_buildup_factor`. Voll ist das Ziel spröde (mehr
# Schaden aus allen Quellen), danach ist die Leiste eine Zeit lang gesperrt. Bosse frieren nicht ein
# und werden nicht langsamer. Werte aus der echten Config.

const CONFIG_PATH: String = "res://src/config/combat/status_effect_config.tres"
const BOSS: int = 0
const MAX_HP: float = 1000.0
const TOLERANCE: float = 0.0001

var _rules: StatusEffectConfig


func before_all() -> void:
	_rules = load(CONFIG_PATH) as StatusEffectConfig


func _conditions() -> BossConditions:
	return BossConditions.create(_rules)


## Schaden je Brand-Takt aus einem Treffer, aus der Config.
func _tick_of(hit_damage: float, status_power: float = 0.0) -> float:
	return (
		hit_damage
		* _rules.burn_base_damage_per_s_percent
		/ 100.0
		* (1.0 + status_power)
		* _rules.burn_tick_ms
		/ 1000.0
	)


## Frostschaden, der die Leiste eines Ziels mit `MAX_HP` Leben genau füllt.
func _filling_damage() -> float:
	return BossFrostGauge.MAX_FROST / _rules.boss_buildup_factor * MAX_HP


func _sum_ticks(conditions: BossConditions, duration_ms: float) -> float:
	var total := 0.0
	var elapsed_ms := 0.0
	while elapsed_ms < duration_ms:
		for tick in conditions.advance(100.0):
			total += tick.damage
		elapsed_ms += 100.0
	return total


func test_a_fire_hit_burns_the_boss_with_the_values_of_the_dungeon() -> void:
	var conditions := _conditions()

	conditions.apply(BOSS, Element.Kind.FIRE, 0.0, 100.0, MAX_HP)

	assert_eq(conditions.advance(_rules.burn_tick_ms - 1.0).size(), 0, "noch kein Takt")
	var ticks := conditions.advance(1.0)
	assert_eq(ticks.size(), 1)
	assert_eq(ticks[0].target_id, BOSS)
	assert_almost_eq(ticks[0].damage, _tick_of(100.0), TOLERANCE)
	assert_eq(ticks[0].lifesteal_coefficient, _rules.burn_lifesteal_coefficient)


func test_the_burn_lasts_its_duration_and_ends() -> void:
	var conditions := _conditions()
	conditions.apply(BOSS, Element.Kind.FIRE, 0.0, 100.0, MAX_HP)
	var tick_count := _rules.burn_duration_ms / _rules.burn_tick_ms

	assert_almost_eq(
		_sum_ticks(conditions, _rules.burn_duration_ms + 2000.0),
		_tick_of(100.0) * tick_count,
		TOLERANCE
	)


func test_status_power_strengthens_the_burn() -> void:
	var conditions := _conditions()

	conditions.apply(BOSS, Element.Kind.FIRE, 0.5, 100.0, MAX_HP)

	assert_almost_eq(
		conditions.advance(_rules.burn_tick_ms)[0].damage, _tick_of(100.0, 0.5), TOLERANCE
	)


func test_a_lightning_hit_makes_crits_on_the_shocked_boss_stronger() -> void:
	var conditions := _conditions()
	var bonus := 1.0 + _rules.shock_crit_damage_bonus_percent / 100.0

	assert_eq(conditions.get_hit_factor(BOSS, true), 1.0, "vor dem Schock")
	conditions.apply(BOSS, Element.Kind.LIGHTNING, 0.0, 10.0, MAX_HP)

	assert_almost_eq(conditions.get_hit_factor(BOSS, true), bonus, TOLERANCE)
	assert_eq(conditions.get_hit_factor(BOSS, false), 1.0, "ohne Krit nichts")
	assert_eq(conditions.advance(_rules.burn_tick_ms).size(), 0, "Blitz brennt nicht")
	conditions.advance(_rules.shock_duration_ms)
	assert_eq(conditions.get_hit_factor(BOSS, true), 1.0, "abgelaufen")


func test_status_power_strengthens_the_shock() -> void:
	var conditions := _conditions()

	conditions.apply(BOSS, Element.Kind.LIGHTNING, 0.5, 10.0, MAX_HP)

	assert_almost_eq(
		conditions.get_hit_factor(BOSS, true),
		1.0 + _rules.shock_crit_damage_bonus_percent * 1.5 / 100.0,
		TOLERANCE
	)


func test_frost_fills_the_bar_relative_to_the_life_of_the_target() -> void:
	var conditions := _conditions()

	conditions.apply(BOSS, Element.Kind.FROST, 0.0, 50.0, MAX_HP)

	var gauge := conditions.get_target(BOSS).frost
	assert_almost_eq(gauge.frost, 50.0 / MAX_HP * _rules.boss_buildup_factor, TOLERANCE)
	assert_false(gauge.is_brittle())
	assert_eq(conditions.get_hit_factor(BOSS, false), 1.0, "nicht voll: kein Zuschlag")
	assert_eq(conditions.advance(_rules.burn_tick_ms).size(), 0, "Frost brennt nicht")


func test_status_power_fills_the_bar_faster() -> void:
	var conditions := _conditions()

	conditions.apply(BOSS, Element.Kind.FROST, 0.5, 50.0, MAX_HP)

	assert_almost_eq(
		conditions.get_target(BOSS).frost.frost,
		50.0 / MAX_HP * _rules.boss_buildup_factor * 1.5,
		TOLERANCE
	)


func test_a_full_bar_makes_the_boss_brittle_then_locks_it() -> void:
	var conditions := _conditions()
	var brittle_factor := 1.0 + _rules.brittle_damage_taken_percent / 100.0

	conditions.apply(BOSS, Element.Kind.FROST, 0.0, _filling_damage(), MAX_HP)

	var gauge := conditions.get_target(BOSS).frost
	assert_true(gauge.is_brittle())
	assert_eq(gauge.frost, 0.0, "die Leiste ist danach leer")
	assert_almost_eq(conditions.get_hit_factor(BOSS, false), brittle_factor, TOLERANCE)
	assert_almost_eq(conditions.get_hit_factor(BOSS, true), brittle_factor, TOLERANCE)
	assert_almost_eq(gauge.get_shown_fraction(), 1.0, TOLERANCE)

	conditions.advance(_rules.brittle_duration_ms - 1.0)
	assert_true(gauge.is_brittle(), "kurz vor dem Ende noch spröde")
	conditions.advance(1.0)
	assert_false(gauge.is_brittle())
	assert_eq(conditions.get_hit_factor(BOSS, false), 1.0)
	assert_true(gauge.is_immune(), "danach gesperrt")
	conditions.apply(BOSS, Element.Kind.FROST, 0.0, _filling_damage(), MAX_HP)
	assert_eq(gauge.frost, 0.0, "die Sperre nimmt nichts an")
	assert_false(gauge.is_brittle())

	conditions.advance(_rules.brittle_immunity_ms)
	assert_false(gauge.is_immune())
	conditions.apply(BOSS, Element.Kind.FROST, 0.0, 50.0, MAX_HP)
	assert_gt(gauge.frost, 0.0, "nach der Sperre füllt sie sich wieder")


func test_frost_hits_while_brittle_do_not_lengthen_it() -> void:
	var conditions := _conditions()
	conditions.apply(BOSS, Element.Kind.FROST, 0.0, _filling_damage(), MAX_HP)

	conditions.advance(1000.0)
	conditions.apply(BOSS, Element.Kind.FROST, 0.0, _filling_damage(), MAX_HP)

	assert_almost_eq(
		conditions.get_target(BOSS).frost.brittle_remaining_ms,
		_rules.brittle_duration_ms - 1000.0,
		TOLERANCE
	)


func test_the_bar_sinks_after_the_pause_like_the_cold() -> void:
	var conditions := _conditions()
	conditions.apply(BOSS, Element.Kind.FROST, 0.0, 50.0, MAX_HP)
	var filled := 50.0 / MAX_HP * _rules.boss_buildup_factor
	var gauge := conditions.get_target(BOSS).frost

	conditions.advance(_rules.chill_decay_delay_ms)
	assert_almost_eq(gauge.frost, filled, TOLERANCE, "die Pause")
	conditions.advance(1000.0)
	assert_almost_eq(gauge.frost, filled - _rules.chill_decay_per_s, TOLERANCE)


func test_brittle_strengthens_the_burn_ticks_too() -> void:
	var conditions := _conditions()
	conditions.apply(BOSS, Element.Kind.FIRE, 0.0, 100.0, MAX_HP)
	conditions.apply(BOSS, Element.Kind.FROST, 0.0, _filling_damage(), MAX_HP)

	var ticks := conditions.advance(_rules.burn_tick_ms)

	assert_almost_eq(
		ticks[0].damage,
		_tick_of(100.0) * (1.0 + _rules.brittle_damage_taken_percent / 100.0),
		TOLERANCE
	)


func test_a_target_without_known_life_has_no_frost_bar() -> void:
	var conditions := _conditions()

	conditions.apply(7, Element.Kind.FROST, 0.0, 10000.0, 0.0)

	assert_eq(conditions.get_target(7).frost.frost, 0.0)
	assert_eq(conditions.get_hit_factor(7, false), 1.0)


func test_no_element_and_no_config_apply_nothing() -> void:
	var conditions := _conditions()
	conditions.apply(BOSS, Element.Kind.NONE, 0.0, 100.0, MAX_HP)
	assert_null(conditions.get_target(BOSS))

	var without_config := BossConditions.create(null)
	without_config.apply(BOSS, Element.Kind.FIRE, 0.0, 100.0, MAX_HP)
	assert_null(without_config.get_target(BOSS))
	assert_eq(without_config.advance(1000.0).size(), 0)


func test_each_target_has_its_own_conditions_and_vanished_ones_are_forgotten() -> void:
	var conditions := _conditions()
	conditions.apply(BOSS, Element.Kind.FIRE, 0.0, 100.0, MAX_HP)
	conditions.apply(3, Element.Kind.LIGHTNING, 0.0, 10.0, 0.0)

	assert_eq(conditions.get_hit_factor(BOSS, true), 1.0, "der Schock liegt auf dem anderen")
	conditions.forget_all_except([BOSS] as Array[int])

	assert_null(conditions.get_target(3))
	assert_not_null(conditions.get_target(BOSS))


func test_the_boss_parameters_take_the_boss_factor_for_frost() -> void:
	var frost := StatusParams.for_boss_hit(_rules, Element.Kind.FROST, 0.0)
	var fire := StatusParams.for_boss_hit(_rules, Element.Kind.FIRE, 0.0)

	assert_eq(frost.chill_buildup_factor, _rules.boss_buildup_factor)
	assert_eq(fire.damage_per_s_percent, _rules.burn_base_damage_per_s_percent)
	assert_eq(fire.spread_count, 0, "kein Lauffeuer im Boss-Kampf")
	assert_null(StatusParams.for_boss_hit(_rules, Element.Kind.NONE, 0.0))
