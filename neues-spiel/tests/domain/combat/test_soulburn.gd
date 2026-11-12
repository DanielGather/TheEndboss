extends GutTest

# Neu, ohne Vorbild in TheIdle (PRD Boss3_Seelenhirte, Abschnitt 4.3): Seelenkälte lässt
# Regeneration und Lebensraub dauerhaft nur zu 50 % wirken; nach jedem Treffer einer Mechanik
# halbiert Seelenbrand die Heilung 8 s lang zusätzlich (25 %). Ein neuer Treffer setzt die Dauer
# zurück, stapelt aber nicht. Abgeschaltete Skalierung: Heilung voll.


func _scaling() -> SoulShepherdScalingConfig:
	return SoulShepherdFixture.gameplay_config().scaling


func test_without_a_hit_healing_works_at_half() -> void:
	var soulburn := Soulburn.create(_scaling())

	assert_eq(soulburn.get_healing_multiplier(), 0.5)
	assert_false(soulburn.is_burning())


func test_after_a_hit_healing_works_at_a_quarter() -> void:
	var soulburn := Soulburn.create(_scaling())

	soulburn.register_hit()

	assert_true(soulburn.is_burning())
	assert_eq(soulburn.get_healing_multiplier(), 0.25)


func test_after_the_soulburn_time_healing_is_back_at_half() -> void:
	var soulburn := Soulburn.create(_scaling())
	soulburn.register_hit()

	soulburn.tick(7999.0)
	assert_eq(soulburn.get_healing_multiplier(), 0.25)
	soulburn.tick(1.0)
	assert_eq(soulburn.get_healing_multiplier(), 0.5)


func test_a_new_hit_resets_the_time_without_stacking() -> void:
	var soulburn := Soulburn.create(_scaling())
	soulburn.register_hit()
	soulburn.tick(5000.0)

	soulburn.register_hit()

	assert_eq(soulburn.get_remaining_ms(), 8000.0)
	assert_eq(soulburn.get_healing_multiplier(), 0.25)
	soulburn.tick(7999.0)
	assert_eq(soulburn.get_healing_multiplier(), 0.25)


func test_switched_off_scaling_heals_fully() -> void:
	var scaling := _scaling()
	scaling.enabled = false
	var soulburn := Soulburn.create(scaling)

	soulburn.register_hit()

	assert_eq(soulburn.get_healing_multiplier(), 1.0)
	assert_false(soulburn.is_burning())
