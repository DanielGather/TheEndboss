extends ArenaCombatTestCase

# Neu, ohne Vorbild in TheIdle (PRD Boss3_Seelenhirte, Abschnitt 13): die Debug-Tasten und die
# Debug-Zeile des Seelenhirten. Die Tasten sind Actions der InputMap (Regel 3) und wirken nur im
# Debug-Build und im laufenden Kampf gegen ihn. Statt F1 bis F8 (F5 bis F8 steuern im Godot-Editor
# das laufende Spiel, wie beim Warlock) liegen sie auf U Opferseele, I Knochengefängnis, O
# Schildträger, P Seelenflut, J nächste Seelenernte, K Phase 3, L Berserker, G Spieler unverwundbar
# an/aus. Unten rechts stehen dieselben acht als Knöpfe. Die Debug-Zeile erscheint mit dem Overlay.

const SOUL_SHEPHERD_ARENA_PATH: String = "res://src/features/boss_arena/soul_shepherd_arena.tscn"
const AIM: Vector2 = Vector2(100.0, 902.0)
const DEBUG_ACTIONS: Dictionary[StringName, Key] = {
	&"debug_shepherd_soul": KEY_U,
	&"debug_shepherd_cage": KEY_I,
	&"debug_shepherd_bearer": KEY_O,
	&"debug_shepherd_flood": KEY_P,
	&"debug_shepherd_harvest": KEY_J,
	&"debug_shepherd_phase_three": KEY_K,
	&"debug_shepherd_berserk": KEY_L,
	&"debug_invulnerable": KEY_G,
}


func _build(is_debug_build: bool = true) -> BossArena:
	fake_cursor = FakeCursorAdapter.new()
	var arena := (load(SOUL_SHEPHERD_ARENA_PATH) as PackedScene).instantiate() as BossArena
	arena.is_debug_build = is_debug_build
	arena.boss_rng = seeded(1)
	(arena.get_node("%AimCursor") as AimCursor).cursor_adapter = fake_cursor
	add_child_autofree(arena)
	return arena


## Frames zu 100 ms.
func _frames(arena: BossArena, count: int) -> void:
	for frame in count:
		arena.run_frame_with_aim(0.1, AIM)


func _state_of(arena: BossArena) -> SoulShepherdState:
	return (arena.get_boss() as SoulShepherdBoss).get_state()


func _controls_of(arena: BossArena) -> Array[Node]:
	return arena.find_children("*", "SoulShepherdDebugControls", true, false)


func _press(controls: Node, action: StringName) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	controls._unhandled_input(event)


func test_the_debug_actions_exist_with_their_keys() -> void:
	for action in DEBUG_ACTIONS:
		assert_true(InputMap.has_action(action), "Action %s fehlt in project.godot" % action)
		var keycodes: Array[Key] = []
		for action_event in InputMap.action_get_events(action):
			keycodes.append((action_event as InputEventKey).physical_keycode)
		assert_eq(keycodes, [DEBUG_ACTIONS[action]] as Array[Key], str(action))


func test_the_debug_build_has_eight_buttons_at_the_bottom_right() -> void:
	var arena := _build()

	var controls := _controls_of(arena)

	assert_eq(controls.size(), 1)
	var panel := controls[0] as SoulShepherdDebugControls
	assert_eq(panel.get_child_count(), 8)
	assert_eq(panel.anchor_left, 1.0)
	assert_eq(panel.anchor_top, 1.0)
	for button in panel.get_children():
		assert_eq((button as Button).focus_mode, Control.FOCUS_NONE)


func test_a_release_build_has_no_debug_controls() -> void:
	var arena := _build(false)

	assert_eq(_controls_of(arena).size(), 0)
	arena.trigger_soul_shepherd_debug(SoulShepherdBoss.DebugTrigger.SOUL)
	_frames(arena, 1)
	assert_false(_state_of(arena).get_souls().has_soul())


func test_the_soul_key_opens_a_portal_at_once() -> void:
	var arena := _build()

	_press(_controls_of(arena)[0], &"debug_shepherd_soul")
	_frames(arena, 1)

	assert_true(_state_of(arena).get_souls().has_soul())


func test_the_cage_and_flood_buttons_work_in_phase_one() -> void:
	var arena := _build()
	var panel := _controls_of(arena)[0] as SoulShepherdDebugControls

	(panel.get_child(1) as Button).pressed.emit()
	_frames(arena, 1)
	assert_not_null(_state_of(arena).get_bone_cage().get_cage())

	(panel.get_child(3) as Button).pressed.emit()
	_frames(arena, 35)
	assert_eq(_state_of(arena).get_soul_flood().get_state(), SweepWallAbility.State.TELEGRAPH)


func test_the_bearer_harvest_phase_and_berserk_keys() -> void:
	var arena := _build()
	var controls := _controls_of(arena)[0]

	_press(controls, &"debug_shepherd_bearer")
	_frames(arena, 1)
	assert_eq(_state_of(arena).get_shield_bearers().get_bearers().size(), 1)
	_press(controls, &"debug_shepherd_harvest")
	_frames(arena, 1)
	assert_eq(_state_of(arena).get_stance(), SoulShepherdState.Stance.HARVESTING)
	_press(controls, &"debug_shepherd_phase_three")
	_frames(arena, 1)
	assert_eq(_state_of(arena).get_phase(), BossPhase.Phase.THREE)
	_press(controls, &"debug_shepherd_berserk")
	_frames(arena, 1)
	assert_eq(_state_of(arena).get_stance(), SoulShepherdState.Stance.BERSERK)


func test_the_invulnerable_key_keeps_the_player_alive_and_toggles_back() -> void:
	var arena := _build()
	var controls := _controls_of(arena)[0]
	_press(controls, &"debug_invulnerable")
	assert_true(arena.player_debug_invulnerable)

	_press(controls, &"debug_shepherd_berserk")
	_frames(arena, 85)
	assert_eq(arena.get_player_vitals().hp, 100.0, "der tödliche Zauber schadet nicht")
	_press(controls, &"debug_invulnerable")

	assert_false(arena.player_debug_invulnerable)


func test_the_debug_line_shows_phase_stance_hunger_timers_and_factors() -> void:
	var arena := _build()
	arena.toggle_debug()
	_frames(arena, 10)

	var line := arena.get_boss().get_node("%DebugLine") as Label

	assert_true(line.is_visible_in_tree())
	# Käfig und Schildträger kommen seit dem 19.11.2026 schon in Phase 1 (nach 8 s und 5 s).
	assert_eq(
		line.text,
		(
			"Phase 1 · Kampf · Hunger 0 · Seele 11 s · Käfig 7 s · Schildträger 4 s · Flut – ·"
			+ " Berserker 479 s · Ziele ×1 · Schaden ×1 · Heilung 50 %"
		)
	)
