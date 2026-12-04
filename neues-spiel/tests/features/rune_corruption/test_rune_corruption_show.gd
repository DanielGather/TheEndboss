extends GutTest

# Neu (PRD Barriere/Schwarzglut/Verderben 6.7, Etappe 9): Die Bühne spielt das Verderben als
# Schauspiel in vier Abschnitten (Glut fließt, Risse, Pulsieren, Ende je Ausgang) und zeigt danach
# das Ergebnis: das neue Stück mit Rahmen und Zeichen seines Bonus, nach dem Zerbrechen nichts. Ein
# Klick oder `skip` springt ans Ende, „Animationen reduzieren“ zeigt sofort das Ergebnis. Die Zeit
# läuft in den Tests von Hand (`advance`).
#
# Erwartete Zeiten aus der Config: Glut 0,6 s, Risse 0,55 s, Pulsieren 0,35 s, Ende 0,6 s.

const CONFIG_PATH: String = "res://src/config/runes/corruption/rune_corruption_ui_config.tres"
const GAME_CONTENT_PATH: String = "res://src/config/game_content.tres"

var _content: GameContent
var _settings_before: UiSettings


func before_all() -> void:
	_content = load(GAME_CONTENT_PATH) as GameContent


func before_each() -> void:
	_settings_before = InterfaceService.get_settings()
	InterfaceService.apply_settings(_settings_before.with_reduce_motion(false))


func after_each() -> void:
	InterfaceService.apply_settings(_settings_before)


func _show() -> RuneCorruptionShow:
	var show := RuneCorruptionShow.new()
	show.ui_config = load(CONFIG_PATH) as RuneCorruptionUiConfig
	show.size = Vector2(300.0, 200.0)
	add_child_autofree(show)
	return show


func _rune(level: int) -> RuneItemDef:
	return _content.runes.get_item(RuneItemDef.support_item_id(&"pierce", level))


func _piece(rune_id: StringName, level: int) -> CorruptedRuneItemDef:
	return _content.runes.get_corrupted_item(CorruptedRuneItemDef.item_id_for(rune_id, level))


func test_the_show_runs_through_its_phases_and_ends_with_the_piece() -> void:
	var show := _show()
	var bonus := _content.runes.corruption.get_bonus(&"unleashed")
	var rolled := RuneCorruptionRoll.create(RuneCorruption.Result.BONUS, &"pierce", 2, bonus.id)
	watch_signals(show)

	show.play(_rune(2), rolled, _piece(&"pierce", 2), bonus)

	assert_true(show.is_running())
	assert_eq(show.get_phase(), RuneCorruptionShow.Phase.INFLOW)
	show.advance(0.7)
	assert_eq(show.get_phase(), RuneCorruptionShow.Phase.CRACK)
	show.advance(0.55)
	assert_eq(show.get_phase(), RuneCorruptionShow.Phase.PULSE)
	show.advance(0.3)
	assert_eq(show.get_phase(), RuneCorruptionShow.Phase.FINALE)
	assert_eq(show.get_shown_item(), _rune(2), "bis zum Ende die alte Rune")
	assert_signal_not_emitted(show, "finished")
	show.advance(0.6)

	assert_false(show.is_running())
	assert_signal_emitted(show, "finished")
	assert_eq(show.get_shown_item(), _piece(&"pierce", 2))


func test_the_finished_piece_wears_its_frame_and_bonus_sign() -> void:
	var show := _show()
	var bonus := _content.runes.corruption.get_bonus(&"glass_core")
	var rolled := RuneCorruptionRoll.create(RuneCorruption.Result.BONUS, &"pierce", 2, bonus.id)

	show.play(_rune(2), rolled, _piece(&"pierce", 2), bonus)
	show.skip()

	var marks := show.find_children("*", "CorruptedRuneMark", true, false)
	var visible_marks := marks.filter(func(mark: Node) -> bool: return (mark as Control).visible)
	assert_eq(visible_marks.size(), 1)
	assert_eq((visible_marks[0] as CorruptedRuneMark).get_bonus(), bonus)


func test_overload_makes_the_level_jump() -> void:
	var show := _show()
	var rolled := RuneCorruptionRoll.create(RuneCorruption.Result.OVERLOAD, &"pierce", 4)

	show.play(_rune(3), rolled, _piece(&"pierce", 4), null)
	assert_eq(show.get_level_text(), "Stufe 3")
	show.advance(0.6 + 0.55 + 0.35 + 0.35)

	assert_eq(show.get_level_text(), "Stufe 4", "die Zahl springt in der Mitte des Endes")


func test_a_shattered_rune_leaves_nothing() -> void:
	var show := _show()
	var rolled := RuneCorruptionRoll.create(RuneCorruption.Result.SHATTER, &"pierce", 2)

	show.play(_rune(2), rolled, null, null)
	show.skip()

	assert_null(show.get_shown_item())
	assert_eq(show.get_level_text(), "")


func test_a_transformed_rune_shows_the_new_rune() -> void:
	var show := _show()
	var rolled := RuneCorruptionRoll.create(RuneCorruption.Result.TRANSFORM, &"heavy_ember", 2)

	show.play(_rune(2), rolled, _piece(&"heavy_ember", 2), null)
	show.skip()

	assert_eq(show.get_shown_item(), _piece(&"heavy_ember", 2))


func test_a_click_skips_to_the_result() -> void:
	var show := _show()
	var rolled := RuneCorruptionRoll.create(RuneCorruption.Result.NOTHING, &"pierce", 1)
	show.play(_rune(1), rolled, _piece(&"pierce", 1), null)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true

	show._gui_input(click)

	assert_false(show.is_running())
	assert_eq(show.get_shown_item(), _piece(&"pierce", 1))


func test_reduced_motion_shows_the_result_at_once() -> void:
	InterfaceService.apply_settings(_settings_before.with_reduce_motion(true))
	var show := _show()
	var rolled := RuneCorruptionRoll.create(RuneCorruption.Result.NOTHING, &"pierce", 1)
	watch_signals(show)

	show.play(_rune(1), rolled, _piece(&"pierce", 1), null)

	assert_false(show.is_running())
	assert_signal_emitted(show, "finished")
	assert_eq(show.get_shown_item(), _piece(&"pierce", 1))


func test_the_show_runs_in_real_time_and_ends_by_itself() -> void:
	var show := _show()
	var rolled := RuneCorruptionRoll.create(RuneCorruption.Result.NOTHING, &"pierce", 1)
	show.play(_rune(1), rolled, _piece(&"pierce", 1), null)

	var waited := 0
	while show.is_running() and waited < 400:
		await wait_frames(1)
		waited += 1

	assert_false(show.is_running(), "nach rund 2 s von selbst zu Ende")
