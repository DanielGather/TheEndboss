extends ArenaCombatTestCase

# Neu (PRD Damage-Meter A5, Etappe 5): Das Live-Meter steht im Boss-Kampf und im Dungeon auf der
# Ebene des HUD und zeigt das Zählwerk des laufenden Kampfes. Im Boss-Kampf wird `fire` abgefragt
# (`Input.is_action_pressed`), nicht als Ereignis: Ein Klick, der auf dem Meter beginnt (Ziehen,
# Schließen), darf trotzdem nicht feuern. Die Ereignisse laufen hier durch den echten Viewport.

const DungeonWorldScene = preload("res://src/features/dungeon/dungeon_world.tscn")


func before_each() -> void:
	super.before_each()
	InterfaceService.setup(InterfaceService.interface_config)


func after_each() -> void:
	Input.action_release(&"fire")
	InterfaceService.setup(InterfaceService.interface_config)
	super.after_each()


func _panel_of(node: Node) -> DamageMeterPanel:
	return node.get_node("%DamageMeterPanel") as DamageMeterPanel


func _push_button(at: Vector2, is_pressed: bool) -> void:
	var button := InputEventMouseButton.new()
	button.button_index = MOUSE_BUTTON_LEFT
	button.pressed = is_pressed
	button.position = at
	button.global_position = at
	get_viewport().push_input(button, true)


func test_the_boss_fight_shows_the_meter_of_its_encounter() -> void:
	var arena := build_arena()

	var panel := _panel_of(arena)

	assert_true(panel.visible)
	assert_eq(panel.get_tally(), arena.get_encounter().damage_meter)


func test_a_click_on_the_meter_does_not_fire_in_the_boss_fight() -> void:
	var arena := build_arena()
	var panel := _panel_of(arena)
	await wait_process_frames(2)
	Input.action_press(&"fire")

	_push_button(panel.get_global_rect().get_center(), true)
	arena.run_frame_with_aim(FRAME_S, Vector2(640.0, 480.0))

	assert_true(weapon_of(arena).get_projectiles().is_empty(), "kein Schuss")
	_push_button(panel.get_global_rect().get_center(), false)


func test_a_click_beside_the_meter_still_fires() -> void:
	var arena := build_arena()
	var panel := _panel_of(arena)
	await wait_process_frames(2)
	Input.action_press(&"fire")

	_push_button(Vector2(10.0, panel.get_global_rect().end.y + 200.0), true)
	arena.run_frame_with_aim(FRAME_S, Vector2(640.0, 480.0))

	assert_eq(weapon_of(arena).get_projectiles().size(), 1)


func test_the_dungeon_shows_the_meter_only_while_the_run_runs() -> void:
	start_game_with(SaveData.create_new(game_content))
	var world := DungeonWorldScene.instantiate() as DungeonWorld
	world.is_debug_build = false
	add_child_autofree(world)
	world.set_process(false)
	var panel := _panel_of(world)
	assert_false(panel.visible, "vor dem Start")

	world.start_run()

	assert_true(panel.visible)
	assert_eq(panel.get_tally(), world.get_run().damage_meter)
