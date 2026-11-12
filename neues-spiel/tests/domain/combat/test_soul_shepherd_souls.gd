extends GutTest

# Neu, ohne Vorbild in TheIdle (PRD Boss3_Seelenhirte, Abschnitte 3.3 und 4.1): die Opferseele im
# Boss. Solange ein Portal offen ist oder eine Seele lebt, steht der Boss (Entscheidung mit Daniel:
# schon ab dem Portal, damit die Flugzeit garantiert bleibt). Kommt sie an, heilt er 8 % (24 Leben)
# und bekommt einen Stapel Seelenhunger (höchstens 5): Abklingzeiten × 0,92 je Stapel, Speertempo
# + 8 % je Stapel (additiv). Die Seele ist ein Ziel; ihr Leben wächst mit dem Schaden der Figur
# (8 × 1,7 = 13,6 bei Schaden × 2).
#
# Die schnelle Seele der Fixture kommt nach 0,1 s, erscheint nach weiteren 0,1 s und ist im
# nächsten Schritt da (740 Einheiten je Schritt).

const STEP_MS: float = 100.0
const FAR_PLAYER: Vector2 = Vector2(100.0, 950.0)

var _rng: RandomNumberGenerator


func before_each() -> void:
	_rng = SoulShepherdFixture.seeded()


func _steps(state: SoulShepherdState, count: int, point: Vector2 = FAR_PLAYER) -> float:
	var damage := 0.0
	for step in count:
		damage += state.advance(
			STEP_MS, SoulShepherdFixture.player_at(point), SoulShepherdFixture.ARENA_SIZE, _rng
		)
	return damage


## Schritte, bis die Seelen `count` Stapel Seelenhunger gebracht haben (höchstens `limit`).
func _feed(state: SoulShepherdState, count: int, limit: int = 2000) -> void:
	for step in limit:
		if state.get_hunger_stacks() >= count:
			return
		_steps(state, 1)
	assert_true(false, "nicht genug Seelen angekommen")


func _fast_state(gameplay: SoulShepherdGameplayConfig = null) -> SoulShepherdState:
	var config := gameplay if gameplay != null else SoulShepherdFixture.fast_soul_gameplay_config()
	config.sacrifice_soul.cooldown_s_by_phase = [0.1, 0.1, 0.1] as Array[float]
	return SoulShepherdFixture.build(config)


func test_the_boss_stands_while_the_portal_is_open() -> void:
	var config := SoulShepherdFixture.gameplay_config()
	config.sacrifice_soul.first_spawn_s = 0.1
	config.sacrifice_soul.portal_s = 5.0
	var state := SoulShepherdFixture.build(config)
	_steps(state, 1)
	assert_true(state.get_souls().has_soul())

	_steps(state, 20)

	assert_eq(state.get_position(), SoulShepherdFixture.START)
	assert_eq(state.get_velocity(), Vector2.ZERO)


func test_without_a_soul_the_boss_walks() -> void:
	var state := SoulShepherdFixture.build(SoulShepherdFixture.gameplay_config())

	_steps(state, 20)

	assert_ne(state.get_position(), SoulShepherdFixture.START)


func test_an_arriving_soul_heals_eight_percent_and_gives_a_stack() -> void:
	var state := _fast_state()
	state.take_damage(100.0)

	_feed(state, 1)

	assert_almost_eq(state.get_hp(), 224.0, 0.0001)
	assert_eq(state.get_hunger_stacks(), 1)


func test_the_heal_never_goes_above_full_life() -> void:
	var state := _fast_state()

	_feed(state, 1)

	assert_eq(state.get_hp(), 300.0)


func test_there_are_never_more_than_five_stacks() -> void:
	var state := _fast_state()

	_feed(state, 5)
	_steps(state, 40)

	assert_eq(state.get_hunger_stacks(), 5)


func test_switched_off_hunger_heals_but_gives_no_stack() -> void:
	var config := SoulShepherdFixture.fast_soul_gameplay_config()
	config.soul_hunger.enabled = false
	var state := _fast_state(config)
	state.take_damage(100.0)

	# Die erste Seele ist nach höchstens 4 Schritten da, die zweite frühestens nach 7.
	_steps(state, 5)

	assert_almost_eq(state.get_hp(), 224.0, 0.0001)
	assert_eq(state.get_hunger_stacks(), 0)


