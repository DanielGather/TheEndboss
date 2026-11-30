extends GridItemViewTestCase

# Neu (PRD Stäbe/Runen/Passivbaum 8.3, Etappe 8): Ein Item mit Formbild zeigt sein Bild über die
# ganze Form statt eines kleinen Symbols in einer Zelle. Rohstoffe bleiben wie bisher. Der Schalter
# `inventory_labels` gilt weiter wie bisher: Schriftzug nur für Items ohne Bild.


func test_equipment_shows_its_picture_across_its_whole_shape() -> void:
	var view := build_view("copper_boots")

	assert_true(view.shows_shape_image())
	assert_false((view.get_node("%Icon") as ItemIcon).visible, "kein kleines Symbol dazu")
	assert_eq(view.get_shape_image().resource_path, "res://assets/items/equipment/copper_boots.png")


func test_a_staff_shows_its_picture() -> void:
	assert_true(build_view("deathknight_staff").shows_shape_image())


func test_the_picture_turns_with_the_item() -> void:
	var upright := build_view("iron_shoulders")
	var turned := build_view("iron_shoulders", 1)

	assert_eq(upright.get_shape_image_transform(), Transform2D.IDENTITY)
	assert_ne(turned.get_shape_image_transform(), Transform2D.IDENTITY)
	assert_true(turned.shows_shape_image())


func test_an_item_without_a_shape_image_keeps_its_small_symbol() -> void:
	var view := build_view("copper_setting_frame")

	assert_false(view.shows_shape_image())
	assert_true((view.get_node("%Icon") as ItemIcon).visible)


func test_with_labels_switched_on_an_item_with_a_picture_keeps_its_picture() -> void:
	var view := build_view("copper_boots")

	view.show_label = true
	view._layout()

	assert_true(view.shows_shape_image())
	assert_eq(view.get_label_text(), "", "ein Item mit Bild trägt keinen Schriftzug")
