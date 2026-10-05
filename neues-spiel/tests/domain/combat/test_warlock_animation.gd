extends GutTest

# Zu `triggerCast`, `triggerHurt` und `advanceWarlockState` (warlock.behavior.ts, TheIdle) gibt es
# in der Referenz keinen Test; alle Tests sind neu, die Erwartung von Hand gerechnet. Die Zustände
# `walk`, `cast`, `hurt` mit dem Vorrang cast > hurt > walk (PRD Abschnitt 3). Zahlen der Tests: der
# Zauber dauert 500 ms, die Treffer-Reaktion 300 ms (die Referenz: 500 und 285,7), der
# Mindestabstand zwischen zwei Treffer-Reaktionen 600 ms. Blick und Stillstand in
# `test_warlock_animation_facing.gd`.

const CAST_MS: float = 500.0
const HURT_MS: float = 300.0
const HURT_COOLDOWN_MS: float = 600.0


func _advance(animation: WarlockAnimation, delta_ms: float) -> void:
	animation.advance(delta_ms, CAST_MS, HURT_MS)


func _hurt(animation: WarlockAnimation) -> void:
	animation.trigger_hurt(HURT_COOLDOWN_MS)


# --- Start ---


func test_a_new_warlock_walks_and_no_restart_is_pending() -> void:
	var animation := WarlockAnimation.new()

	assert_eq(animation.state, WarlockAnimation.State.WALK)
	assert_false(animation.consume_restart())


# --- Cast ---


func test_a_cast_starts_the_cast_state_and_asks_for_a_restart() -> void:
	var animation := WarlockAnimation.new()

	animation.trigger_cast()

	assert_eq(animation.state, WarlockAnimation.State.CAST)
	assert_true(animation.consume_restart())


func test_the_restart_is_reported_only_once() -> void:
	var animation := WarlockAnimation.new()
	animation.trigger_cast()

	assert_true(animation.consume_restart())
	assert_false(animation.consume_restart())


func test_a_cast_ends_with_the_cast_duration_exactly() -> void:
	var animation := WarlockAnimation.new()
	animation.trigger_cast()

	_advance(animation, 499.0)
	assert_eq(animation.state, WarlockAnimation.State.CAST)

	_advance(animation, 1.0)
	assert_eq(animation.state, WarlockAnimation.State.WALK)


func test_the_cast_duration_is_a_parameter() -> void:
	var animation := WarlockAnimation.new()
	animation.trigger_cast()

	animation.advance(900.0, 1000.0, HURT_MS)

	assert_eq(animation.state, WarlockAnimation.State.CAST)


func test_a_new_cast_during_a_cast_starts_it_over() -> void:
	# 400 ms in den ersten Cast, dann ein neuer: Er dauert wieder volle 500 ms und fragt nach einem
	# Neustart des Bildes.
	var animation := WarlockAnimation.new()
	animation.trigger_cast()
	animation.consume_restart()
	_advance(animation, 400.0)

	animation.trigger_cast()

	assert_true(animation.consume_restart(), "auch mitten im Cast startet das Bild neu")
	_advance(animation, 400.0)
	assert_eq(
		animation.state, WarlockAnimation.State.CAST, "800 ms nach dem ersten, 400 nach dem zweiten"
	)
	_advance(animation, 100.0)
	assert_eq(animation.state, WarlockAnimation.State.WALK)


func test_the_return_to_walking_asks_for_no_restart() -> void:
	# Den Wechsel zurück zum Laufen sieht die Darstellung am Zustand; ein Neustart wird nur beim
	# Auslösen verlangt.
	var animation := WarlockAnimation.new()
	animation.trigger_cast()
	animation.consume_restart()

	_advance(animation, 500.0)

	assert_false(animation.consume_restart())


func test_a_cast_beats_a_hurt_reaction() -> void:
	var animation := WarlockAnimation.new()
	_hurt(animation)
	assert_eq(animation.state, WarlockAnimation.State.HURT)

	animation.trigger_cast()

	assert_eq(animation.state, WarlockAnimation.State.CAST)


# --- Treffer-Reaktion ---


func test_a_hit_while_walking_starts_the_hurt_reaction() -> void:
	var animation := WarlockAnimation.new()

	_hurt(animation)

	assert_eq(animation.state, WarlockAnimation.State.HURT)
	assert_true(animation.consume_restart())


func test_the_hurt_reaction_ends_with_its_duration_exactly() -> void:
	var animation := WarlockAnimation.new()
	_hurt(animation)

	_advance(animation, 299.0)
	assert_eq(animation.state, WarlockAnimation.State.HURT)

	_advance(animation, 1.0)
	assert_eq(animation.state, WarlockAnimation.State.WALK)


