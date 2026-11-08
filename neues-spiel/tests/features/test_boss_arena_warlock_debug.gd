extends ArenaCombatTestCase

# Zu den Debug-Tasten des Warlock (PRD Warlock-Mechaniken, Abschnitt 9, hier die Tasten 7
# Arkankugel, 8 Feuerwand, 9 Strahlenkreuz, 0 Wut statt F7 bis F10: F8 beendet das Spiel im Godot-
# Editor) gibt es keine Referenz in TheIdle: alle Tests sind neu. Die Tasten sind Actions der
# InputMap (Regel 3) und wirken nur im Debug-Build und im laufenden Kampf gegen den Warlock. F7 bis
# F9 ignorieren Abklingzeit und Phase, F10 setzt das Leben auf die Schwelle der Wut. Der Warlock
# steht still und greift sonst nicht an (`quiet_gameplay_config`), alle Angriffe haben die
# Abklingzeit von 20 bis 14 s und sind ab Phase 2 frei.

const AIM: Vector2 = Vector2(100.0, 902.0)
const DEBUG_ACTIONS: Dictionary[StringName, Key] = {
	&"debug_warlock_orb": KEY_7,
	&"debug_warlock_wall": KEY_8,
	&"debug_warlock_beams": KEY_9,
	&"debug_warlock_enrage": KEY_0,
}


func _warlock_gameplay() -> WarlockGameplayConfig:
	var gameplay := WarlockBossFixture.quiet_gameplay_config()
	gameplay.arcane_orb.enabled = true
	gameplay.sweep_wall.enabled = true
	gameplay.rotating_beams.enabled = true
	return gameplay


func _attacks_of(arena: BossArena) -> WarlockAttacks:
	return (arena.get_boss() as WarlockBoss).get_state().get_attacks()


func _press(arena: BossArena, action: StringName) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	arena._unhandled_input(event)


func test_the_debug_actions_exist_with_the_keys_7_8_9_0() -> void:
	for action in DEBUG_ACTIONS:
		assert_true(InputMap.has_action(action), "Action %s fehlt in project.godot" % action)
		var keycodes: Array[Key] = []
		for action_event in InputMap.action_get_events(action):
			keycodes.append((action_event as InputEventKey).physical_keycode)
		assert_eq(keycodes, [DEBUG_ACTIONS[action]] as Array[Key], str(action))


func test_the_orb_key_casts_an_orb_at_once_in_the_debug_build() -> void:
	var arena := build_arena_with_boss(_warlock_gameplay())
	assert_false(_attacks_of(arena).orbs.is_casting())

	arena.trigger_warlock_debug(WarlockBoss.DebugTrigger.ORB)
	run_frames(arena, 1, AIM)

	assert_true(
		_attacks_of(arena).orbs.is_casting() or _attacks_of(arena).orbs.get_orbs().size() > 0
	)


func test_the_wall_key_starts_the_wall_ignoring_cooldown_and_phase() -> void:
	var arena := build_arena_with_boss(_warlock_gameplay())
	assert_eq((arena.get_boss() as WarlockBoss).get_phase(), BossPhase.Phase.ONE)

	arena.trigger_warlock_debug(WarlockBoss.DebugTrigger.WALL)
	run_frames(arena, 1, AIM)

	assert_eq(_attacks_of(arena).wall.get_state(), SweepWallAbility.State.TELEGRAPH)


func test_the_beams_key_starts_the_beams_ignoring_cooldown_and_phase() -> void:
	var arena := build_arena_with_boss(_warlock_gameplay())

	arena.trigger_warlock_debug(WarlockBoss.DebugTrigger.BEAMS)
	run_frames(arena, 1, AIM)

	assert_eq(_attacks_of(arena).beams.get_state(), RotatingBeamsAbility.State.TELEPORT_OUT)


func test_the_enrage_key_starts_the_enrage_with_the_next_frame() -> void:
	var arena := build_arena_with_boss(_warlock_gameplay())
	var boss := arena.get_boss() as WarlockBoss
	assert_false(boss.get_state().is_enraged())

	arena.trigger_warlock_debug(WarlockBoss.DebugTrigger.ENRAGE)
	run_frames(arena, 1, AIM)

	assert_true(boss.get_state().is_enraged())
	assert_almost_eq(boss.get_hp_fraction(), 0.25, 0.0001)


func test_the_enrage_key_does_not_heal_a_boss_that_is_already_low() -> void:
	var arena := build_arena_with_boss(_warlock_gameplay())
	arena.get_boss().take_damage(90.0)

	arena.trigger_warlock_debug(WarlockBoss.DebugTrigger.ENRAGE)

	assert_almost_eq(arena.get_boss().get_hp_fraction(), 0.1, 0.0001)


func test_nothing_happens_in_a_release_build() -> void:
	var arena := build_arena_with_boss(_warlock_gameplay(), false)

	for trigger: WarlockBoss.DebugTrigger in WarlockBoss.DebugTrigger.values():
		arena.trigger_warlock_debug(trigger)
	run_frames(arena, 1, AIM)

	assert_eq(_attacks_of(arena).wall.get_state(), SweepWallAbility.State.IDLE)
	assert_eq(_attacks_of(arena).beams.get_state(), RotatingBeamsAbility.State.IDLE)
	assert_eq(_attacks_of(arena).orbs.get_orbs().size(), 0)
	assert_false(_attacks_of(arena).orbs.is_casting())
	assert_eq(arena.get_boss().get_hp_fraction(), 1.0)


func test_the_keys_work_through_the_input_events_of_the_arena() -> void:
	var arena := build_arena_with_boss(_warlock_gameplay())

	_press(arena, &"debug_warlock_wall")
	run_frames(arena, 1, AIM)

	assert_eq(_attacks_of(arena).wall.get_state(), SweepWallAbility.State.TELEGRAPH)


func test_a_forced_wall_does_not_start_while_the_beams_run() -> void:
	var arena := build_arena_with_boss(_warlock_gameplay())
	arena.trigger_warlock_debug(WarlockBoss.DebugTrigger.BEAMS)
	run_frames(arena, 1, AIM)

	arena.trigger_warlock_debug(WarlockBoss.DebugTrigger.WALL)
	run_frames(arena, 5, AIM)

	assert_eq(_attacks_of(arena).wall.get_state(), SweepWallAbility.State.IDLE)
	assert_true(_attacks_of(arena).beams.is_active())


func test_the_debug_build_has_four_buttons_at_the_bottom_right_that_trigger_the_attacks() -> void:
	var arena := build_arena_with_boss(_warlock_gameplay())
	var buttons := arena.find_children("*", "WarlockDebugButtons", true, false)

	assert_eq(buttons.size(), 1)
	var panel := buttons[0] as WarlockDebugButtons
	assert_eq(panel.get_child_count(), 4)
	assert_eq(panel.anchor_left, 1.0)
	assert_eq(panel.anchor_top, 1.0)
	for button in panel.get_children():
		assert_eq((button as Button).focus_mode, Control.FOCUS_NONE)

	((panel.get_child(1)) as Button).pressed.emit()
	run_frames(arena, 1, AIM)
	assert_eq(_attacks_of(arena).wall.get_state(), SweepWallAbility.State.TELEGRAPH)


func test_a_release_build_has_no_debug_buttons() -> void:
	var arena := build_arena_with_boss(_warlock_gameplay(), false)

	assert_eq(arena.find_children("*", "WarlockDebugButtons", true, false).size(), 0)
