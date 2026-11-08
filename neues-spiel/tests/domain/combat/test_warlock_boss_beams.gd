extends GutTest

# Zum Strahlenkreuz im Zusammenspiel mit dem Boss (PRD Warlock-Mechaniken, Abschnitte 5, 6 und 10)
# gibt es keine Referenz in TheIdle: alle Tests sind neu, die Erwartung von Hand gerechnet. Das
# Strahlenkreuz hat eine Abklingzeit von 1 s und startet im 10. Schritt (Schritte zu 100 ms; die
# Zeitachse steht in test_rotating_beams_ability.gd): Ausblenden bis Schritt 13, Bodenkreis bis 19,
# Ankunft in Schritt 20, Vorwarnung bis 32, Drehen ab 33 bis 92, Verblassen bis 95. Phase 2
# (Fixture: bei 70 % Leben) erreicht der Boss mit 40 Schaden, die Wut mit 75.

const STEP_MS: float = 100.0
const ARENA_CENTER: Vector2 = Vector2(900.0, 506.5)


func _gameplay() -> WarlockGameplayConfig:
	var config := WarlockBossFixture.quiet_gameplay_config()
	config.rotating_beams.enabled = true
	config.rotating_beams.cooldown_s = 1.0
	config.rotating_beams.randomize_start_angle = false
	config.rotating_beams.random_direction = false
	return config


func _boss(
	damage: float, gameplay: WarlockGameplayConfig = null, start: Vector2 = WarlockBossFixture.START
) -> WarlockBossState:
	var boss := WarlockBossFixture.build(gameplay if gameplay != null else _gameplay(), null, start)
	boss.take_damage(damage)
	WarlockBossFixture.step(boss, 0.0)
	return boss


func _steps(boss: WarlockBossState, count: int, player: CircleHitbox = null) -> float:
	var damage := 0.0
	for step in count:
		damage += WarlockBossFixture.step(boss, STEP_MS, player)
	return damage


func test_in_phase_one_there_is_no_beam_cross() -> void:
	var boss := _boss(0.0)

	_steps(boss, 40)

	assert_eq(boss.get_attacks().beams.get_state(), RotatingBeamsAbility.State.IDLE)


func test_in_phase_two_the_boss_fades_out_when_the_cooldown_has_passed() -> void:
	var boss := _boss(40.0)

	_steps(boss, 10)

	assert_eq(boss.get_attacks().beams.get_state(), RotatingBeamsAbility.State.TELEPORT_OUT)


func test_in_the_enrage_the_beams_are_available_whatever_the_minimum_phase() -> void:
	var gameplay := _gameplay()
	gameplay.rotating_beams.min_phase = 9
	var calm := _boss(40.0, gameplay)
	var enraged := _boss(75.0, gameplay)

	_steps(calm, 10)
	_steps(enraged, 10)

	assert_eq(calm.get_attacks().beams.get_state(), RotatingBeamsAbility.State.IDLE)
	assert_eq(enraged.get_attacks().beams.get_state(), RotatingBeamsAbility.State.TELEPORT_OUT)


func test_the_boss_cannot_be_hit_until_it_arrives_in_the_middle() -> void:
	var boss := _boss(40.0)
	_steps(boss, 9)
	assert_true(boss.is_targetable(), "wartet")

	_steps(boss, 1)
	assert_false(boss.is_targetable(), "Ausblenden, Schritt 10")
	_steps(boss, 9)
	assert_false(boss.is_targetable(), "Bodenkreis, Schritt 19")

	_steps(boss, 1)
	assert_true(boss.is_targetable(), "angekommen, Schritt 20")


func test_the_boss_jumps_to_the_middle_of_the_arena_on_arrival() -> void:
	var boss := _boss(40.0, null, Vector2(300.0, 300.0))
	_steps(boss, 19)
	assert_eq(boss.get_position(), Vector2(300.0, 300.0))

	_steps(boss, 1)

	assert_eq(boss.get_position(), ARENA_CENTER)


