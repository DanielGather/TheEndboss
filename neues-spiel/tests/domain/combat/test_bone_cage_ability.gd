extends GutTest

# Neu, ohne Vorbild in TheIdle (PRD Boss3_Seelenhirte, Abschnitt 3.5): das Knochengefängnis. Ab
# Phase 2 zaubert der Boss 8 s nach Beginn der Phase das erste (danach alle 24 s, in Phase 3 alle
# 22 s, mal dem Faktor des Seelenhungers). 1 s lang folgt die Ansage der Figur, dann schließt sich
# der Käfig (Radius 70, 6 Leben) um sie. 4,5 s nach dem Schließen schlägt es in der Mitte ein
# (45 Schaden, Radius 90, Treffer, wenn er die Figur berührt), auch wenn der Käfig schon zerstört
# oder verlassen ist. Figur mit Hitbox-Radius 18.

const STEP_MS: float = 100.0
const PLAYER: Vector2 = Vector2(500.0, 500.0)


func _config() -> BoneCageConfig:
	return SoulShepherdFixture.gameplay_config().bone_cage


func _ability(config: BoneCageConfig = null) -> BoneCageAbility:
	return BoneCageAbility.create(
		config if config != null else _config(), 6.0, 45.0, TargetIds.new()
	)


func _steps(
	ability: BoneCageAbility,
	count: int,
	point: Vector2 = PLAYER,
	phase: BossPhase.Phase = BossPhase.Phase.TWO,
	may_cast: bool = true,
	cooldown_multiplier: float = 1.0
) -> float:
	var damage := 0.0
	for step in count:
		damage += ability.advance(
			STEP_MS, SoulShepherdFixture.player_at(point), phase, cooldown_multiplier, may_cast
		)
	return damage


## Ein Käfig, der sich gerade um die Figur bei `PLAYER` geschlossen hat (8 s + 1 s).
func _closed_ability() -> BoneCageAbility:
	var ability := _ability()
	_steps(ability, 90)
	return ability


func test_in_phase_one_no_cage_comes() -> void:
	var ability := _ability()

	_steps(ability, 300, PLAYER, BossPhase.Phase.ONE)

	assert_null(ability.get_cage())


func test_the_first_cast_begins_after_the_first_cast_time_under_the_player() -> void:
	var ability := _ability()

	_steps(ability, 79)
	assert_null(ability.get_cage())
	_steps(ability, 1)

	assert_eq(ability.get_cage().state, BoneCage.State.CASTING)
	assert_eq(ability.get_cage().center, PLAYER)
	assert_true(ability.consume_cast_started())
	assert_false(ability.consume_cast_started(), "nur einmal")


func test_the_announcement_follows_the_player_and_the_cage_closes_where_she_stands() -> void:
	var ability := _ability()
	_steps(ability, 80)
	var moved := PLAYER + Vector2(100.0, 0.0)

	_steps(ability, 9, moved)
	assert_eq(ability.get_cage().state, BoneCage.State.CASTING)
	assert_null(ability.get_constraint(), "die Ansage hält noch nicht fest")
	_steps(ability, 1, moved)

	var cage := ability.get_cage()
	assert_eq(cage.state, BoneCage.State.CLOSED)
	assert_eq(cage.center, moved)
	assert_eq(cage.hp, 6.0)
	assert_true(ability.consume_closed())
	assert_true(ability.is_player_caged())
	assert_eq(ability.get_constraint().center, moved)
	assert_eq(ability.get_constraint().radius, 70.0)


func test_only_the_closed_cage_is_a_target_and_it_is_a_wall() -> void:
	var casting := _ability()
	_steps(casting, 85)
	var closed := _closed_ability()

	assert_eq(casting.get_targets().size(), 0)
	var targets := closed.get_targets()
	assert_eq(targets.size(), 1)
	assert_eq(targets[0].kind, CombatTarget.Kind.CAGE)
	assert_eq(targets[0].hitbox.radius, 70.0)
	assert_eq(targets[0].target_id, closed.get_cage().id)


func test_damage_lowers_the_life_and_at_zero_the_cage_breaks() -> void:
	var ability := _closed_ability()
	var cage_id := ability.get_cage().id

	ability.damage_cage(cage_id, 5.0)
	assert_eq(ability.get_cage().hp, 1.0)
	assert_true(ability.is_player_caged())
	ability.damage_cage(cage_id + 1, 5.0)
	assert_eq(ability.get_cage().hp, 1.0, "eine andere Nummer ändert nichts")
	ability.damage_cage(cage_id, 5.0)

	assert_eq(ability.get_cage().state, BoneCage.State.FUSE)
	assert_false(ability.is_player_caged())
	assert_null(ability.get_constraint())
	assert_eq(ability.get_targets().size(), 0)
	assert_true(ability.consume_broken())


