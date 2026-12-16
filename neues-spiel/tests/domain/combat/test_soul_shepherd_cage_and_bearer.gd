extends GutTest

# Neu, ohne Vorbild in TheIdle (PRD Boss3_Seelenhirte, Abschnitte 3.4 bis 3.6 und 4):
# Knochengefängnis und Schildträger im Boss. Ohne Ernte wechselt die Phase direkt bei 70 %; Phase 2
# beginnt mit dem Treffer. Das erste Gefängnis kommt 8 s später (Zauber 1 s), der erste Schildträger
# 5 s später (Bodenkreis 1 s). Leben der Ziele wachsen mit dem Schaden der Figur (Käfig 6 × 1,7 =
# 10,2, Schildträger 10 × 1,7 = 17), der Einschlag mit ihrem Leben (45 × 1,966 = 88,47).

const STEP_MS: float = 100.0
const PLAYER: Vector2 = Vector2(400.0, 800.0)

var _rng: RandomNumberGenerator


func before_each() -> void:
	_rng = SoulShepherdFixture.seeded()


func _steps(state: SoulShepherdState, count: int, point: Vector2 = PLAYER) -> float:
	var damage := 0.0
	for step in count:
		damage += state.advance(
			STEP_MS, SoulShepherdFixture.player_at(point), SoulShepherdFixture.ARENA_SIZE, _rng
		)
	return damage


## Ein Boss in Phase 2 (der Treffer auf 70 % wechselt sie im nächsten Schritt).
func _phase_two(
	gameplay: SoulShepherdGameplayConfig, profile: PlayerCombatProfile = null
) -> SoulShepherdState:
	var state := SoulShepherdFixture.build(gameplay, profile)
	state.take_damage(90.0)
	return state


func _targets_of_kind(state: SoulShepherdState, kind: CombatTarget.Kind) -> Array[CombatTarget]:
	var found: Array[CombatTarget] = []
	for target in state.get_targets(BossCharacter.BOSS_TARGET_ID):
		if target.kind == kind:
			found.append(target)
	return found


# --- Knochengefängnis ---


func test_in_phase_two_the_boss_casts_the_cage_and_it_holds_the_player() -> void:
	var state := _phase_two(SoulShepherdFixture.cage_gameplay_config())

	_steps(state, 80)
	assert_eq(state.get_animation().state, SoulShepherdAnimation.State.CAST)
	assert_null(state.get_player_constraint())
	_steps(state, 10)

	var constraint := state.get_player_constraint()
	assert_not_null(constraint)
	assert_eq(constraint.center, PLAYER)
	assert_eq(_targets_of_kind(state, CombatTarget.Kind.CAGE).size(), 1)


func test_shooting_the_cage_free_releases_the_player() -> void:
	var state := _phase_two(SoulShepherdFixture.cage_gameplay_config())
	_steps(state, 90)
	var cage := _targets_of_kind(state, CombatTarget.Kind.CAGE)[0]

	state.take_damage_on(cage.target_id, 6.0, BossCharacter.BOSS_TARGET_ID)

	assert_null(state.get_player_constraint())
	assert_eq(state.get_hp(), 210.0, "der Käfig ist nicht der Boss")


func test_the_blast_hurts_and_burns_the_healing() -> void:
	var state := _phase_two(SoulShepherdFixture.cage_gameplay_config())
	_steps(state, 90)

	var damage := _steps(state, 45)

	assert_eq(damage, 54.0)
	assert_gt(state.get_soulburn().get_remaining_ms(), 0.0)


func test_cage_and_blast_grow_with_the_equipment() -> void:
	var state := _phase_two(
		SoulShepherdFixture.cage_gameplay_config(), SoulShepherdFixture.strong_profile()
	)
	_steps(state, 90)

	assert_almost_eq(state.get_bone_cage().get_cage().hp, 10.2, 0.0001)
	assert_almost_eq(state.get_bone_cage().get_blast_damage(), 54.0 * 1.966, 0.0001)


## Mit Grabfeld: die erste Zone nach 7 s, danach in Phase 2 jede Sekunde (Warnung 1,2 s). Die Zone
## von 8 s warnt noch, wenn sich der Käfig bei 9 s schließt.
func _cage_with_graves() -> SoulShepherdState:
	var config := SoulShepherdFixture.cage_gameplay_config()
	config.grave_field.enabled = true
	config.grave_field.cooldown_s_by_phase = [7.0, 1.0, 5.0] as Array[float]
	return _phase_two(config)


