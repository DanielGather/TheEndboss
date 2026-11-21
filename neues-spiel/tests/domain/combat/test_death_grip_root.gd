extends GutTest

# Neu, ohne Vorbild in TheIdle (Wunsch von Daniel vom 21.11.2026): die Fessel des Todesgriffs in der
# Wut. Statt einer Kette, die zieht, halten 2 bis 3 Ketten aus dem Boden die Figur an Ort und
# Stelle (kein Zug, nie tödlich), jede mit eigenem Glied in ihrer Mitte (Grundleben 8, die Stufe
# wirkt darauf). Die erste hängt auf der Seite, die vom Boss weg zeigt, die übrigen gleichmäßig im
# Kreis, 150 von der Figur entfernt und nie außerhalb der Arena (Rand = Radius des Glieds 26).
# Solange eine hängt, macht sie 10 Schaden je Sekunde (Takte von 0,5 s). Ein Blink zerreißt nur
# eine Kette (die schwächste); die letzte reißt, wenn die Figur hinausblinkt. Den Sturm, der danach
# kommt, und das Loslassen danach steuert der Deathknight (test_deathknight_state_root.gd).
# Boss bei (400, 500), Figur bei (800, 500), Arena 1800 × 1013.

const BOSS: Vector2 = Vector2(400.0, 500.0)
const AT: Vector2 = Vector2(800.0, 500.0)
const ARENA: Vector2 = Vector2(1800.0, 1013.0)
const TWO: BossPhase.Phase = BossPhase.Phase.TWO


## Schreibt jede Mechanik mit und lässt keinen Schaden durch (die Figur weicht immer aus).
class DodgingFilter:
	extends PlayerHitFilter
	var mechanics: Array[CombatMechanic.Kind] = []

	func filter(mechanic: CombatMechanic.Kind, _damage: float) -> float:
		mechanics.append(mechanic)
		return 0.0


func _config(min_count: int = 2, max_count: int = 2) -> DeathGripConfig:
	var config := DeathGripConfig.new()
	config.root_min_chains = min_count
	config.root_max_chains = max_count
	return config


func _player(center: Vector2 = AT) -> CircleHitbox:
	return CircleHitbox.create(center, 18.0)


func _step(
	grip: DeathGripAbility,
	delta_ms: float,
	player: CircleHitbox,
	hit_filter: PlayerHitFilter = null,
	rng: RandomNumberGenerator = DeathknightFixture.rng()
) -> float:
	return grip.advance(
		delta_ms, CircleHitbox.create(BOSS, 60.0), player, TWO, true, hit_filter, true, rng, ARENA
	)


## Ein Griff, dessen Ketten die Figur gerade halten (Phase 2 in der Wut, 3 s und 0,8 s vergangen).
func _rooted(
	config: DeathGripConfig = _config(), multiplier: float = 1.0, at: Vector2 = AT
) -> DeathGripAbility:
	var grip := DeathGripAbility.create(config, multiplier)
	_step(grip, 3000.0, _player(at))
	_step(grip, 800.0, _player(at))
	return grip


func _anchors(grip: DeathGripAbility) -> Array[Vector2]:
	var anchors: Array[Vector2] = []
	for chain in grip.get_chains():
		anchors.append(chain.anchor)
	return anchors


func test_in_the_rage_the_chains_hold_the_player_in_place_without_pulling() -> void:
	var grip := _rooted(_config(3, 3))

	assert_eq(grip.get_state(), DeathGripAbility.State.ROOTED)
	assert_true(grip.is_player_bound())
	assert_eq(grip.get_chains().size(), 3)
	assert_eq(grip.get_constraint().center, AT)
	assert_eq(grip.get_constraint().radius, 24.0)

	assert_eq(_step(grip, 2000.0, _player()), 20.0, "10 Schaden je Sekunde")
	assert_eq(grip.get_constraint().center, AT, "kein Zug")
	assert_eq(_step(grip, 10000.0, _player()), 100.0, "nie tödlich")


func test_the_chains_hang_from_the_ground_around_the_player() -> void:
	var grip := _rooted()

	assert_eq(_anchors(grip), [AT + Vector2(150.0, 0.0), AT - Vector2(150.0, 0.0)])
	var targets := grip.get_targets()
	assert_eq(targets.size(), 2)
	assert_eq(targets[0].kind, CombatTarget.Kind.CHAIN)
	assert_eq(targets[0].hitbox.center, AT + Vector2(75.0, 0.0), "das Glied in der Mitte")
	assert_eq(targets[1].hitbox.center, AT - Vector2(75.0, 0.0))
	assert_eq(targets[0].hitbox.radius, 26.0)


func test_three_chains_hang_evenly_around_the_player() -> void:
	var anchors := _anchors(_rooted(_config(3, 3)))

	assert_eq(anchors.size(), 3)
	assert_almost_eq(anchors[1], AT + Vector2(-75.0, 129.904), Vector2(0.001, 0.001))
	assert_almost_eq(anchors[2], AT + Vector2(-75.0, -129.904), Vector2(0.001, 0.001))


