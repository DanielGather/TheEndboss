extends ArenaEncounterTestCase

# Neu, ohne Vorbild in TheIdle: Unten im Kampf zeigt die Fähigkeitenleiste Feuerball und Blink mit
# ihrer Abklingzeit (aus der Fähigkeit selbst, Regel 9) und vier freie Plätze für später. Sie liegt
# in der HUD-Ebene (die Kamera zoomt sie nicht), fängt keine Klicks und verschwindet mit der
# Entscheidung des Kampfes. Einen Hinweistext mit den Tasten gibt es nicht mehr (die Leiste nennt
# sie). Der Baustein selbst: tests/ui/test_ability_bar.gd.


func _bar_of(arena: BossArena) -> AbilityBar:
	return arena.get_node("%AbilityBar") as AbilityBar


func _overlay_of(arena: BossArena, ability: AbilityBarSlotDef.Ability) -> ColorRect:
	return _bar_of(arena).find_slot(ability).get_node("%CooldownOverlay") as ColorRect


func test_the_bar_shows_fireball_and_blink_ready_at_the_start() -> void:
	var arena := build_arena_with_boss()

	assert_true(_bar_of(arena).is_visible_in_tree())
	assert_not_null(_bar_of(arena).find_slot(AbilityBarSlotDef.Ability.START_SPELL))
	assert_not_null(_bar_of(arena).find_slot(AbilityBarSlotDef.Ability.BLINK))
	assert_false(_overlay_of(arena, AbilityBarSlotDef.Ability.START_SPELL).visible)
	assert_false(_overlay_of(arena, AbilityBarSlotDef.Ability.BLINK).visible)


func test_a_thrown_fireball_covers_its_slot_until_it_is_ready_again() -> void:
	var arena := build_arena_with_boss()
	Input.action_press(&"fire")
	run_frames(arena, 1, AIM)
	Input.action_release(&"fire")

	assert_true(
		_overlay_of(arena, AbilityBarSlotDef.Ability.START_SPELL).visible, "gerade geworfen"
	)
	assert_false(_overlay_of(arena, AbilityBarSlotDef.Ability.BLINK).visible)

	# Basis-Abklingzeit 0,5 s: nach 40 Frames zu 16 ms (640 ms) wieder bereit.
	run_frames(arena, 40, AIM)
	assert_false(_overlay_of(arena, AbilityBarSlotDef.Ability.START_SPELL).visible, "wieder bereit")


func test_a_blink_shows_its_cooldown_with_the_remaining_seconds() -> void:
	var arena := build_arena_with_boss()
	Input.action_press(&"move_right")
	arena.try_blink()
	Input.action_release(&"move_right")

	run_frames(arena, 1, AIM)

	var blink_slot := _bar_of(arena).find_slot(AbilityBarSlotDef.Ability.BLINK)
	assert_true(_overlay_of(arena, AbilityBarSlotDef.Ability.BLINK).visible)
	# 5 s Basis, ein Frame vergangen: aufgerundet "5".
	assert_eq((blink_slot.get_node("%CooldownLabel") as Label).text, "5")


func test_the_bar_disappears_with_the_decision() -> void:
	var arena := build_arena_with_boss()
	kill_the_player(arena)

	run_frames(arena, 1, AIM)

	assert_false(_bar_of(arena).visible)


func test_the_bar_lies_in_the_hud_layer_and_does_not_catch_clicks() -> void:
	var arena := build_arena_with_boss()

	var layer := _bar_of(arena).find_parent("HudLayer") as CanvasLayer

	assert_not_null(layer)
	assert_eq(_bar_of(arena).mouse_filter, Control.MOUSE_FILTER_IGNORE)
	assert_eq((_bar_of(arena).get_parent() as Control).mouse_filter, Control.MOUSE_FILTER_IGNORE)


func test_there_is_no_hint_text_below_the_bar() -> void:
	var arena := build_arena_with_boss()

	assert_null(arena.get_node_or_null("%HintLabel"))
	assert_eq(_bar_of(arena).get_parent().get_child_count(), 1, "nur die Leiste unten")


func test_there_is_no_button_on_the_screen_to_throw_a_fireball() -> void:
	# Beschluss 13: Der Knopf `throwFireball()` der Referenz entfällt. Die einzigen Knöpfe der Arena
	# gehören dem Ergebnis-Bildschirm, dem Pausenmenü, dem Regeln-Fenster, den Debug-Knöpfen und dem
	# Schließen-Knopf des Damage-Meters (PRD Damage-Meter A5).
	var arena := build_arena_with_boss()
	var result_screen := result_screen_of(arena)
	var pause_menu := arena.get_node("%PauseMenu") as PauseMenu
	var rules_window := arena.get_node("%InfoPopup") as DungeonInfoPopup
	var damage_meter := arena.get_node("%DamageMeterPanel") as DamageMeterPanel

	var buttons_outside_the_result := 0
	for button in arena.find_children("*", "Button", true, false):
		var is_in_a_window := (
			button.get_parent() is WarlockDebugButtons
			or result_screen.is_ancestor_of(button)
			or pause_menu.is_ancestor_of(button)
			or rules_window.is_ancestor_of(button)
			or damage_meter.is_ancestor_of(button)
		)
		if not is_in_a_window:
			buttons_outside_the_result += 1

	assert_eq(buttons_outside_the_result, 0)
