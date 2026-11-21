extends GutTest

# Neu, ohne TS-Vorlage (PRD UI-Überarbeitung 4, Etappe 8): `CountUpLabel` zeigt eine Zahl, die bei
# einer Änderung vom alten Wert zum neuen hochzählt (`UiMotion.count_up`, Dauer aus der
# `UiMotionConfig`). Das erste Zeigen und ein unsichtbares Label springen sofort; mit „Animationen
# reduzieren“ auch. Ganze Zielwerte zählen in ganzen Schritten. `replay_from_zero` zählt beim
# Öffnen einer Seite von 0 bis zum Wert.

var _label: CountUpLabel


func before_each() -> void:
	InterfaceService.setup(InterfaceService.interface_config)
	_label = CountUpLabel.new()
	add_child_autofree(_label)


func after_each() -> void:
	InterfaceService.setup(InterfaceService.interface_config)


func _format(value: float) -> String:
	return "%.2f" % value


func _wait_for_the_count() -> void:
	await wait_seconds(InterfaceService.get_motion().count_up_duration_s + 0.1)


func test_the_first_value_shows_at_once() -> void:
	_label.show_value(42.0, _format)

	assert_eq(_label.text, "42.00")
	assert_eq(_label.get_value(), 42.0)


func test_a_change_counts_from_the_old_value_to_the_new() -> void:
	_label.show_value(10.0, _format)

	_label.show_value(20.0, _format)

	assert_eq(_label.text, "10.00", "beginnt beim alten Wert")
	await _wait_for_the_count()
	assert_eq(_label.text, "20.00")


func test_whole_targets_count_in_whole_steps() -> void:
	_label.show_value(0.0, _format)
	_label.show_value(100.0, _format)

	await wait_seconds(InterfaceService.get_motion().count_up_duration_s / 2.0)

	assert_string_ends_with(_label.text, ".00")
	assert_ne(_label.text, "0.00")


func test_with_reduced_motion_the_new_value_shows_at_once() -> void:
	InterfaceService.apply_settings(InterfaceService.get_settings().with_reduce_motion(true))
	_label.show_value(10.0, _format)

	_label.show_value(20.0, _format)

	assert_eq(_label.text, "20.00")


func test_a_hidden_label_shows_the_new_value_at_once() -> void:
	_label.show_value(10.0, _format)
	_label.visible = false

	_label.show_value(20.0, _format)

	assert_eq(_label.text, "20.00")


func test_replaying_counts_up_from_zero() -> void:
	_label.show_value(30.0, _format)

	_label.replay_from_zero()

	assert_eq(_label.text, "0.00")
	await _wait_for_the_count()
	assert_eq(_label.text, "30.00")