func _warnings(state: SoulShepherdState) -> Array[HazardZone]:
	var warnings: Array[HazardZone] = []
	for zone in state.get_grave_field().get_zones():
		if zone.state == HazardZone.State.WARNING:
			warnings.append(zone)
	return warnings


func test_closing_the_cage_removes_warnings_that_would_hit_inside() -> void:
	var state := _cage_with_graves()
	_steps(state, 89)
	assert_eq(_warnings(state).size(), 1)

	_steps(state, 1)

	assert_eq(_warnings(state).size(), 0)
	assert_eq(state.get_grave_field().get_zones().size(), 1, "die aktive Zone bleibt")


func test_while_caged_no_new_grave_field_comes() -> void:
	var state := _cage_with_graves()
	_steps(state, 90)
	var zone_count := state.get_grave_field().get_zones().size()

	_steps(state, 20)

	assert_true(state.get_bone_cage().is_player_caged())
	assert_eq(state.get_grave_field().get_zones().size(), zone_count)
	_steps(state, 1, PLAYER + Vector2(300.0, 0.0))
	_steps(state, 10, PLAYER + Vector2(300.0, 0.0))
	assert_gt(state.get_grave_field().get_zones().size(), zone_count, "draußen geht es weiter")


# --- Schildträger ---


func test_in_phase_two_the_boss_calls_a_bearer_who_shields_him() -> void:
	var state := _phase_two(SoulShepherdFixture.bearer_gameplay_config())

	_steps(state, 50)
	assert_eq(state.get_animation().state, SoulShepherdAnimation.State.CAST)
	_steps(state, 10)

	var bearers := _targets_of_kind(state, CombatTarget.Kind.ADD)
	assert_eq(bearers.size(), 1)
	assert_almost_eq(bearers[0].hitbox.radius, 30.0, 0.0001)
	assert_eq(state.get_contact_hitboxes().size(), 2, "Boss und Schildträger")


func test_damage_on_the_bearer_does_not_hurt_the_boss() -> void:
	var state := _phase_two(
		SoulShepherdFixture.bearer_gameplay_config(), SoulShepherdFixture.strong_profile()
	)
	_steps(state, 60)
	var bearer := _targets_of_kind(state, CombatTarget.Kind.ADD)[0]
	assert_almost_eq(state.get_shield_bearers().get_bearers()[0].hp, 17.0, 0.0001)

	state.take_damage_on(bearer.target_id, 17.0, BossCharacter.BOSS_TARGET_ID)

	assert_eq(_targets_of_kind(state, CombatTarget.Kind.ADD).size(), 0)
	assert_eq(state.get_hp(), 210.0)


func test_a_defeated_boss_has_no_contact_circles() -> void:
	var state := _phase_two(SoulShepherdFixture.bearer_gameplay_config())
	_steps(state, 60)

	state.take_damage(1000.0)

	assert_eq(state.get_contact_hitboxes().size(), 0)


# --- Seelenernte ---


func test_the_harvest_ends_a_running_cage_without_a_blast_and_bearers_stay() -> void:
	# Ernte II bei 40 %: Das Gefängnis endet ohne Einschlag, der Schildträger bleibt.
	var config := SoulShepherdFixture.cage_gameplay_config()
	config.shield_bearer.enabled = true
	config.soul_harvest.enabled = true
	var state := SoulShepherdFixture.build(config)
	_finish_first_harvest(state)
	assert_eq(state.get_phase(), BossPhase.Phase.TWO)
	_steps(state, 90)
	assert_not_null(state.get_player_constraint())

	state.take_damage(state.get_hp() - 120.0)
	_steps(state, 60, Vector2(1700.0, 950.0))

	assert_eq(state.get_stance(), SoulShepherdState.Stance.HARVESTING)
	assert_null(state.get_player_constraint())
	assert_null(state.get_bone_cage().get_cage())
	assert_eq(state.get_bone_cage().consume_blasts(), [] as Array[Vector2])
	assert_eq(state.get_shield_bearers().get_bearers().size(), 1)


## Ernte I: Leben auf 70 %, bis zu den Ankern, alle zerstören, erschöpft bis Phase 2.
func _finish_first_harvest(state: SoulShepherdState) -> void:
	state.take_damage(90.0)
	_steps(state, 20)
	for target in _targets_of_kind(state, CombatTarget.Kind.ANCHOR):
		state.take_damage_on(target.target_id, 100.0, BossCharacter.BOSS_TARGET_ID)
	for step in 100:
		_steps(state, 1)
		if state.get_phase() == BossPhase.Phase.TWO:
			return
