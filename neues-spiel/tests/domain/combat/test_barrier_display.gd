extends GutTest
## Was die Anzeige der Barriere aus zwei aufeinanderfolgenden Bildern liest (PRD Barriere 4.3):
## Treffer, Brechen, Aufbauen von unten; nichts bei einem nur begrenzten Maximum oder beim Tod.


func _shown(barrier: float, max_barrier: float) -> BarrierDisplay:
	var display := BarrierDisplay.new()
	display.observe(barrier, max_barrier, true)
	return display


func test_without_barrier_nothing_is_shown_and_nothing_happens() -> void:
	var display := BarrierDisplay.new()
	assert_eq(display.observe(0.0, 0.0, true), BarrierDisplay.Cue.NONE)
	assert_false(display.is_shown())


func test_the_first_reading_shows_the_fill_without_a_cue() -> void:
	var display := BarrierDisplay.new()
	assert_eq(display.observe(10.0, 40.0, true), BarrierDisplay.Cue.NONE)
	assert_true(display.is_shown())
	assert_almost_eq(display.get_fraction(), 0.25, 0.0001)


func test_a_drop_that_leaves_some_barrier_is_a_hit() -> void:
	var display := _shown(40.0, 40.0)
	assert_eq(display.observe(25.0, 40.0, true), BarrierDisplay.Cue.HIT)
	assert_false(display.is_rebuilding())


func test_a_drop_to_zero_breaks_it_and_it_rebuilds_until_full() -> void:
	var display := _shown(40.0, 40.0)
	assert_eq(display.observe(0.0, 40.0, true), BarrierDisplay.Cue.BROKEN)
	assert_true(display.is_shown(), "die leere Hülle zeigt das Aufbauen")
	assert_true(display.is_rebuilding())
	assert_eq(display.observe(10.0, 40.0, true), BarrierDisplay.Cue.NONE)
	assert_true(display.is_rebuilding())
	display.observe(40.0, 40.0, true)
	assert_false(display.is_rebuilding(), "voll = fertig aufgebaut")


func test_a_hit_on_an_empty_barrier_breaks_nothing() -> void:
	var display := _shown(40.0, 40.0)
	display.observe(0.0, 40.0, true)
	assert_eq(display.observe(0.0, 40.0, true), BarrierDisplay.Cue.NONE)


func test_a_lower_maximum_that_only_limits_it_is_no_hit() -> void:
	var display := _shown(40.0, 40.0)
	assert_eq(display.observe(30.0, 30.0, true), BarrierDisplay.Cue.NONE)


func test_a_maximum_of_zero_hides_it_without_breaking() -> void:
	var display := _shown(40.0, 40.0)
	assert_eq(display.observe(0.0, 0.0, true), BarrierDisplay.Cue.NONE)
	assert_false(display.is_shown())


func test_a_dead_figure_hides_it_without_a_cue() -> void:
	var display := _shown(40.0, 40.0)
	assert_eq(display.observe(40.0, 40.0, false), BarrierDisplay.Cue.NONE)
	assert_false(display.is_shown())


func test_the_vitals_of_a_hit_and_a_break_read_as_such() -> void:
	var vitals := PlayerVitals.create(100.0, load("res://src/config/combat/barrier_config.tres"))
	vitals.set_maximums(100.0, 20.0)
	var display := BarrierDisplay.new()
	display.observe(vitals.barrier, vitals.max_barrier, vitals.is_alive())
	vitals.take_damage(5.0)
	assert_eq(
		display.observe(vitals.barrier, vitals.max_barrier, vitals.is_alive()),
		BarrierDisplay.Cue.HIT
	)
	vitals.take_damage(50.0)
	assert_eq(
		display.observe(vitals.barrier, vitals.max_barrier, vitals.is_alive()),
		BarrierDisplay.Cue.BROKEN
	)
	vitals.take_lethal_damage()
	assert_eq(
		display.observe(vitals.barrier, vitals.max_barrier, vitals.is_alive()),
		BarrierDisplay.Cue.NONE
	)
	assert_false(display.is_shown())
