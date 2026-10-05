extends GutTest

# Portiert aus blink.behavior.test.ts (TheIdle), "BlinkAbility", 6 Tests in der Reihenfolge der
# Referenz, dahinter Zusätze. `use` gibt einen `BlinkJump` (Ziel und Unverwundbarkeit) oder `null`
# (kein Sprung, keine Abklingzeit), wie `BlinkPosition | null` der Referenz. Regel 9: Die
# Abklingzeit kommt aus `cooldown_reduction`; die Basis 5 s steht in der `BlinkConfig`. Erwartet
# wird von Hand gerechnet: 5 s sind 5000 ms, mit 40 % Verringerung 3000 ms, Sprung 250,
# Unverwundbarkeit 200 ms. Die Zielberechnung: test_blink.gd.

const WIDE_BOUNDS: Rect2 = Rect2(0.0, 0.0, 10000.0, 10000.0)

var _config: BlinkConfig
var _blink: BlinkAbility


func before_each() -> void:
	_config = BlinkConfig.new()
	_blink = BlinkAbility.create(_config)


func _use(
	from: Vector2 = Vector2(100.0, 100.0),
	direction: Vector2 = Vector2(1.0, 0.0),
	cooldown_reduction: float = 0.0
) -> BlinkJump:
	return _blink.use(from, direction, WIDE_BOUNDS, cooldown_reduction)


# BlinkAbility (Portierung)


func test_it_does_not_teleport_or_start_a_cooldown_when_no_direction_is_held() -> void:
	var jump := _use(Vector2(100.0, 100.0), Vector2.ZERO)

	assert_null(jump)
	assert_true(_blink.is_ready())


func test_it_teleports_and_starts_the_cooldown_on_a_valid_direction() -> void:
	var jump := _use(Vector2(100.0, 100.0), Vector2(1.0, 0.0))

	assert_eq(jump.target_position, Vector2(100.0 + _config.distance, 100.0))
	assert_false(_blink.is_ready())


func test_it_cannot_be_used_again_before_the_cooldown_elapses() -> void:
	_use(Vector2.ZERO, Vector2(1.0, 0.0))

	var second_attempt := _use(Vector2(_config.distance, 0.0), Vector2(1.0, 0.0))

	assert_null(second_attempt)


func test_it_is_ready_again_exactly_when_the_effective_cooldown_elapses() -> void:
	_use(Vector2.ZERO, Vector2(1.0, 0.0))

	_blink.tick(_config.base_cooldown_s * 1000.0 - 1.0)
	assert_false(_blink.is_ready())
	_blink.tick(1.0)
	assert_true(_blink.is_ready())


func test_it_uses_the_cooldown_reduction_of_the_character_stat_not_a_fixed_value() -> void:
	# 40 % (der Deckel der Charakterwerte) macht aus 5 s 3 s.
	_use(Vector2.ZERO, Vector2(1.0, 0.0), 0.4)

	_blink.tick(_config.base_cooldown_s * 1000.0 * 0.6 - 1.0)
	assert_false(_blink.is_ready())
	_blink.tick(1.0)
	assert_true(_blink.is_ready())


func test_it_keeps_the_cooldown_started_at_cast_time_even_if_the_reduction_changes() -> void:
	_use(Vector2.ZERO, Vector2(1.0, 0.0), 0.0)
	_blink.tick(_config.base_cooldown_s * 1000.0 * 0.6)

	# 3 s vergangen, noch 2 s vom ursprünglichen 5-s-Cooldown: Eine neue Verringerung ändert das nicht.
	var attempt_during_cooldown := _use(Vector2(_config.distance, 0.0), Vector2(1.0, 0.0), 0.4)

	assert_null(attempt_during_cooldown)


# Zusätze


func test_the_jump_carries_the_invulnerability_of_the_config_in_milliseconds() -> void:
	var jump := _use()

	assert_eq(jump.invulnerability_ms, 200.0)


func test_the_invulnerability_comes_from_the_config() -> void:
	_config.invulnerability_duration_s = 0.75

	assert_eq(_use().invulnerability_ms, 750.0)


func test_the_cooldown_is_the_base_cooldown_with_the_reduction() -> void:
	_use(Vector2.ZERO, Vector2(1.0, 0.0), 0.4)

	assert_eq(_blink.cooldown.get_remaining_ms(), 3000.0)


func test_the_base_cooldown_comes_from_the_config() -> void:
	_config.base_cooldown_s = 2.0

	_use()

	assert_eq(_blink.cooldown.get_remaining_ms(), 2000.0)


func test_a_failed_use_changes_nothing_about_the_cooldown() -> void:
	_use()
	_blink.tick(1000.0)

	_use()

	assert_eq(_blink.cooldown.get_remaining_ms(), 4000.0, "ein Fehlversuch startet nicht neu")


func test_the_jump_is_clamped_to_the_bounds() -> void:
	var bounds := Rect2(0.0, 0.0, 150.0, 150.0)

	var jump := _blink.use(Vector2(100.0, 100.0), Vector2(1.0, 1.0), bounds, 0.0)

	assert_eq(jump.target_position, Vector2(150.0, 150.0))


func test_it_can_be_used_again_after_the_cooldown_and_starts_a_new_one() -> void:
	_use()
	_blink.tick(5000.0)

	var second := _use(Vector2(350.0, 100.0), Vector2(0.0, 1.0))

	assert_eq(second.target_position, Vector2(350.0, 350.0))
	assert_false(_blink.is_ready())
