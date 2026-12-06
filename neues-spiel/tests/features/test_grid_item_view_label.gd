extends GridItemViewTestCase

# Neu (PRD Inventar 3.1, Phase A): Das Item im Raster zeigt seinen Schriftzug statt des Symbols,
# mit der Farbe des Items. Items mit höchstens zwei Feldern zeigen den Kurznamen (falls es einen
# gibt), größere den vollen Namen. Ohne das Flag `inventory_labels` bleibt alles wie vorher.
# Erwartete Werte von Hand aus den Configs: warlock_ring "X" (1 Feld, short_name "Ring", Name
# "Warlock-Ring"), bag_essence "XX" (2 Felder, short_name "Essenzen", Name "Essenz-Tasche"),
# gear_neck "X","X" (2 Felder, kein Kurzname, "Amulett"), gear_shoulders "XXX" (3 Felder, kein
# Kurzname, "Schulterplatten"), gear_head Farbe Color(0.5, 0.53, 0.6).


## Ein Item ohne Bild: Seit den Formbildern (PRD Stäbe/Runen/Passivbaum 8) hat Ausrüstung ein Bild
## und zeigt es auch mit dem Flag. Hier ohne die Formbilder, damit die Regeln des Schriftzugs
## (für Rahmen, Taschen, Stationen) weiter an denselben Items geprüft werden.
func _label_view(item_id: String) -> GridItemView:
	var view := add_child_autofree(ViewScene.instantiate()) as GridItemView
	var icon := view.get_node("%Icon") as ItemIcon
	icon.config = icon.config.duplicate() as ItemIconConfig
	icon.config.equipment_art = null
	view.show_label = true
	view.show_entry(
		GridItemEntry.create("inst-1", item_id, 0, 0, 0),
		GridLayouts.GridName.STORAGE,
		game_content.get_item(item_id),
		StatBlock.new(),
		0
	)
	return view


func _name_label(view: GridItemView) -> Label:
	return view.get_node("%NameLabel") as Label


func test_a_one_cell_item_shows_its_short_name() -> void:
	var view := _label_view("warlock_ring")

	assert_eq(view.get_label_text(), "Ring")
	assert_eq(_name_label(view).text, "Ring")
	assert_true(_name_label(view).visible)


func test_a_two_cell_item_shows_its_short_name() -> void:
	assert_eq(_label_view("bag_essence").get_label_text(), "Essenzen")


func test_a_small_item_without_a_short_name_shows_its_full_name() -> void:
	assert_eq(_label_view("gear_neck").get_label_text(), "Amulett")


func test_a_larger_item_shows_its_full_name() -> void:
	assert_eq(_label_view("gear_shoulders").get_label_text(), "Schulterplatten")


func test_the_label_fills_the_item_and_replaces_the_icon() -> void:
	var view := _label_view("gear_shoulders")

	assert_eq(_name_label(view).size, view.size)
	assert_false((view.get_node("%Icon") as Control).visible)


func test_the_single_cell_item_uses_the_smaller_font() -> void:
	var ring_font := _name_label(_label_view("gear_ring")).get_theme_font_size(&"font_size")
	var hat_font := _name_label(_label_view("gear_head")).get_theme_font_size(&"font_size")

	assert_eq(ring_font, config.label_single_cell_font_size_px)
	assert_eq(hat_font, config.label_font_size_px)


func test_a_long_label_is_clipped_not_wrapped() -> void:
	var label := _name_label(_label_view("gear_head"))

	assert_true(label.clip_text)
	assert_eq(label.autowrap_mode, TextServer.AUTOWRAP_OFF)


func test_the_item_background_is_its_color() -> void:
	var view := _label_view("gear_head")

	assert_eq(view.get_tile_background(), Color(0.5, 0.53, 0.6, 1.0))


func test_without_the_flag_nothing_changes() -> void:
	var view := build_view("gear_ring")

	assert_eq(view.get_label_text(), "")
	assert_false(_name_label(view).visible)
	# Ohne Schriftzug zeigt das Item sein Bild: als Formbild oder als kleines Symbol.
	assert_true(view.shows_shape_image() or (view.get_node("%Icon") as Control).visible)
	assert_eq(view.get_tile_background(), config.tile_background)


func test_a_colored_item_gets_eight_percent_lighter_when_hovered() -> void:
	var view := _label_view("gear_head")
	var resting := view.get_tile_background()

	view._on_mouse_entered()

	assert_eq(view.get_tile_background(), resting.lightened(config.hover_lighten))


func test_an_item_with_a_picture_shows_it_instead_of_label_and_color() -> void:
	# Kupfererz hat ein Bild in der `ItemIconConfig`; der Name steht im Infokasten.
	var view := add_child_autofree(ViewScene.instantiate()) as GridItemView
	view.show_label = true
	view.show_entry(
		GridItemEntry.create("stack-1", "raw_ore_copper", 0, 0, 0, false, 12),
		GridLayouts.GridName.STORAGE,
		game_content.get_item("raw_ore_copper"),
		StatBlock.new(),
		0
	)

	assert_true((view.get_node("%Icon") as Control).visible)
	assert_false(_name_label(view).visible)
	assert_eq(view.get_label_text(), "")
	assert_eq(view.get_tile_background(), config.tile_background)
	assert_eq((view.get_node("%CountLabel") as Label).text, "12")