func test_the_hurt_duration_is_a_parameter() -> void:
	var animation := WarlockAnimation.new()
	_hurt(animation)

	animation.advance(450.0, CAST_MS, 500.0)

	assert_eq(animation.state, WarlockAnimation.State.HURT)


func test_a_hit_during_a_cast_does_not_interrupt_it() -> void:
	var animation := WarlockAnimation.new()
	animation.trigger_cast()
	animation.consume_restart()

	_hurt(animation)

	assert_eq(animation.state, WarlockAnimation.State.CAST)
	assert_false(animation.consume_restart(), "kein Neustart durch den Treffer")


func test_a_hit_during_a_cast_does_not_use_up_the_minimum_gap() -> void:
	# Nach dem Cast reagiert der nächste Treffer sofort: Der Treffer im Cast hat den Mindestabstand
	# von 600 ms nicht gestartet.
	var animation := WarlockAnimation.new()
	animation.trigger_cast()
	_hurt(animation)
	_advance(animation, 500.0)
	assert_eq(animation.state, WarlockAnimation.State.WALK)

	_hurt(animation)

	assert_eq(animation.state, WarlockAnimation.State.HURT)


func test_a_second_hit_within_the_minimum_gap_is_ignored() -> void:
	# Reaktion bei 0, vorbei bei 300 ms: Ein Treffer bei 300 ms liegt noch im Abstand von 600 ms.
	var animation := WarlockAnimation.new()
	_hurt(animation)
	animation.consume_restart()
	_advance(animation, 300.0)
	assert_eq(animation.state, WarlockAnimation.State.WALK)

	_hurt(animation)

	assert_eq(animation.state, WarlockAnimation.State.WALK)
	assert_false(animation.consume_restart(), "ein ignorierter Treffer verlangt keinen Neustart")


func test_the_minimum_gap_is_over_after_exactly_its_length() -> void:
	var animation := WarlockAnimation.new()
	_hurt(animation)
	_advance(animation, 599.0)
	_hurt(animation)
	assert_eq(animation.state, WarlockAnimation.State.WALK, "bei 599 ms noch gesperrt")

	_advance(animation, 1.0)
	_hurt(animation)

	assert_eq(animation.state, WarlockAnimation.State.HURT, "bei 600 ms wieder frei")


func test_the_minimum_gap_comes_from_the_call() -> void:
	var animation := WarlockAnimation.new()
	animation.trigger_hurt(100.0)
	_advance(animation, 300.0)

	animation.trigger_hurt(100.0)

	assert_eq(animation.state, WarlockAnimation.State.HURT)


func test_a_hit_in_the_hurt_reaction_restarts_it_when_the_gap_is_shorter_than_the_reaction(
) -> void:
	# Mindestabstand 100 ms, Reaktion 300 ms: Ein Treffer bei 150 ms ist erlaubt und startet neu.
	var animation := WarlockAnimation.new()
	animation.trigger_hurt(100.0)
	animation.consume_restart()
	_advance(animation, 150.0)

	animation.trigger_hurt(100.0)

	assert_true(animation.consume_restart())
	_advance(animation, 250.0)
	assert_eq(animation.state, WarlockAnimation.State.HURT, "300 ms ab dem zweiten Treffer")
	_advance(animation, 50.0)
	assert_eq(animation.state, WarlockAnimation.State.WALK)


func test_the_gap_runs_down_while_casting_too() -> void:
	var animation := WarlockAnimation.new()
	_hurt(animation)
	animation.trigger_cast()
	_advance(animation, 500.0)
	assert_eq(animation.state, WarlockAnimation.State.WALK)

	# 500 ms sind seit der Reaktion vergangen: noch gesperrt, nach 100 ms mehr frei.
	_hurt(animation)
	assert_eq(animation.state, WarlockAnimation.State.WALK)
	_advance(animation, 100.0)
	_hurt(animation)
	assert_eq(animation.state, WarlockAnimation.State.HURT)


# --- Namen der Animationen ---


func test_each_state_has_the_name_of_its_clip() -> void:
	assert_eq(WarlockAnimation.get_clip_name(WarlockAnimation.State.WALK), &"walk")
	assert_eq(WarlockAnimation.get_clip_name(WarlockAnimation.State.CAST), &"cast")
	assert_eq(WarlockAnimation.get_clip_name(WarlockAnimation.State.HURT), &"hurt")
