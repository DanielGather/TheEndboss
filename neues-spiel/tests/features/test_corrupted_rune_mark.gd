extends GutTest

# Neu (PRD Barriere/Schwarzglut/Verderben 6.7, Etappe 9): Eine verderbte Rune trägt im Stab und in
# den Listen ihren Rahmen mit glimmenden Rissen und das Zeichen ihres Bonus (`CorruptedRuneMark`
# über dem Bild); eine gewöhnliche Rune nicht. Der Rahmen nimmt keine Maus an.

const GAME_CONTENT_PATH: String = "res://src/config/game_content.tres"

var _content: GameContent


func before_all() -> void:
	_content = load(GAME_CONTENT_PATH) as GameContent


func _piece() -> CorruptedRuneItemDef:
	return _content.runes.get_corrupted_item(CorruptedRuneItemDef.item_id_for(&"pierce", 3))


func _bonus(bonus_id: StringName) -> CorruptionBonusDef:
	return _content.runes.corruption.get_bonus(bonus_id)


func test_a_rune_icon_of_a_piece_shows_the_mark_with_the_bonus() -> void:
	var icon := RuneIcon.new()
	add_child_autofree(icon)

	icon.show_rune(_piece(), 40.0, _bonus(&"afterburner"))

	assert_not_null(icon.get_mark())
	assert_eq(icon.get_mark().get_bonus(), _bonus(&"afterburner"))
	assert_eq(icon.get_mark().size, Vector2(40.0, 40.0))
	assert_eq(icon.get_mark().mouse_filter, Control.MOUSE_FILTER_IGNORE)


func test_the_mark_goes_away_when_the_icon_shows_a_plain_rune() -> void:
	var icon := RuneIcon.new()
	add_child_autofree(icon)
	icon.show_rune(_piece(), 40.0, null)
	assert_not_null(icon.get_mark(), "auch ohne Bonus der Rahmen")

	icon.show_rune(_content.runes.get_item(RuneItemDef.support_item_id(&"pierce", 3)), 40.0)

	assert_null(icon.get_mark())


func test_a_rune_slot_passes_the_bonus_to_its_icon() -> void:
	var slot := RuneSlotButton.new()
	slot.custom_minimum_size = Vector2(64.0, 64.0)
	add_child_autofree(slot)

	slot.show_rune(_piece(), true, 0.4, _bonus(&"loner"))

	var icons := slot.find_children("*", "RuneIcon", true, false)
	assert_eq(icons.size(), 1)
	assert_eq((icons[0] as RuneIcon).get_mark().get_bonus(), _bonus(&"loner"))


func test_a_list_row_passes_the_bonus_to_its_icon() -> void:
	var row := RuneListRow.new()
	add_child_autofree(row)

	row.show_rune(_piece(), "Verderbte Rune", 52.0, _bonus(&"gold_vein"))

	var icons := row.find_children("*", "RuneIcon", true, false)
	assert_eq((icons[0] as RuneIcon).get_mark().get_bonus(), _bonus(&"gold_vein"))


func test_the_cracks_glimmer_unless_motion_is_reduced() -> void:
	var settings_before := InterfaceService.get_settings()
	InterfaceService.apply_settings(settings_before.with_reduce_motion(false))
	var glimmering := CorruptedRuneMark.create_cracks_material(Color.RED, 0.5, true)
	InterfaceService.apply_settings(settings_before.with_reduce_motion(true))
	var still := CorruptedRuneMark.create_cracks_material(Color.RED, 0.5, true)
	InterfaceService.apply_settings(settings_before)

	assert_gt(float(glimmering.get_shader_parameter(&"glimmer_cycle_s")), 0.0)
	assert_eq(float(still.get_shader_parameter(&"glimmer_cycle_s")), 0.0)
