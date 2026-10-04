class_name MainTestCase
extends UiStateTestCase
## Gemeinsame Hilfen der Tests der Hauptszene (siehe `test_main.gd` und `test_main_panels.gd`): die
## Hauptszene bauen, Navigationsknöpfe und Panels finden.

const MainScene = preload("res://src/features/main/main.tscn")


func build_main() -> MainScreen:
	return add_child_autofree(MainScene.instantiate()) as MainScreen


func nav_buttons(main: MainScreen) -> Array[Button]:
	var buttons: Array[Button] = []
	for button in main.get_node("%Navigation").get_children():
		buttons.append(button as Button)
	return buttons


func panels(main: MainScreen) -> Array[Node]:
	return main.get_node("%PanelHost").get_children()


func visible_panel_count(main: MainScreen) -> int:
	var visible_count := 0
	for panel in panels(main):
		if (panel as Control).visible:
			visible_count += 1
	return visible_count
