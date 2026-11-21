extends MainTestCase

# Neu (Wunsch von Daniel): Das Spiel-Layout passt auf den Bildschirm, und "Beenden" schließt das
# Spiel. Seit der UI-Überarbeitung (Etappe 4) steht "Beenden" ganz unten in der Seitenleiste.


func test_the_layout_fits_into_the_base_resolution_for_every_panel() -> void:
	# Ist das Layout höher als die Basisauflösung, schneidet das Fenster oben und unten ab. Die
	# Debug-Schublade scrollt darum selbst.
	var main := build_main()
	var layout := main.get_node("%GameLayout") as Control
	var base_height := float(ProjectSettings.get_setting("display/window/size/viewport_height"))

	for button in nav_buttons(main):
		button.pressed.emit()
		assert_lte(layout.get_combined_minimum_size().y, base_height, button.text)


func test_the_quit_button_sits_last_in_the_sidebar_and_is_wired() -> void:
	var main := build_main()
	var quit_button := main.get_node("%QuitButton") as Button

	assert_eq(quit_button.text, "Beenden")
	assert_eq(quit_button.get_parent().get_child(-1), quit_button, "ganz unten")
	var connections := quit_button.pressed.get_connections()
	assert_eq(connections.size(), 1)
	assert_eq((connections[0]["callable"] as Callable).get_object(), main)
