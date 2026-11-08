extends ArenaCombatTestCase

# Zum Strahlenkreuz in der Arena (PRD Warlock-Mechaniken, Abschnitte 4 und 10) gibt es keine
# Referenz in TheIdle: alle Tests sind neu. Solange der Warlock ausgeblendet ist (Teleport und
# Bodenkreis in der Mitte), ist er kein Ziel des Feuerballs und macht keinen Kontaktschaden. Zahlen:
# Das Strahlenkreuz startet nach 0,5 s, der Boss steht bei (900, 506,5) mit Radius 55, die Figur mit
# Radius 18 berührt ihn bis Abstand 73; Feuerball 700 pro Sekunde (die Figur steht bei y = 893,
# braucht 0,55 s bis zum Boss).

const BOSS_AIM: Vector2 = Vector2(900.0, 506.5)
const CONTACT_POINT: Vector2 = Vector2(900.0, 546.5)


func _beams_gameplay() -> WarlockGameplayConfig:
	var gameplay := WarlockBossFixture.quiet_gameplay_config()
	gameplay.rotating_beams.enabled = true
	gameplay.rotating_beams.min_phase = 1
	gameplay.rotating_beams.cooldown_s = 0.5
	gameplay.rotating_beams.randomize_start_angle = false
	gameplay.rotating_beams.random_direction = false
	return gameplay


func _beams_of(arena: BossArena) -> RotatingBeamsAbility:
	return (arena.get_boss() as WarlockBoss).get_state().get_rotating_beams_ability()


## Läuft, bis der Warlock zu verschwinden beginnt (höchstens `limit` Frames).
func _run_until_the_boss_fades(arena: BossArena, limit: int = 300) -> bool:
	for frame in limit:
		if _beams_of(arena).get_state() == RotatingBeamsAbility.State.TELEPORT_OUT:
			return true
		run_frames(arena, 1, BOSS_AIM)
	return false


func test_the_boss_does_no_contact_damage_while_it_is_faded_out() -> void:
	var arena := build_arena_with_boss(_beams_gameplay())
	assert_true(_run_until_the_boss_fades(arena))
	var hp_before := arena.get_player_vitals().hp
	(arena.get_node("%Player") as PlayerCharacter).place_at(CONTACT_POINT)

	run_frames(arena, 20, BOSS_AIM)

	assert_false(arena.get_boss().is_targetable())
	assert_eq(arena.get_player_vitals().hp, hp_before)


func test_the_boss_does_contact_damage_again_once_it_has_arrived() -> void:
	var arena := build_arena_with_boss(_beams_gameplay())
	assert_true(_run_until_the_boss_fades(arena))
	var hp_before := arena.get_player_vitals().hp
	(arena.get_node("%Player") as PlayerCharacter).place_at(CONTACT_POINT)

	# 0,4 s Ausblenden und 0,6 s Bodenkreis, dann ist der Warlock da.
	run_frames(arena, 70, BOSS_AIM)

	assert_true(arena.get_boss().is_targetable())
	assert_lt(arena.get_player_vitals().hp, hp_before)


func test_a_fireball_flies_through_the_faded_boss() -> void:
	var arena := build_arena_with_boss(_beams_gameplay())
	assert_true(_run_until_the_boss_fades(arena))
	var hp_fraction_before := arena.get_boss().get_hp_fraction()

	Input.action_press(&"fire")
	run_frames(arena, 4, BOSS_AIM)
	Input.action_release(&"fire")
	run_frames(arena, 40, BOSS_AIM)

	assert_false(arena.get_boss().is_targetable())
	assert_eq(arena.get_boss().get_hp_fraction(), hp_fraction_before)
