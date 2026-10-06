extends GutTest

# Neu, ohne TS-Vorlage: der Abklingzeit-Zustand, den `FireballAttack` und `BlinkAbility` in TheIdle
# je für sich führen (`cooldownRemainingMs`, `tick`, `isReady`, `cooldownProgress`). Hier eine
# Klasse für beide. Die Formel selbst ist `Cooldown.calculate_cooldown_ms` (test_cooldown.gd); die
# Tests von `BlinkAbility` (test_blink_ability.gd) prüfen sie noch einmal von der Fähigkeit aus.
#
# Erwartet wird von Hand gerechnet: Basis 5 s sind 5000 ms, mit 40 % Verringerung 3000 ms.


func test_a_new_cooldown_is_ready_and_has_no_progress() -> void:
	var cooldown := AbilityCooldown.new()

	assert_true(cooldown.is_ready())
	assert_eq(cooldown.get_remaining_ms(), 0.0)
	assert_eq(cooldown.get_progress(), 0.0)


func test_starting_it_makes_it_wait_the_base_cooldown_without_reduction() -> void:
	var cooldown := AbilityCooldown.new()

	cooldown.start(5.0, 0.0)

	assert_false(cooldown.is_ready())
	assert_eq(cooldown.get_remaining_ms(), 5000.0)


func test_the_cooldown_reduction_shortens_the_wait() -> void:
	var cooldown := AbilityCooldown.new()

	cooldown.start(5.0, 0.4)

	assert_eq(cooldown.get_remaining_ms(), 3000.0)


func test_it_is_ready_again_exactly_when_the_time_has_passed() -> void:
	var cooldown := AbilityCooldown.new()
	cooldown.start(5.0, 0.0)

	cooldown.tick(4999.0)
	assert_false(cooldown.is_ready())
	cooldown.tick(1.0)
	assert_true(cooldown.is_ready())


func test_the_time_never_goes_below_zero() -> void:
	var cooldown := AbilityCooldown.new()
	cooldown.start(1.0, 0.0)

	cooldown.tick(5000.0)

	assert_eq(cooldown.get_remaining_ms(), 0.0)


func test_ticking_a_ready_cooldown_changes_nothing() -> void:
	var cooldown := AbilityCooldown.new()

	cooldown.tick(100.0)

	assert_true(cooldown.is_ready())
	assert_eq(cooldown.get_remaining_ms(), 0.0)


func test_the_progress_is_1_right_after_the_start_and_falls_to_0() -> void:
	var cooldown := AbilityCooldown.new()
	cooldown.start(4.0, 0.0)
	assert_eq(cooldown.get_progress(), 1.0)

	cooldown.tick(1000.0)
	assert_eq(cooldown.get_progress(), 0.75)
	cooldown.tick(1000.0)
	assert_eq(cooldown.get_progress(), 0.5)
	cooldown.tick(2000.0)
	assert_eq(cooldown.get_progress(), 0.0)


func test_the_progress_counts_against_the_shortened_wait() -> void:
	# 4 s mit 50 % Verringerung sind 2000 ms; nach 500 ms bleiben 1500 von 2000 = 0,75.
	var cooldown := AbilityCooldown.new()
	cooldown.start(4.0, 0.5)

	cooldown.tick(500.0)

	assert_eq(cooldown.get_progress(), 0.75)


func test_starting_again_replaces_the_remaining_time() -> void:
	# Der Feuerball startet die Abklingzeit bei jedem Befehl neu (die Fähigkeit selbst fragt vorher
	# `is_ready`).
	var cooldown := AbilityCooldown.new()
	cooldown.start(5.0, 0.0)
	cooldown.tick(1000.0)

	cooldown.start(2.0, 0.0)

	assert_eq(cooldown.get_remaining_ms(), 2000.0)


func test_a_reduction_of_100_percent_is_ready_at_once() -> void:
	var cooldown := AbilityCooldown.new()

	cooldown.start(5.0, 1.0)

	assert_true(cooldown.is_ready())
	assert_eq(cooldown.get_progress(), 0.0)


func test_a_finished_duration_in_milliseconds_starts_as_it_is() -> void:
	# Die Fähigkeiten des Dungeons rechnen Formel und Upgrades vorher (`EffectiveAbilityStats`).
	var cooldown := AbilityCooldown.new()
	cooldown.start_ms(420.0)

	assert_eq(cooldown.get_remaining_ms(), 420.0)
	assert_eq(cooldown.get_progress(), 1.0)
	cooldown.tick(420.0)
	assert_true(cooldown.is_ready())


func test_a_negative_duration_counts_as_ready() -> void:
	var cooldown := AbilityCooldown.new()
	cooldown.start_ms(-5.0)

	assert_true(cooldown.is_ready())
	assert_eq(cooldown.get_progress(), 0.0)
