extends GutTest

# Neu (PRD Barriere/Schwarzglut/Verderben 6.4, Etappe 8): was die zweischneidigen Boni je Wurf tun.
# Aderlass kostet Leben (nie tödlich, die Barriere zahlt nicht), Instabil lässt Würfe doppelt kommen
# oder ausfallen (Zufall nur aus dem übergebenen RNG und nur mit dem Bonus), Glaskern erhöht den
# Schaden an der Figur.

const TOLERANCE: float = 0.0001

var _corruption: RuneCorruptionConfig


func before_all() -> void:
	_corruption = SaveFixture.load_content().runes.corruption


func _shape(bonus_ids: Array[StringName]) -> CorruptionShape:
	var shape := CorruptionShape.new()
	for bonus_id in bonus_ids:
		_corruption.get_bonus(bonus_id).add_to(shape, Element.Kind.NONE)
	return shape


func _vitals(max_hp: float, barrier: float = 0.0) -> PlayerVitals:
	var vitals := PlayerVitals.create(max_hp, BarrierConfig.new())
	vitals.set_maximums(max_hp, barrier)
	return vitals


func test_bloodletting_costs_life_but_never_the_barrier() -> void:
	var vitals := _vitals(200.0, 50.0)
	vitals.barrier = 50.0
	var cost_share := (
		(_corruption.get_bonus(&"bloodletting") as BloodlettingBonusDef).life_cost_percent / 100.0
	)

	var paid := CorruptionCast.pay_life(_shape([&"bloodletting"]), vitals)

	assert_almost_eq(paid, 200.0 * cost_share, TOLERANCE)
	assert_almost_eq(vitals.hp, 200.0 - 200.0 * cost_share, TOLERANCE)
	assert_almost_eq(vitals.barrier, 50.0, TOLERANCE)


func test_bloodletting_is_never_lethal() -> void:
	var vitals := _vitals(200.0)
	vitals.hp = 1.5

	CorruptionCast.pay_life(_shape([&"bloodletting"]), vitals)
	assert_almost_eq(vitals.hp, 1.0, TOLERANCE)
	CorruptionCast.pay_life(_shape([&"bloodletting"]), vitals)
	assert_almost_eq(vitals.hp, 1.0, TOLERANCE)
	assert_true(vitals.is_alive())


func test_without_bloodletting_nothing_is_paid() -> void:
	var vitals := _vitals(200.0)

	assert_eq(CorruptionCast.pay_life(CorruptionShape.new(), vitals), 0.0)
	assert_eq(vitals.hp, 200.0)


func test_without_unstable_the_rng_is_not_touched() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var state := rng.state

	assert_eq(CorruptionCast.roll_copies(CorruptionShape.new(), rng), 1)
	assert_eq(rng.state, state)


func test_unstable_doubles_and_fizzles_with_its_chances() -> void:
	var unstable := _corruption.get_bonus(&"unstable") as UnstableBonusDef
	var shape := _shape([&"unstable"])
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	var counts: Dictionary[int, int] = {0: 0, 1: 0, 2: 0}
	var rolls := 10000
	for roll in rolls:
		counts[CorruptionCast.roll_copies(shape, rng)] += 1

	assert_almost_eq(counts[0] / float(rolls), unstable.fizzle_chance_percent / 100.0, 0.015)
	assert_almost_eq(counts[2] / float(rolls), unstable.double_chance_percent / 100.0, 0.015)


func test_the_second_copy_flies_at_an_angle() -> void:
	var shape := _shape([&"unstable"])
	var origin := Vector2(100.0, 100.0)
	var aim := Vector2(300.0, 100.0)

	assert_eq(CorruptionCast.aim_of_copy(aim, origin, 0, shape), aim)
	var second := CorruptionCast.aim_of_copy(aim, origin, 1, shape)
	assert_almost_eq(rad_to_deg((second - origin).angle()), shape.double_cast_angle_deg, TOLERANCE)
	assert_almost_eq((second - origin).length(), 200.0, TOLERANCE)


func test_glass_core_raises_the_damage_taken() -> void:
	var vitals := _vitals(200.0)
	vitals.damage_taken_factor = _shape([&"glass_core"]).damage_taken_factor

	vitals.take_damage(100.0)

	assert_almost_eq(vitals.hp, 200.0 - 115.0, TOLERANCE)