func test_the_anchors_stay_inside_the_arena() -> void:
	var near_wall := Vector2(1760.0, 500.0)

	var anchors := _anchors(_rooted(_config(), 1.0, near_wall))

	assert_eq(anchors[0], Vector2(1774.0, 500.0), "der Rand minus der Radius des Glieds")
	assert_eq(anchors[1], Vector2(1610.0, 500.0))


func test_the_number_of_chains_lies_between_min_and_max() -> void:
	var counts: Array[int] = []
	for seed_value in 20:
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_value
		var grip := DeathGripAbility.create(_config(2, 3))
		_step(grip, 3000.0, _player(), null, rng)
		_step(grip, 800.0, _player(), null, rng)
		if not counts.has(grip.get_chains().size()):
			counts.append(grip.get_chains().size())
	counts.sort()

	assert_eq(counts, [2, 3] as Array[int])


func test_each_link_has_its_own_life_growing_with_the_tier() -> void:
	var grip := _rooted(_config(), 2.0)
	var targets := grip.get_targets()
	assert_ne(targets[0].target_id, targets[1].target_id)
	assert_gt(targets[0].target_id, 0, "die 0 ist der Boss")

	grip.damage_chain(targets[0].target_id, 8.0)

	assert_almost_eq(grip.get_chains()[0].get_fraction(), 0.5, 0.0001, "16 Leben")
	assert_eq(grip.get_chains()[1].get_fraction(), 1.0)


func test_destroying_every_link_frees_the_player() -> void:
	var grip := _rooted()
	var targets := grip.get_targets()

	grip.damage_chain(targets[0].target_id, 8.0)
	assert_true(grip.is_player_bound(), "eine hält noch")
	assert_eq(grip.get_targets().size(), 1)
	grip.damage_chain(targets[1].target_id, 8.0)

	assert_eq(grip.get_state(), DeathGripAbility.State.IDLE)
	assert_null(grip.get_constraint())
	assert_eq(grip.get_targets(), [] as Array[CombatTarget])


func test_a_blink_tears_only_the_weakest_chain_while_others_hold() -> void:
	var grip := _rooted(_config(3, 3))
	var weakest := grip.get_targets()[1].target_id
	grip.damage_chain(weakest, 2.0)

	assert_true(grip.holds_on_blink())
	assert_eq(grip.get_weakest_chain_id(), weakest)

	grip.damage_chain(weakest, INF)
	grip.damage_chain(grip.get_weakest_chain_id(), INF)
	assert_false(grip.holds_on_blink(), "die letzte Kette hält einen Blink nicht")


func test_with_the_last_chain_a_blink_frees_the_player() -> void:
	var grip := _rooted()
	grip.damage_chain(grip.get_targets()[0].target_id, 8.0)

	assert_eq(_step(grip, 16.0, _player(AT + Vector2(0.0, 250.0))), 0.0)

	assert_eq(grip.get_state(), DeathGripAbility.State.IDLE)


func test_release_lets_go_and_starts_the_pause() -> void:
	var grip := _rooted()

	grip.release()

	assert_eq(grip.get_state(), DeathGripAbility.State.IDLE)
	assert_null(grip.get_constraint())
	_step(grip, 13999.0, _player())
	assert_eq(grip.get_state(), DeathGripAbility.State.IDLE)
	_step(grip, 1.0, _player())
	assert_eq(grip.get_state(), DeathGripAbility.State.AIMING)


func test_while_aiming_in_the_rage_the_lines_come_from_the_coming_anchors() -> void:
	var grip := DeathGripAbility.create(_config())
	_step(grip, 3000.0, _player())

	assert_eq(grip.get_state(), DeathGripAbility.State.AIMING)
	var moved := AT + Vector2(0.0, 100.0)
	var away := (moved - BOSS).normalized()
	var anchors := grip.get_aim_anchors(moved)

	assert_eq(anchors.size(), 2)
	assert_almost_eq(anchors[0], moved + away * 150.0, Vector2(0.001, 0.001))
	assert_almost_eq(anchors[1], moved - away * 150.0, Vector2(0.001, 0.001))


func test_in_the_simulation_the_rage_chains_always_hold() -> void:
	# Einem Blink entkommt man der Fessel nicht; die Figur muss die Glieder zerschießen.
	var grip := DeathGripAbility.create(_config())
	var filter := DodgingFilter.new()
	_step(grip, 3000.0, _player(), filter)

	_step(grip, 800.0, _player(), filter)

	assert_eq(filter.mechanics, [] as Array[CombatMechanic.Kind])
	assert_eq(grip.get_state(), DeathGripAbility.State.ROOTED)


func test_without_rage_the_grip_pulls_with_one_chain() -> void:
	var grip := DeathGripAbility.create(_config(3, 3))
	var boss := CircleHitbox.create(BOSS, 60.0)
	grip.advance(3000.0, boss, _player(), TWO, true, null, false, DeathknightFixture.rng(), ARENA)
	grip.advance(800.0, boss, _player(), TWO, true, null, false, DeathknightFixture.rng(), ARENA)

	assert_eq(grip.get_state(), DeathGripAbility.State.BOUND)
	assert_eq(grip.get_chains().size(), 1)
	assert_false(grip.holds_on_blink(), "eine Kette reißt beim Blink")
