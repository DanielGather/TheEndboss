extends GutTest

# Neu, ohne Vorbild in TheIdle (PRD Boss3_Seelenhirte, Abschnitt 3.7): die Abstandsregel. Nach dem
# Start einer großen Mechanik (Knochengefängnis, Seelenflut) startet 3 s lang keine andere.


func test_at_first_every_start_is_allowed() -> void:
	var gap := MechanicGap.create(3.0)

	assert_true(gap.allows_start())


func test_after_a_start_the_next_waits_the_gap() -> void:
	var gap := MechanicGap.create(3.0)
	gap.register_start()

	gap.advance(2900.0)
	assert_false(gap.allows_start())
	gap.advance(100.0)

	assert_true(gap.allows_start())


func test_a_new_start_begins_the_gap_again() -> void:
	var gap := MechanicGap.create(3.0)
	gap.register_start()
	gap.advance(2000.0)

	gap.register_start()
	gap.advance(2000.0)

	assert_false(gap.allows_start())


func test_a_gap_of_zero_never_blocks() -> void:
	var gap := MechanicGap.create(0.0)
	gap.register_start()

	assert_true(gap.allows_start())
