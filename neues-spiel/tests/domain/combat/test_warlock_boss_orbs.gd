extends GutTest

# Zur Arkankugel im Zusammenspiel mit dem Boss (PRD Warlock-Mechaniken, Abschnitte 5 und 6) gibt es
# keine Referenz in TheIdle: alle Tests sind neu, die Erwartung von Hand gerechnet. Der Boss steht
# praktisch still bei (900, 506) und greift sonst nicht an (`quiet_gameplay_config`), die Kugel hat
# eine Abklingzeit von 1 s. Der Zauber hat 6 Bilder bei 12 fps, das Freisetzungsbild ist Bild 4: Die
# Kugel fliegt 250 ms nach dem Beginn des Zaubers los (in der Wut 250 / 1,3 = 192,3 ms). Schritte zu
# 100 ms: Der Zauber beginnt im 10. Schritt, die Kugel kommt im 12. (in der Wut im 11.).

const STEP_MS: float = 100.0


func _gameplay() -> WarlockGameplayConfig:
	var config := WarlockBossFixture.quiet_gameplay_config()
	config.arcane_orb.enabled = true
	config.arcane_orb.cooldown_s = 1.0
	return config


func _boss(gameplay: WarlockGameplayConfig = null, damage: float = 0.0) -> WarlockBossState:
	var boss := WarlockBossFixture.build(gameplay if gameplay != null else _gameplay())
	if damage > 0.0:
		boss.take_damage(damage)
		WarlockBossFixture.step(boss, 0.0)
	return boss


func _steps(boss: WarlockBossState, count: int, player: CircleHitbox = null) -> float:
	var damage := 0.0
	for step in count:
		damage += WarlockBossFixture.step(boss, STEP_MS, player)
	return damage


func test_in_phase_one_the_boss_casts_when_the_cooldown_has_passed() -> void:
	var boss := _boss()
	_steps(boss, 9)
	assert_eq(boss.get_animation().state, WarlockAnimation.State.WALK)

	_steps(boss, 1)

	assert_eq(boss.get_animation().state, WarlockAnimation.State.CAST)
	assert_true(boss.get_attacks().orbs.is_casting())
	assert_eq(boss.get_attacks().orbs.get_orbs().size(), 0)


func test_the_orb_leaves_at_the_release_frame_of_the_cast() -> void:
	var boss := _boss()

	_steps(boss, 11)
	assert_eq(boss.get_attacks().orbs.get_orbs().size(), 0, "150 ms nach dem Beginn")

	_steps(boss, 1)
	assert_eq(boss.get_attacks().orbs.get_orbs().size(), 1, "250 ms sind um")


func test_the_orb_leaves_at_once_when_it_is_not_tied_to_the_release_frame() -> void:
	var visual := WarlockFixture.build_visual_config()
	visual.cast_sync_ability_to_release_frame = false
	var boss := WarlockBossFixture.build(_gameplay(), visual)

	_steps(boss, 10)

	assert_eq(boss.get_attacks().orbs.get_orbs().size(), 1)


func test_the_enrage_shortens_the_cooldown_after_a_cast() -> void:
	var gameplay := _gameplay()
	gameplay.phases.enrage_cooldown_multiplier = 0.6
	var boss := _boss(gameplay, 75.0)
	assert_true(boss.is_enraged())

	_steps(boss, 10)

	assert_almost_eq(boss.get_attacks().orbs.get_ms_until_next_cast(), 600.0, 0.001)


func test_the_enrage_releases_the_orb_sooner_because_the_cast_is_faster() -> void:
	var boss := _boss(null, 75.0)

	_steps(boss, 10)
	assert_eq(boss.get_attacks().orbs.get_orbs().size(), 0)

	_steps(boss, 1)
	assert_eq(boss.get_attacks().orbs.get_orbs().size(), 1, "192,3 ms sind um")


func test_a_disabled_orb_is_never_cast() -> void:
	var gameplay := _gameplay()
	gameplay.arcane_orb.enabled = false
	var boss := _boss(gameplay)

	_steps(boss, 40)

	assert_eq(boss.get_attacks().orbs.get_orbs().size(), 0)
	assert_ne(boss.get_animation().state, WarlockAnimation.State.CAST)


func test_an_orb_waits_for_its_minimum_phase_but_is_free_in_the_enrage() -> void:
	var gameplay := _gameplay()
	gameplay.arcane_orb.min_phase = 2
	gameplay.arcane_orb.max_phase = 2
	var phase_one := _boss(gameplay)
	_steps(phase_one, 30)
	assert_eq(phase_one.get_attacks().orbs.get_orbs().size(), 0, "Phase 1")

	var phase_two := _boss(gameplay, 40.0)
	assert_eq(phase_two.get_phase(), BossPhase.Phase.TWO)
	_steps(phase_two, 12)
	assert_eq(phase_two.get_attacks().orbs.get_orbs().size(), 1, "Phase 2")

	var enraged := _boss(gameplay, 75.0)
	_steps(enraged, 12)
	assert_eq(enraged.get_attacks().orbs.get_orbs().size(), 1, "Wut")


func test_an_orb_that_hits_the_player_deals_its_damage_through_advance() -> void:
	# Die Figur steht bei (1100, 506): Die Kugel (380 pro Sekunde) trifft sie 10 Schritte nach dem
	# Beginn des Zaubers und nimmt 15 Schaden mit.
	var boss := _boss()
	var player := CircleHitbox.create(Vector2(1100.0, 506.0), 18.0)

	var damage := _steps(boss, 19, player)

	assert_eq(damage, 15.0)


func test_the_boss_casts_again_after_every_cooldown() -> void:
	var boss := _boss()
	_steps(boss, 10)
	boss.get_animation().consume_restart()

	_steps(boss, 10)

	assert_eq(boss.get_animation().state, WarlockAnimation.State.CAST)
	assert_true(boss.get_animation().consume_restart())
