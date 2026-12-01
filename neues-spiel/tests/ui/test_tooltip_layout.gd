extends GutTest

# Neu (Fehler 01.12.): Ein Tooltip mit umbrechendem Text (das "i" der Qualität in Schmiede und
# Juwelier) wurde bildschirmhoch, weil Godot das Popup misst, bevor die Zeilen ihre Breite haben.
# `TooltipLayout.settle` ordnet den Inhalt vorher in seiner eigenen Breite an; das `InfoButton`
# macht das für jede Box aus seiner `tooltip_factory`.

const LONG_TEXT: String = (
	"Ein langer Erklärtext, der im Tooltip umbrechen muss, weil er sonst viel breiter wäre als"
	+ " die Box, die ihn zeigt. Er hat genug Wörter für mehrere Zeilen."
)


## Eine Box wie die Qualitäts-Übersicht: eine feste breite Zeile und ein umbrechender Text.
func _box() -> Control:
	var panel := PanelContainer.new()
	var column := VBoxContainer.new()
	panel.add_child(column)
	var wide := Label.new()
	wide.text = "Eine feste Zeile, die die Breite der Box vorgibt."
	column.add_child(wide)
	var wrapped := Label.new()
	wrapped.text = LONG_TEXT
	wrapped.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(wrapped)
	return panel


## Misst das Popup wie Godots Tooltip.
func _popup_height(content: Control) -> float:
	var panel := PopupPanel.new()
	panel.wrap_controls = true
	panel.add_child(content)
	add_child_autofree(panel)
	var min_size := panel.get_contents_minimum_size()
	panel.popup(Rect2i(Vector2i.ZERO, Vector2i(min_size.ceil())))
	await wait_frames(2)
	var height := float(panel.size.y)
	panel.hide()
	return height


func test_an_info_button_tooltip_is_only_as_high_as_its_text() -> void:
	var button := InfoButton.new()
	button.tooltip_factory = _box
	add_child_autofree(button)

	var tooltip := button._make_custom_tooltip("") as Control
	var height := await _popup_height(tooltip)

	assert_lt(height, 300.0)


func test_settle_keeps_the_width_of_the_box() -> void:
	var box := _box()
	add_child_autofree(box)
	var width := box.get_combined_minimum_size().x

	TooltipLayout.settle(box)

	assert_eq(box.size.x, width)
	assert_lt(box.get_combined_minimum_size().y, 300.0)