func test_the_boss_does_not_move_while_the_beams_run() -> void:
	var gameplay := WarlockBossFixture.wandering_gameplay_config()
	gameplay.rotating_beams.enabled = true
	gameplay.rotating_beams.cooldown_s = 1.0
	var boss := _boss(40.0, gameplay, Vector2(300.0, 300.0))
	_steps(boss, 9)
	assert_ne(boss.get_position(), Vector2(300.0, 300.0), "vorher wandert er")

	_steps(boss, 11)
	assert_eq(boss.get_position(), ARENA_CENTER)
	for step in range(21, 96):
		_steps(boss, 1)
		assert_eq(boss.get_position(), ARENA_CENTER, "Schritt %d" % step)
		assert_eq(boss.get_velocity(), Vector2.ZERO)


func test_the_boss_moves_on_from_the_middle_after_the_beams() -> void:
	var gameplay := WarlockBossFixture.wandering_gameplay_config()
	gameplay.rotating_beams.enabled = true
	gameplay.rotating_beams.cooldown_s = 1.0
	var boss := _boss(40.0, gameplay, Vector2(300.0, 300.0))
	_steps(boss, 96)

	_steps(boss, 10)

	assert_ne(boss.get_position(), ARENA_CENTER)


func test_the_boss_holds_the_cast_for_the_whole_time_and_then_walks_again() -> void:
	var boss := _boss(40.0)
	_steps(boss, 20)
	assert_eq(boss.get_animation().state, WarlockAnimation.State.CAST, "Ankunft")

	_steps(boss, 40)
	assert_eq(boss.get_animation().state, WarlockAnimation.State.CAST, "mitten im Drehen")

	_steps(boss, 36)
	assert_eq(boss.get_animation().state, WarlockAnimation.State.CAST, "Schritt 96, vorbei")

	_steps(boss, 1)
	assert_eq(boss.get_animation().state, WarlockAnimation.State.WALK)


func test_a_beam_damages_the_player_through_advance() -> void:
	# Die Figur steht auf dem Startstrahl (nach rechts), 200 von der Mitte.
	var boss := _boss(40.0)
	var player := WarlockBossFixture.player_at(ARENA_CENTER + Vector2(200.0, 0.0))

	var damage := _steps(boss, 33, player)

	assert_eq(damage, 25.0)


func test_damage_to_the_boss_is_multiplied_while_the_beams_run() -> void:
	var gameplay := _gameplay()
	gameplay.rotating_beams.boss_damage_taken_multiplier = 2.0
	var boss := _boss(40.0, gameplay)
	_steps(boss, 5)
	var hp_before := boss.get_hp()
	boss.take_damage(5.0)
	assert_eq(hp_before - boss.get_hp(), 5.0, "vorher normal")

	_steps(boss, 30)
	hp_before = boss.get_hp()
	boss.take_damage(5.0)

	assert_eq(hp_before - boss.get_hp(), 10.0)


func test_the_heal_on_a_miss_works_during_the_beams() -> void:
	var boss := _boss(40.0)
	_steps(boss, 40)
	assert_true(boss.get_attacks().beams.is_active())
	var hp_before := boss.get_hp()

	boss.heal_on_player_miss(1)

	assert_eq(boss.get_hp() - hp_before, 2.0)


func test_the_heal_on_a_miss_works_in_the_enrage() -> void:
	var boss := _boss(75.0)
	assert_true(boss.is_enraged())
	var hp_before := boss.get_hp()

	boss.heal_on_player_miss(2)

	assert_eq(boss.get_hp() - hp_before, 4.0)


func test_outside_the_enrage_the_wall_and_the_beams_never_run_together_and_orbs_wait() -> void:
	var gameplay := _gameplay()
	gameplay.sweep_wall.enabled = true
	gameplay.sweep_wall.cooldown_s = 1.0
	gameplay.arcane_orb.enabled = true
	gameplay.arcane_orb.cooldown_s = 1.0
	var boss := _boss(40.0, gameplay)
	var wall_ran := false
	var beams_ran := false

	for step in 400:
		_steps(boss, 1)
		var wall_is_active := boss.get_attacks().wall.is_active()
		var beams_are_active := boss.get_attacks().beams.is_active()
		assert_false(wall_is_active and beams_are_active, "Schritt %d" % (step + 1))
		if wall_is_active or beams_are_active:
			assert_false(boss.get_attacks().orbs.is_casting(), "Schritt %d" % (step + 1))
		wall_ran = wall_ran or wall_is_active
		beams_ran = beams_ran or beams_are_active

	assert_true(wall_ran, "die Wand kam vor")
	assert_true(beams_ran, "das Strahlenkreuz kam vor")


