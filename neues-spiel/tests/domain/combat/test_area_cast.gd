extends GutTest

# Neu, ohne Vorbild in TheIdle: der Flächenzauber eines Boss. Solange das Schild steht, läuft er;
# ist die Zeit um, trifft er die ganze Arena mit tödlichem Schaden (genau einmal). Bricht das Schild
# vorher, ist er unterbrochen und beginnt bei der nächsten Erneuerung von vorn. Zahlen von Hand
# gerechnet: Dauer 10 000 ms.


func _cast(is_enabled: bool = true) -> AreaCast:
	var config := AreaCastConfig.new()
	config.cast_duration_ms = 10000.0
	config.is_enabled = is_enabled
	return AreaCast.create(config)


func test_a_new_cast_rests() -> void:
	var cast := _cast()

	assert_eq(cast.get_state(), AreaCast.State.IDLE)
	assert_false(cast.is_casting())
	assert_eq(cast.get_progress(), 0.0)


func test_the_damage_of_the_cast_is_lethal_for_every_life() -> void:
	assert_eq(AreaCast.LETHAL_DAMAGE, INF)
	assert_gt(AreaCast.LETHAL_DAMAGE, 1.0e12)


func test_with_a_shield_the_cast_begins() -> void:
	var cast := _cast()

	var has_hit := cast.advance(0.0, true)

	assert_false(has_hit)
	assert_true(cast.is_casting())
	assert_eq(cast.get_progress(), 0.0)


func test_the_progress_grows_with_the_time() -> void:
	var cast := _cast()

	cast.advance(2500.0, true)
	assert_eq(cast.get_progress(), 0.25)
	cast.advance(2500.0, true)

	assert_eq(cast.get_progress(), 0.5)


func test_the_cast_hits_exactly_when_the_time_is_up_and_only_once() -> void:
	var cast := _cast()

	assert_false(cast.advance(9999.0, true))
	assert_true(cast.advance(1.0, true), "genau nach 10 000 ms")
	assert_false(cast.advance(1000.0, true), "ein fertiger Zauber trifft nicht noch einmal")
	assert_eq(cast.get_state(), AreaCast.State.COMPLETED)
	assert_eq(cast.get_progress(), 1.0)


func test_one_long_frame_completes_the_cast() -> void:
	var cast := _cast()

	assert_true(cast.advance(60000.0, true))


func test_breaking_the_shield_interrupts_the_cast_and_resets_it() -> void:
	var cast := _cast()
	cast.advance(9000.0, true)

	var has_hit := cast.advance(100.0, false)

	assert_false(has_hit)
	assert_eq(cast.get_state(), AreaCast.State.IDLE)
	assert_eq(cast.get_progress(), 0.0)


func test_without_a_shield_the_cast_never_hits() -> void:
	var cast := _cast()

	for frame in 1000:
		assert_false(cast.advance(100.0, false))


func test_a_renewed_shield_starts_the_cast_from_the_beginning() -> void:
	var cast := _cast()
	cast.advance(9000.0, true)
	cast.advance(16.0, false)

	assert_false(cast.advance(9000.0, true), "9 000 ms reichen nicht noch einmal aus dem Rest")
	assert_eq(cast.get_progress(), 0.9)
	assert_true(cast.advance(1000.0, true))


func test_after_a_completed_cast_a_broken_and_renewed_shield_allows_another() -> void:
	var cast := _cast()
	cast.advance(10000.0, true)
	cast.advance(16.0, false)

	assert_eq(cast.get_state(), AreaCast.State.IDLE)
	assert_false(cast.advance(5000.0, true))
	assert_true(cast.advance(5000.0, true))


func test_a_disabled_cast_never_begins() -> void:
	var cast := _cast(false)

	for frame in 1000:
		assert_false(cast.advance(100.0, true))
	assert_eq(cast.get_state(), AreaCast.State.IDLE)
	assert_eq(cast.get_progress(), 0.0)


func test_an_interrupt_resets_a_running_and_a_completed_cast() -> void:
	var cast := _cast()
	cast.advance(5000.0, true)
	cast.interrupt()
	assert_eq(cast.get_state(), AreaCast.State.IDLE)
	assert_eq(cast.get_progress(), 0.0)

	cast.advance(10000.0, true)
	cast.interrupt()
	assert_eq(cast.get_state(), AreaCast.State.IDLE)
	assert_false(cast.advance(9000.0, true), "von vorn")
