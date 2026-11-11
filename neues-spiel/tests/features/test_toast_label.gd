extends GutTest

# Neu (PRD Inventar 3.5): die Kurzmeldung unten in der Mitte. Dauer und Ausblenden stehen in der
# `InventoryGridUiConfig` (1,8 s und 0,3 s).

const ToastScene = preload("res://src/features/inventory_window/toast_label.tscn")


func _build_toast() -> ToastLabel:
	return add_child_autofree(ToastScene.instantiate()) as ToastLabel


func test_it_is_hidden_at_first() -> void:
	var toast := _build_toast()

	assert_false(toast.visible)
	assert_eq(toast.get_message(), "")


func test_a_message_is_shown() -> void:
	var toast := _build_toast()

	toast.show_message("→ Erzbeutel")

	assert_true(toast.visible)
	assert_eq(toast.get_message(), "→ Erzbeutel")


func test_a_new_message_replaces_the_old_one() -> void:
	var toast := _build_toast()
	toast.show_message("Lager voll!")

	toast.show_message("16 Barren geschmolzen")

	assert_eq(toast.get_message(), "16 Barren geschmolzen")


func test_an_empty_message_shows_nothing() -> void:
	var toast := _build_toast()

	toast.show_message("")

	assert_false(toast.visible)


func test_the_message_fades_out_after_its_duration() -> void:
	var toast := _build_toast()
	toast.show_message("Lager voll!")

	await wait_seconds(toast.ui_config.toast_duration_s + toast.ui_config.toast_fade_s + 0.3)

	assert_false(toast.visible)


func test_it_does_not_take_mouse_clicks() -> void:
	assert_eq(_build_toast().mouse_filter, Control.MOUSE_FILTER_IGNORE)