func test_hunger_shortens_the_cooldowns() -> void:
	var state := _fast_state()

	_feed(state, 2)

	assert_almost_eq(state.get_cooldown_multiplier(), 0.92 * 0.92, 0.0001)


func test_hunger_shortens_the_wait_for_the_next_grave_field() -> void:
	# Ein Stapel: Die zweite Zone kommt 7 s × 0,92 = 6,44 s nach der ersten (bei 7 s), also im
	# 65. Schritt danach statt im 70.
	var config := SoulShepherdFixture.fast_soul_gameplay_config()
	config.grave_field.enabled = true
	var state := SoulShepherdFixture.build(config)
	_feed(state, 1)
	var grave_field := state.get_grave_field()
	for step in 100:
		if not grave_field.get_zones().is_empty():
			break
		_steps(state, 1)

	# Die erste Zone ist nach 5,2 s wieder weg; danach gibt es bis zur zweiten keine.
	_steps(state, 64)
	assert_eq(grave_field.get_zones().size(), 0)
	_steps(state, 1)

	var zones := grave_field.get_zones()
	assert_eq(zones.size(), 1)
	assert_eq(zones[0].id if not zones.is_empty() else 0, 2)


func test_hunger_makes_the_spears_faster() -> void:
	# Ein Stapel: 380 × 1,08 = 410,4 Einheiten pro Sekunde. Die nächste Seele käme erst nach 30 s.
	var config := SoulShepherdFixture.fast_soul_gameplay_config()
	config.bone_spear[0].enabled = true
	var state := SoulShepherdFixture.build(config)
	_feed(state, 1)

	for step in 60:
		_steps(state, 1)
		if not state.get_spears()[0].get_orbs().is_empty():
			break

	var orb := state.get_spears()[0].get_orbs()[0]
	assert_almost_eq(orb.velocity.length(), 380.0 * 1.08, 0.001)


func test_a_flying_soul_is_a_target_next_to_the_boss() -> void:
	var state := SoulShepherdFixture.build(SoulShepherdFixture.fast_soul_gameplay_config())
	_steps(state, 2)

	var targets := state.get_targets(BossCharacter.BOSS_TARGET_ID)

	assert_eq(targets.size(), 2)
	assert_eq(targets[0].target_id, BossCharacter.BOSS_TARGET_ID)
	assert_eq(targets[0].kind, CombatTarget.Kind.BOSS)
	assert_eq(targets[1].kind, CombatTarget.Kind.ADD)


func test_damage_on_the_soul_hurts_the_soul_not_the_boss() -> void:
	var state := SoulShepherdFixture.build(SoulShepherdFixture.fast_soul_gameplay_config())
	_steps(state, 2)
	var soul_id := state.get_targets(BossCharacter.BOSS_TARGET_ID)[1].target_id

	state.take_damage_on(soul_id, 8.0, BossCharacter.BOSS_TARGET_ID)
	_steps(state, 3)

	assert_eq(state.get_hp(), 300.0)
	assert_false(state.get_souls().has_soul(), "die Seele ist tot")
	assert_eq(state.get_hunger_stacks(), 0)


func test_damage_on_the_boss_target_hurts_the_boss() -> void:
	var state := SoulShepherdFixture.build()

	state.take_damage_on(BossCharacter.BOSS_TARGET_ID, 10.0, BossCharacter.BOSS_TARGET_ID)

	assert_eq(state.get_hp(), 290.0)


func test_the_soul_life_grows_with_the_damage_of_the_player() -> void:
	var config := SoulShepherdFixture.fast_soul_gameplay_config()
	var state := SoulShepherdFixture.build(config, SoulShepherdFixture.strong_profile())

	_steps(state, 1)

	assert_almost_eq(state.get_souls().get_souls()[0].max_hp, 13.6, 0.0001)


func test_switched_off_scaling_keeps_the_base_life_of_the_soul() -> void:
	var config := SoulShepherdFixture.fast_soul_gameplay_config()
	config.scaling.enabled = false
	var state := SoulShepherdFixture.build(config, SoulShepherdFixture.strong_profile())

	_steps(state, 1)

	assert_eq(state.get_souls().get_souls()[0].max_hp, 8.0)
