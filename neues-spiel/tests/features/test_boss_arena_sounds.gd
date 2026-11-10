extends ArenaEncounterTestCase

# Neu, ohne TS-Vorlage (PRD Sound-System 4): Die Töne im Boss-Kampf an ihren Stellen: Erscheinen,
# Feuerball, Blink, Treffer und Sieg, Schaden an der Figur und die Angriffe des Warlock (Zauber,
# Feuerwand, Strahlenkreuz, Wut). Der echte `AudioService` bekommt eine Probe-Config
# (`AudioTestHelper`).

const PROBED_EVENTS: Array[SoundEvent.Id] = [
	SoundEvent.Id.BOSS_APPEAR,
	SoundEvent.Id.FIREBALL_CAST,
	SoundEvent.Id.BLINK,
	SoundEvent.Id.BOSS_HIT,
	SoundEvent.Id.BOSS_DEFEATED,
	SoundEvent.Id.PLAYER_HURT,
	SoundEvent.Id.BOSS_CAST,
	SoundEvent.Id.BOSS_WALL_WARNING,
	SoundEvent.Id.BOSS_BEAMS_CHARGE,
	SoundEvent.Id.BOSS_ENRAGE,
]


func before_each() -> void:
	super.before_each()
	AudioTestHelper.install_probe(PROBED_EVENTS)


func after_each() -> void:
	AudioTestHelper.restore()
	super.after_each()


func _warlock_gameplay() -> WarlockGameplayConfig:
	var gameplay := WarlockBossFixture.quiet_gameplay_config()
	gameplay.arcane_orb.enabled = true
	gameplay.sweep_wall.enabled = true
	gameplay.rotating_beams.enabled = true
	return gameplay


func _voices(event: SoundEvent.Id) -> int:
	return AudioTestHelper.count_voices(event)


func test_the_boss_appearing_plays_the_boss_appear_event() -> void:
	build_arena_with_boss()

	assert_eq(_voices(SoundEvent.Id.BOSS_APPEAR), 1)


func test_a_fight_without_a_boss_plays_no_boss_appear_event() -> void:
	build_arena()

	assert_eq(_voices(SoundEvent.Id.BOSS_APPEAR), 0)


func test_a_fireball_hitting_the_boss_plays_cast_and_boss_hit() -> void:
	var arena := build_arena_with_boss()

	hit_the_boss_once(arena)

	assert_gt(_voices(SoundEvent.Id.FIREBALL_CAST), 0)
	assert_gt(_voices(SoundEvent.Id.BOSS_HIT), 0)


func test_blink_plays_the_blink_event() -> void:
	var arena := build_arena()
	Input.action_press(&"move_right")

	arena.try_blink()

	assert_eq(_voices(SoundEvent.Id.BLINK), 1)


func test_a_blink_without_a_direction_plays_nothing() -> void:
	var arena := build_arena()

	arena.try_blink()

	assert_eq(_voices(SoundEvent.Id.BLINK), 0)


func test_defeating_the_boss_plays_the_boss_defeated_event() -> void:
	var arena := build_arena_with_boss()

	defeat_the_boss(arena)

	assert_eq(_voices(SoundEvent.Id.BOSS_DEFEATED), 1)


func test_damage_to_the_figure_plays_the_player_hurt_event() -> void:
	var arena := build_arena_with_boss()

	arena._damage_player(5.0)

	assert_eq(_voices(SoundEvent.Id.PLAYER_HURT), 1)


func test_the_orb_cast_plays_the_boss_cast_event_once() -> void:
	var arena := build_arena_with_boss(_warlock_gameplay())

	arena.trigger_warlock_debug(WarlockBoss.DebugTrigger.ORB)
	run_frames(arena, 3, AIM)

	assert_eq(_voices(SoundEvent.Id.BOSS_CAST), 1)


func test_the_wall_warning_plays_the_wall_warning_event_once() -> void:
	var arena := build_arena_with_boss(_warlock_gameplay())

	arena.trigger_warlock_debug(WarlockBoss.DebugTrigger.WALL)
	run_frames(arena, 3, AIM)

	assert_eq(_voices(SoundEvent.Id.BOSS_WALL_WARNING), 1)


func test_the_beam_charge_plays_the_beams_charge_event_once() -> void:
	var arena := build_arena_with_boss(_warlock_gameplay())
	var beams := (arena.get_boss() as WarlockBoss).get_state().get_attacks().beams

	arena.trigger_warlock_debug(WarlockBoss.DebugTrigger.BEAMS)
	for frame in 600:
		arena.run_frame_with_aim(FRAME_S, AIM)
		if beams.get_state() == RotatingBeamsAbility.State.TELEGRAPH:
			break
	run_frames(arena, 2, AIM)

	assert_eq(_voices(SoundEvent.Id.BOSS_BEAMS_CHARGE), 1)


func test_the_enrage_plays_the_enrage_event_once() -> void:
	var arena := build_arena_with_boss(_warlock_gameplay())

	arena.trigger_warlock_debug(WarlockBoss.DebugTrigger.ENRAGE)
	run_frames(arena, 3, AIM)

	assert_eq(_voices(SoundEvent.Id.BOSS_ENRAGE), 1)
