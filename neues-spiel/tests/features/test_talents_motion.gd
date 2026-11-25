extends UiStateTestCase

# Neu (PRD UI-Überarbeitung 5.5, Etappe 9): Die Knoten der Glyphe heben sich bei Hover und Fokus
# leicht an (`UiMotion.hover`), ein gewählter Knoten leuchtet kurz auf (`UiMotion.flash`). Echter
# Feuerball-Baum: Rang 1 ab 200 Kills.

const TalentsScreenScene = preload("res://src/features/talents/talents_screen.tscn")
const FIREBALL: StringName = &"fireball"


func _with_fireball(kills: int) -> SaveData:
	var mastery: Dictionary[StringName, AbilityMasteryProgress] = {
		FIREBALL: AbilityMasteryProgress.create(FIREBALL, kills, [] as Array[int])
	}
	return SaveData.create_new(game_content).with_ability_mastery(mastery)


func _buttons(screen: TalentsScreen) -> Array[MasteryNodeButton]:
	return (screen.get_node("%Glyph") as MasteryGlyph).get_buttons()


func _motion() -> UiMotionConfig:
	return InterfaceService.get_motion()


func test_hovering_a_node_lifts_it_and_leaving_drops_it() -> void:
	start_game_with(_with_fireball(200))
	var screen := add_child_autofree(TalentsScreenScene.instantiate()) as TalentsScreen
	var button := _buttons(screen)[1]

	button.mouse_entered.emit()
	await wait_seconds(_motion().tile_hover_duration_s + 0.1)
	assert_almost_eq(button.scale.x, _motion().tile_hover_scale, 0.001)

	button.mouse_exited.emit()
	await wait_seconds(_motion().tile_hover_duration_s + 0.1)
	assert_almost_eq(button.scale.x, 1.0, 0.001)


func test_choosing_a_node_lights_it_up() -> void:
	start_game_with(_with_fireball(200))
	var screen := add_child_autofree(TalentsScreenScene.instantiate()) as TalentsScreen
	_buttons(screen)[1].pressed.emit()

	(screen.get_node("%ConfirmButton") as Button).pressed.emit()

	assert_gt(_buttons(screen)[1].self_modulate.r, 1.0)
	assert_eq(_buttons(screen)[0].self_modulate, Color.WHITE, "nur der gewählte")
