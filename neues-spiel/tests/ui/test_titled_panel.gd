extends GutTest

# Portiert aus Panel.tsx (TheIdle), ohne TS-Test (die Referenz hat keinen dafür): ein Rahmen mit
# einer Überschrift (in Großbuchstaben, `text-transform: uppercase`), in den eine Szene ihren Inhalt
# hängt. Godot kennt keine "children"-Eigenschaft: Was eine Szene als Kind des Panels einsetzt,
# verschiebt das Panel in `_ready()` in seinen Inhaltsbereich (`get_content()`).

const TitledPanelScene = preload("res://src/ui/titled_panel.tscn")


func _build_panel(title: String, content_children: Array[Control] = []) -> TitledPanel:
	var panel := TitledPanelScene.instantiate() as TitledPanel
	panel.title = title
	for content_child in content_children:
		panel.add_child(content_child)
	add_child_autofree(panel)
	return panel


func _title_label(panel: TitledPanel) -> Label:
	return panel.get_node("%TitleLabel") as Label


func test_the_title_is_shown_in_capitals() -> void:
	var panel := _build_panel("Schmelze")

	assert_eq(_title_label(panel).text, "SCHMELZE")
	assert_true(_title_label(panel).visible)


func test_umlauts_are_capitalized_too() -> void:
	var panel := _build_panel("Fähigkeiten")

	assert_eq(_title_label(panel).text, "FÄHIGKEITEN")


func test_a_panel_without_a_title_shows_no_title_line() -> void:
	var panel := _build_panel("")

	assert_false(_title_label(panel).visible)


func test_changing_the_title_later_updates_the_label() -> void:
	var panel := _build_panel("Loot")

	panel.title = "Profil"

	assert_eq(_title_label(panel).text, "PROFIL")


func test_children_set_by_a_scene_move_into_the_content_area() -> void:
	var first_line := Label.new()
	var second_line := Label.new()
	var panel := _build_panel("Loot", [first_line, second_line] as Array[Control])

	assert_eq(first_line.get_parent(), panel.get_content())
	assert_eq(second_line.get_parent(), panel.get_content())
	assert_eq(panel.get_content().get_children(), [first_line, second_line] as Array[Node])


func test_the_title_stays_above_the_content() -> void:
	var content_line := Label.new()
	var panel := _build_panel("Loot", [content_line] as Array[Control])

	var body := panel.get_content().get_parent()
	assert_eq(body.get_child(0), _title_label(panel))
	assert_eq(body.get_child(1), panel.get_content())


func test_a_panel_without_children_has_an_empty_content_area() -> void:
	var panel := _build_panel("Loot")

	assert_eq(panel.get_content().get_child_count(), 0)


func test_a_long_title_wraps_instead_of_widening_the_panel() -> void:
	# Ein schmales Panel (das aktive Raster, 180 px breit) darf von seiner Überschrift ("Aktives
	# Raster (Werte zählen)") nicht breit gezogen werden: Die Überschrift bricht um.
	var panel := _build_panel("Aktives Raster (Werte zählen)")

	assert_ne(_title_label(panel).autowrap_mode, TextServer.AUTOWRAP_OFF)


func test_a_narrow_content_decides_the_width_not_the_title() -> void:
	var narrow_content := Control.new()
	narrow_content.custom_minimum_size = Vector2(180, 40)
	var panel := _build_panel("Aktives Raster (Werte zählen)", [narrow_content] as Array[Control])

	var minimum_width := panel.get_combined_minimum_size().x

	# Die Überschrift allein wäre rund 340 px breit; mit Umbruch bestimmt der Inhalt die Breite
	# (180 px plus der Rand des Panels).
	assert_lt(minimum_width, 260.0)
