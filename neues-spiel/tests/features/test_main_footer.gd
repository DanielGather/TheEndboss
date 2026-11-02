extends MainTestCase

# Neu (Wunsch von Daniel): Das Spiel-Layout passt auf den Bildschirm (Titel oben und Fußzeile unten
# sind zu sehen), und unten links schließt "Beenden" das Spiel.


func test_the_layout_fits_into_the_base_resolution_for_every_panel() -> void:
	# Ist das Layout höher als die Basisauflösung, schneidet das Fenster oben den Titel und unten
	# die Fußzeile ab. Die Seitenspalte (Loot, Debug-Fenster) scrollt darum selbst.
	var main := build_main()
	var layout := main.get_node("%GameLayout") as Control
	var base_height := float(ProjectSettings.get_setting("display/window/size/viewport_height"))

	for button in nav_buttons(main):
		button.pressed.emit()
		assert_lte(layout.get_combined_minimum_size().y, base_height, button.text)


func test_the_quit_button_sits_in_the_footer_before_the_patch_notes_and_is_wired() -> void:
	var main := build_main()
	var footer := main.get_node("%QuitButton").get_parent()
	var quit_button := main.get_node("%QuitButton") as Button

	assert_eq(quit_button.text, "Beenden")
	assert_eq(quit_button.get_index(), 0, "ganz links")
	assert_lt(quit_button.get_index(), main.get_node("%PatchNotesButton").get_index())
	assert_eq(footer, main.get_node("%PatchNotesButton").get_parent())
	var connections := quit_button.pressed.get_connections()
	assert_eq(connections.size(), 1)
	assert_eq((connections[0]["callable"] as Callable).get_object(), main)
