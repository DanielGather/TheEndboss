extends GutTest

# Neu, ohne Vorbild in TheIdle (PRD Boss3_Seelenhirte, Abschnitt 3.8): der Berserker. Nach 480 s
# Kampfzeit beginnt ein tödlicher Zauber von 8 s, den nichts unterbricht. Er beginnt erst, wenn der
# Boss kämpft (`may_begin`); die Kampfzeit läuft trotzdem. Überlebt die Figur, beginnt er von vorn.
# 0 Sekunden oder `enabled = false` schalten ihn ab.

const STEP_MS: float = 100.0


func _config() -> BerserkConfig:
	return SoulShepherdFixture.gameplay_config().berserk


func _steps(berserk: Berserk, count: int, may_begin: bool = true) -> float:
	var damage := 0.0
	for step in count:
		damage += berserk.advance(STEP_MS, may_begin)
	return damage


func test_the_berserk_begins_after_its_fight_time() -> void:
	var berserk := Berserk.create(_config())

	_steps(berserk, 4799)
	assert_false(berserk.is_active())
	_steps(berserk, 1)

	assert_true(berserk.is_active())
	assert_true(berserk.consume_started())
	assert_false(berserk.consume_started())


func test_the_full_cast_is_lethal_after_eight_seconds() -> void:
	var berserk := Berserk.create(_config())
	_steps(berserk, 4800)

	assert_eq(_steps(berserk, 79), 0.0)
	assert_almost_eq(berserk.get_progress(), 0.9875, 0.0001)
	assert_almost_eq(berserk.get_remaining_ms(), 100.0, 0.0001)
	var damage := _steps(berserk, 1)

	assert_eq(damage, AreaCast.LETHAL_DAMAGE)
	assert_true(berserk.consume_completed())
	assert_false(berserk.consume_completed())


func test_a_survived_cast_begins_again() -> void:
	var berserk := Berserk.create(_config())
	_steps(berserk, 4880)

	_steps(berserk, 40)

	assert_true(berserk.is_active())
	assert_almost_eq(berserk.get_progress(), 0.5, 0.0001)


func test_it_waits_until_the_boss_fights_but_the_time_runs() -> void:
	var berserk := Berserk.create(_config())

	_steps(berserk, 4900, false)
	assert_false(berserk.is_active())
	_steps(berserk, 1)

	assert_true(berserk.is_active())


func test_zero_seconds_or_switched_off_mean_never() -> void:
	var never := _config()
	never.berserk_after_s = 0.0
	var off := _config()
	off.enabled = false
	var berserks: Array[Berserk] = [Berserk.create(never), Berserk.create(off)]

	for berserk in berserks:
		assert_eq(_steps(berserk, 6000), 0.0)
		assert_false(berserk.is_active())
