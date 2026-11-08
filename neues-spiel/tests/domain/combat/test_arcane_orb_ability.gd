extends GutTest

# Zur Arkankugel (PRD Warlock-Mechaniken, Abschnitte 2 und 10) gibt es keine Referenz in TheIdle:
# alle Tests sind neu, die Erwartung von Hand gerechnet. Der Boss steht bei (900, 506), die Figur
# (Radius 18) bei (1100, 506), die Kugel fliegt mit 380 pro Sekunde, Schritte zu 100 ms. Abklingzeit
# 1 s: der Zauber beginnt im 10. Schritt (1000 ms), mit `release_delay_ms` 0 fliegt die Kugel gleich
# los.

const BOSS: Vector2 = Vector2(900.0, 506.0)
const ARENA: Vector2 = Vector2(1800.0, 1013.0)
const STEP_MS: float = 100.0

var _config: WarlockArcaneOrbConfig


func before_each() -> void:
	_config = WarlockArcaneOrbConfig.new()
	_config.cooldown_s = 1.0


func _player(x: float = 1100.0, y: float = 506.0) -> CircleHitbox:
	return CircleHitbox.create(Vector2(x, y), 18.0)


## Ein Schritt mit den Standardwerten: Wut-Faktor 1, kein Freisetzungsabstand, Start erlaubt, Phase
## frei.
func _step(
	ability: ArcaneOrbAbility,
	player: CircleHitbox = null,
	release_delay_ms: float = 0.0,
	can_start: bool = true,
	is_available: bool = true,
	cooldown_multiplier: float = 1.0
) -> WarlockAbilityTick:
	return ability.advance(
		STEP_MS,
		BOSS,
		player if player != null else _player(),
		ARENA,
		cooldown_multiplier,
		release_delay_ms,
		can_start,
		is_available
	)


func _steps(ability: ArcaneOrbAbility, count: int, player: CircleHitbox = null) -> void:
	for step in count:
		_step(ability, player)


## Eine Fähigkeit, die gerade eine Kugel abgeschossen hat (10 Schritte).
func _fired(player: CircleHitbox = null) -> ArcaneOrbAbility:
	var ability := ArcaneOrbAbility.create(_config)
	_steps(ability, 10, player)
	return ability


# --- Takt ---


func test_no_orb_before_the_cooldown_has_passed() -> void:
	var ability := ArcaneOrbAbility.create(_config)

	_steps(ability, 9)

	assert_eq(ability.get_orbs().size(), 0)


func test_the_first_orb_comes_when_the_cooldown_has_passed() -> void:
	var ability := ArcaneOrbAbility.create(_config)
	_steps(ability, 9)

	var tick := _step(ability)

	assert_true(tick.did_cast)
	assert_eq(ability.get_orbs().size(), 1)


func test_the_next_orb_comes_one_cooldown_later() -> void:
	# Die Figur steht weit weg, die erste Kugel fliegt noch.
	var far_player := _player(1700.0, 900.0)
	var ability := _fired(far_player)

	_steps(ability, 9, far_player)
	assert_eq(ability.get_ms_until_next_cast(), 100.0)

	_step(ability, far_player)
	assert_eq(ability.get_orbs().size(), 2)


func test_the_enrage_factor_shortens_the_cooldown_after_the_cast() -> void:
	var ability := ArcaneOrbAbility.create(_config)
	_steps(ability, 9)
	_step(ability, null, 0.0, true, true, 0.6)

	assert_almost_eq(ability.get_ms_until_next_cast(), 600.0, 0.001)


func test_the_orb_is_released_only_after_the_release_delay() -> void:
	var ability := ArcaneOrbAbility.create(_config)
	_steps(ability, 9)

	var tick := _step(ability, null, 250.0)
	assert_true(tick.did_cast, "der Zauber beginnt")
	assert_true(ability.is_casting())
	assert_eq(ability.get_orbs().size(), 0)

	_step(ability, null, 250.0)
	assert_eq(ability.get_orbs().size(), 0)

	_step(ability, null, 250.0)
	assert_eq(ability.get_orbs().size(), 1, "250 ms sind nach drei Schritten um")
	assert_false(ability.is_casting())


func test_nothing_starts_while_starting_is_blocked() -> void:
	var ability := ArcaneOrbAbility.create(_config)

	for step in 30:
		_step(ability, null, 0.0, false)

	assert_eq(ability.get_orbs().size(), 0)
	assert_eq(ability.get_ms_until_next_cast(), 0.0)


func test_a_blocked_orb_starts_as_soon_as_starting_is_allowed_again() -> void:
	var ability := ArcaneOrbAbility.create(_config)
	for step in 15:
		_step(ability, null, 0.0, false)

	var tick := _step(ability)

	assert_true(tick.did_cast)


func test_nothing_starts_while_the_phase_does_not_release_the_orb() -> void:
	var ability := ArcaneOrbAbility.create(_config)

	for step in 30:
		_step(ability, null, 0.0, true, false)

	assert_eq(ability.get_orbs().size(), 0)


