extends GutTest

# Neu, ohne TS-Vorlage: die Anzeige des Übungsziels in der Arena (Debug-Hilfe der Phase 7b): ein
# Feld mit den Textzeilen aus `PracticeReport`. Sie ist ein Baustein: Sie kennt weder `GameState`
# noch die Arena, sie zeigt, was ihr `show_report` übergibt. Sie fängt keine Mausklicks ab (der
# Schuss läge sonst unter dem Feld).

const PracticeReadoutScene = preload("res://src/features/boss_arena/practice_readout.tscn")

var _readout: PracticeReadout


func before_each() -> void:
	_readout = add_child_autofree(PracticeReadoutScene.instantiate()) as PracticeReadout


func _label() -> Label:
	return _readout.get_node("%Report") as Label


func test_it_shows_the_lines_one_under_the_other() -> void:
	_readout.show_report(["Erste", "Zweite", "Dritte"] as Array[String])

	assert_eq(_label().text, "Erste\nZweite\nDritte")


func test_a_new_report_replaces_the_old_one() -> void:
	_readout.show_report(["Alt"] as Array[String])

	_readout.show_report(["Neu"] as Array[String])

	assert_eq(_label().text, "Neu")


func test_an_empty_report_shows_nothing() -> void:
	_readout.show_report(["Alt"] as Array[String])

	_readout.show_report([] as Array[String])

	assert_eq(_label().text, "")


func test_a_report_given_before_the_scene_is_in_the_tree_shows_up_after_it() -> void:
	var early := PracticeReadoutScene.instantiate() as PracticeReadout
	early.show_report(["Früh"] as Array[String])
	add_child_autofree(early)

	assert_eq((early.get_node("%Report") as Label).text, "Früh")


func test_the_field_does_not_catch_mouse_clicks() -> void:
	var panel := _readout.get_node("%Panel") as Control
	var margin := _readout.get_node("%Margin") as Control

	assert_eq(panel.mouse_filter, Control.MOUSE_FILTER_IGNORE)
	assert_eq(margin.mouse_filter, Control.MOUSE_FILTER_IGNORE)
	assert_eq(_label().mouse_filter, Control.MOUSE_FILTER_IGNORE)


func test_the_field_lies_above_the_arena_in_its_own_layer() -> void:
	# Eine eigene Ebene: Die Kamera der Arena zoomt sie nicht mit.
	assert_true(_readout is CanvasLayer)
	assert_gt(_readout.layer, 0)
