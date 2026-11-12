extends GutTest

# Neu, ohne Vorbild in TheIdle (PRD Boss3_Seelenhirte, Abschnitte 2, 4 und 7): der Seelenhirte als
# Entscheidung. 300 Leben (fest, auch mit Ausrüstung), Hitbox 55, Phase 2 ab 70 %, Phase 3 ab 40 %
# (die Seelenernte dazwischen kommt in Etappe 4). Der Schaden der Mechaniken wächst mit dem Leben
# der Figur: Knochenspeer 12 und Grabfeld 15 mal (1 + 0,7 × (2,38 − 1)) = 1,966 bei Leben × 2,38.
# Heilung der Figur: 0,5, nach einem Treffer einer Mechanik 0,25.

const STEP_MS: float = 100.0
const FAR_PLAYER: Vector2 = Vector2(100.0, 950.0)


func _step(state: SoulShepherdState, point: Vector2 = FAR_PLAYER, count: int = 1) -> float:
	var damage := 0.0
	var rng := SoulShepherdFixture.seeded()
	for step in count:
		damage += state.advance(
			STEP_MS, SoulShepherdFixture.player_at(point), SoulShepherdFixture.ARENA_SIZE, rng
		)
	return damage


func test_a_new_boss_has_full_life_in_phase_one() -> void:
	var state := SoulShepherdFixture.build()

	assert_eq(state.get_hp(), 300.0)
	assert_eq(state.get_max_hp(), 300.0)
	assert_eq(state.get_hp_fraction(), 1.0)
	assert_eq(state.get_phase(), BossPhase.Phase.ONE)
	assert_false(state.is_defeated())


func test_the_hitbox_lies_around_the_boss() -> void:
	var hitbox := SoulShepherdFixture.build().get_hitbox()

	assert_eq(hitbox.center, SoulShepherdFixture.START)
	assert_eq(hitbox.radius, 55.0)


func test_damage_lowers_the_life_down_to_zero() -> void:
	var state := SoulShepherdFixture.build()

	state.take_damage(50.0)
	assert_eq(state.get_hp(), 250.0)
	state.take_damage(500.0)
	assert_eq(state.get_hp(), 0.0)
	assert_true(state.is_defeated())


func test_a_hit_makes_the_boss_react() -> void:
	var state := SoulShepherdFixture.build()

	state.take_damage(1.0)

	assert_eq(state.get_animation().state, SoulShepherdAnimation.State.HURT)


func test_phase_two_begins_at_seventy_percent() -> void:
	var state := SoulShepherdFixture.build()
	state.take_damage(89.0)
	_step(state)
	assert_eq(state.get_phase(), BossPhase.Phase.ONE)

	state.take_damage(1.0)
	_step(state)

	assert_eq(state.get_phase(), BossPhase.Phase.TWO)


func test_phase_three_begins_at_forty_percent() -> void:
	var state := SoulShepherdFixture.build()

	state.take_damage(180.0)
	_step(state)

	assert_eq(state.get_phase(), BossPhase.Phase.THREE)


func test_equipment_does_not_change_the_life_of_the_boss() -> void:
	var state := SoulShepherdFixture.build(null, SoulShepherdFixture.strong_profile())

	assert_eq(state.get_max_hp(), 300.0)


func test_the_grave_field_damage_grows_with_the_life_of_the_player() -> void:
	var naked := SoulShepherdFixture.build()
	var strong := SoulShepherdFixture.build(null, SoulShepherdFixture.strong_profile())

	assert_eq(naked.get_grave_field().get_damage(), 15.0)
	assert_almost_eq(strong.get_grave_field().get_damage(), 15.0 * 1.966, 0.0001)


func test_switched_off_scaling_keeps_the_base_damage_and_full_healing() -> void:
	var gameplay := SoulShepherdFixture.still_gameplay_config()
	gameplay.scaling.enabled = false

	var state := SoulShepherdFixture.build(gameplay, SoulShepherdFixture.strong_profile())

	assert_eq(state.get_grave_field().get_damage(), 15.0)
	assert_eq(state.get_player_healing_multiplier(), 1.0)


func test_the_healing_of_the_player_is_halved() -> void:
	assert_eq(SoulShepherdFixture.build().get_player_healing_multiplier(), 0.5)


func test_a_grave_field_hit_burns_the_soul_of_the_player() -> void:
	# Die erste Zone erscheint nach 7 s unter der Figur und ist 1,2 s später aktiv. Ohne Speere.
	var state := SoulShepherdFixture.build(SoulShepherdFixture.quiet_gameplay_config())

	var damage := _step(state, FAR_PLAYER, 82)

	assert_eq(damage, 15.0)
	assert_eq(state.get_player_healing_multiplier(), 0.25)


func test_the_soulburn_wears_off_after_eight_seconds() -> void:
	# Nach dem Treffer kein Grabfeld mehr, sonst brennte die nächste Zone (7 s später) erneut.
	var gameplay := SoulShepherdFixture.quiet_gameplay_config()
	var state := SoulShepherdFixture.build(gameplay)
	_step(state, FAR_PLAYER, 82)
	gameplay.grave_field.enabled = false

	_step(state, FAR_PLAYER, 79)
	assert_eq(state.get_player_healing_multiplier(), 0.25)
	_step(state, FAR_PLAYER, 1)
	assert_eq(state.get_player_healing_multiplier(), 0.5)