func test_leaving_the_cage_ends_it_but_not_the_fuse() -> void:
	var ability := _closed_ability()

	_steps(ability, 1, PLAYER + Vector2(250.0, 0.0))

	assert_eq(ability.get_cage().state, BoneCage.State.FUSE)
	assert_null(ability.get_constraint())
	assert_true(ability.consume_escaped())
	assert_false(ability.consume_broken())


func test_the_blast_comes_after_the_fuse_and_hits_who_still_stands_inside() -> void:
	var ability := _closed_ability()

	assert_eq(_steps(ability, 44), 0.0)
	assert_eq(_steps(ability, 1), 45.0)

	assert_null(ability.get_cage())
	assert_eq(ability.consume_blasts(), [PLAYER] as Array[Vector2])
	assert_eq(ability.consume_blasts(), [] as Array[Vector2])


func test_the_blast_hits_only_within_its_radius() -> void:
	# Radius 90 plus Figur 18: Bei 108 berührt der Einschlag sie, bei 108,1 nicht mehr.
	var touched := _closed_ability()
	touched.damage_cage(touched.get_cage().id, 6.0)
	var missed := _closed_ability()
	missed.damage_cage(missed.get_cage().id, 6.0)

	assert_eq(_steps(touched, 45, PLAYER + Vector2(108.0, 0.0)), 45.0)
	assert_eq(_steps(missed, 45, PLAYER + Vector2(108.1, 0.0)), 0.0)


func test_after_blinking_out_the_blast_still_comes() -> void:
	var ability := _closed_ability()
	_steps(ability, 1, PLAYER + Vector2(250.0, 0.0))

	_steps(ability, 43, PLAYER + Vector2(250.0, 0.0))
	var damage := _steps(ability, 1, PLAYER + Vector2(50.0, 0.0))

	assert_eq(damage, 45.0)


func test_the_next_cast_comes_after_the_cooldown_times_the_hunger() -> void:
	# Faktor 0,5: 24 s × 0,5 = 12 s nach dem Beginn des ersten Zaubers.
	var ability := _ability()
	_steps(ability, 80, PLAYER, BossPhase.Phase.TWO, true, 0.5)
	ability.consume_cast_started()

	_steps(ability, 119, PLAYER + Vector2(300.0, 0.0), BossPhase.Phase.TWO, true, 0.5)
	assert_false(ability.consume_cast_started())
	_steps(ability, 1, PLAYER, BossPhase.Phase.TWO, true, 0.5)

	assert_true(ability.consume_cast_started())


func test_phase_three_has_its_own_cooldown() -> void:
	var ability := _ability()
	_steps(ability, 80, PLAYER, BossPhase.Phase.THREE)
	ability.consume_cast_started()

	_steps(ability, 219, PLAYER + Vector2(300.0, 0.0), BossPhase.Phase.THREE)
	assert_false(ability.consume_cast_started())
	_steps(ability, 1, PLAYER, BossPhase.Phase.THREE)

	assert_true(ability.consume_cast_started())


func test_while_the_boss_may_not_cast_the_clock_stands() -> void:
	var ability := _ability()

	_steps(ability, 300, PLAYER, BossPhase.Phase.TWO, false)
	assert_null(ability.get_cage())
	_steps(ability, 79)
	assert_null(ability.get_cage())
	_steps(ability, 1)

	assert_not_null(ability.get_cage())


func test_cancel_ends_cage_and_fuse_without_a_blast() -> void:
	var ability := _closed_ability()

	ability.cancel()
	var damage := _steps(ability, 60, PLAYER + Vector2(300.0, 0.0))

	assert_eq(damage, 0.0)
	assert_eq(ability.consume_blasts(), [] as Array[Vector2])
	assert_null(ability.get_constraint())


func test_switched_off_no_cage_comes() -> void:
	var config := _config()
	config.enabled = false
	var ability := _ability(config)

	_steps(ability, 300)

	assert_null(ability.get_cage())


func test_the_cage_life_and_blast_damage_are_those_given() -> void:
	var ability := BoneCageAbility.create(_config(), 10.2, 88.47, TargetIds.new())
	_steps(ability, 90)

	assert_eq(ability.get_cage().hp, 10.2)
	assert_eq(ability.get_cage().max_hp, 10.2)
	assert_eq(ability.get_blast_damage(), 88.47)