func test_in_the_enrage_the_wall_and_the_beams_may_overlap_but_orbs_still_wait() -> void:
	var gameplay := _gameplay()
	gameplay.sweep_wall.enabled = true
	gameplay.sweep_wall.cooldown_s = 1.0
	gameplay.sweep_wall.starts_ready = false
	gameplay.arcane_orb.enabled = true
	gameplay.arcane_orb.cooldown_s = 1.0
	var boss := _boss(75.0, gameplay)
	var overlapped := false

	for step in 1200:
		_steps(boss, 1)
		var wall_is_active := (
			boss.get_attacks().wall.is_active() or boss.get_attacks().wall_second.is_active()
		)
		var beams_are_active := boss.get_attacks().beams.is_active()
		overlapped = overlapped or (wall_is_active and beams_are_active)
		if wall_is_active or beams_are_active:
			assert_false(boss.get_attacks().orbs.is_casting(), "Schritt %d" % (step + 1))

	assert_true(overlapped, "Wand und Kreuz liefen irgendwann zugleich")


# --- Weniger Schaden in der Wut ---


func _reduced_gameplay() -> WarlockGameplayConfig:
	var gameplay := _gameplay()
	gameplay.rotating_beams.enrage_damage_taken_multiplier = 0.3
	return gameplay


func test_in_the_enrage_the_boss_takes_70_percent_less_damage_while_the_beams_run() -> void:
	var boss := _boss(75.0, _reduced_gameplay())
	_steps(boss, 40)
	assert_true(boss.get_attacks().beams.is_active())
	var hp_before := boss.get_hp()

	boss.take_damage(10.0)

	assert_almost_eq(boss.get_hp(), hp_before - 3.0, 0.001)


func test_in_the_enrage_the_boss_takes_damage_again_after_the_beams() -> void:
	var boss := _boss(75.0, _reduced_gameplay())
	_steps(boss, 100)
	assert_false(boss.get_attacks().beams.is_active())
	var hp_before := boss.get_hp()

	boss.take_damage(10.0)

	assert_eq(boss.get_hp(), hp_before - 10.0)


func test_before_the_enrage_the_boss_takes_damage_while_the_beams_run() -> void:
	var boss := _boss(40.0, _reduced_gameplay())
	_steps(boss, 40)
	var hp_before := boss.get_hp()

	boss.take_damage(10.0)

	assert_eq(boss.get_hp(), hp_before - 10.0)


func test_the_damage_reduction_can_be_switched_off() -> void:
	var gameplay := _reduced_gameplay()
	gameplay.rotating_beams.enrage_damage_taken_multiplier = 1.0
	var boss := _boss(75.0, gameplay)
	_steps(boss, 40)
	var hp_before := boss.get_hp()

	boss.take_damage(10.0)

	assert_eq(boss.get_hp(), hp_before - 10.0)


func test_in_the_enrage_the_beams_turn_faster() -> void:
	var calm_gameplay := _gameplay()
	calm_gameplay.rotating_beams.enrage_rotation_multiplier = 2.0
	var calm := _boss(40.0, calm_gameplay)
	var angry := _boss(75.0, calm_gameplay)
	# Der Zauber beginnt im 10. Schritt, das Drehen im 33.; Schritt 53 ist 2 s später.
	_steps(calm, 53)
	_steps(angry, 53)

	var calm_deg := rad_to_deg(calm.get_attacks().beams.get_beam_angles()[0])
	var angry_deg := rad_to_deg(angry.get_attacks().beams.get_beam_angles()[0])

	assert_almost_eq(calm_deg, 85.0, 0.001)
	assert_almost_eq(angry_deg, 170.0, 0.001)