func test_a_requested_cast_ignores_cooldown_and_phase() -> void:
	var ability := ArcaneOrbAbility.create(_config)
	ability.request_cast()

	var tick := _step(ability, null, 0.0, true, false)

	assert_true(tick.did_cast)
	assert_eq(ability.get_orbs().size(), 1)
	assert_eq(ability.get_ms_until_next_cast(), 1000.0)


func test_a_requested_cast_still_waits_while_starting_is_blocked() -> void:
	var ability := ArcaneOrbAbility.create(_config)
	ability.request_cast()

	var blocked := _step(ability, null, 0.0, false, true)
	assert_false(blocked.did_cast)

	var allowed := _step(ability)
	assert_false(allowed.did_cast, "Der Wunsch gilt nur für einen Schritt")


# --- Richtung ---


func test_the_orb_flies_at_the_player_with_the_configured_speed() -> void:
	var ability := _fired(_player(1100.0, 506.0))

	var orb := ability.get_orbs()[0]

	assert_almost_eq(orb.velocity.x, 380.0, 0.001)
	assert_almost_eq(orb.velocity.y, 0.0, 0.001)


func test_the_direction_points_at_a_player_who_is_not_on_the_axis() -> void:
	# Figur bei (1100, 706): 200 rechts, 200 darunter, also 45 Grad.
	var ability := _fired(_player(1100.0, 706.0))

	var orb := ability.get_orbs()[0]

	assert_almost_eq(orb.velocity.x, 380.0 * cos(PI / 4.0), 0.001)
	assert_almost_eq(orb.velocity.y, 380.0 * sin(PI / 4.0), 0.001)


func test_the_direction_does_not_change_when_the_player_moves_on() -> void:
	var ability := _fired(_player(1100.0, 506.0))
	var velocity_at_release := ability.get_orbs()[0].velocity

	_step(ability, _player(1100.0, 900.0))
	_step(ability, _player(300.0, 100.0))

	assert_eq(ability.get_orbs()[0].velocity, velocity_at_release)


func test_the_orb_starts_on_the_boss_and_flies_a_step() -> void:
	# Im Schritt des Abschusses fliegt sie schon: 380 mal 0,1 s = 38.
	var ability := _fired()

	assert_almost_eq(ability.get_orbs()[0].position.x, BOSS.x + 38.0, 0.001)
	assert_almost_eq(ability.get_orbs()[0].position.y, BOSS.y, 0.001)


func test_the_lead_factor_zero_aims_at_the_current_position_of_a_moving_player() -> void:
	# Die Figur läuft mit 100 pro Sekunde nach unten (10 pro Schritt); ohne Vorhalten zeigt die Kugel
	# auf die Position im Abschuss-Schritt (1100, 556): y / x = 50 / 200.
	_config.cooldown_s = 0.5
	var ability := ArcaneOrbAbility.create(_config)
	for step in 5:
		_step(ability, _player(1100.0, 506.0 + 10.0 * (step + 1)))

	var orb := ability.get_orbs()[0]

	assert_almost_eq(orb.velocity.y / orb.velocity.x, 0.25, 0.001)


func test_the_lead_factor_one_aims_ahead_of_a_moving_player() -> void:
	# Wie oben, Abstand 206,155 (Wurzel aus 200² + 50²), Flugzeit 206,155 / 380 = 0,54251 s, die
	# Figur ist dann 100 mal 0,54251 = 54,25 weiter unten: Ziel (1100, 610,25), also y / x =
	# 104,25 / 200 = 0,52125.
	_config.cooldown_s = 0.5
	_config.lead_factor = 1.0
	var ability := ArcaneOrbAbility.create(_config)
	for step in 5:
		_step(ability, _player(1100.0, 506.0 + 10.0 * (step + 1)))

	var orb := ability.get_orbs()[0]

	assert_almost_eq(orb.velocity.y / orb.velocity.x, 0.52125, 0.001)


# --- Fächer ---


func test_three_orbs_fly_in_a_fan_around_the_direction_to_the_player() -> void:
	_config.count = 3
	_config.spread_deg = 20.0
	var ability := _fired()

	var orbs := ability.get_orbs()

	assert_eq(orbs.size(), 3)
	assert_almost_eq(rad_to_deg(orbs[0].get_rotation_rad()), -20.0, 0.001)
	assert_almost_eq(rad_to_deg(orbs[1].get_rotation_rad()), 0.0, 0.001)
	assert_almost_eq(rad_to_deg(orbs[2].get_rotation_rad()), 20.0, 0.001)


func test_two_orbs_are_centered_around_the_direction_to_the_player() -> void:
	_config.count = 2
	_config.spread_deg = 30.0
	var ability := _fired()

	var orbs := ability.get_orbs()

	assert_almost_eq(rad_to_deg(orbs[0].get_rotation_rad()), -15.0, 0.001)
	assert_almost_eq(rad_to_deg(orbs[1].get_rotation_rad()), 15.0, 0.001)


func test_every_orb_of_a_fan_has_its_own_number() -> void:
	_config.count = 3
	var ability := _fired()

	var orbs := ability.get_orbs()

	assert_ne(orbs[0].id, orbs[1].id)
	assert_ne(orbs[1].id, orbs[2].id)
