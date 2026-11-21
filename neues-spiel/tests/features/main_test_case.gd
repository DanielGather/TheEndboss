class_name MainTestCase
extends UiStateTestCase
## Gemeinsame Hilfen der Tests der Hauptszene (siehe `test_main.gd` und `test_main_panels.gd`): die
## Hauptszene bauen, Navigationsknöpfe und Panels finden.

const MainScene = preload("res://src/features/main/main.tscn")


func build_main() -> MainScreen:
	return add_child_autofree(MainScene.instantiate()) as MainScreen


func nav_buttons(main: MainScreen) -> Array[Button]:
	var buttons: Array[Button] = []
	for child in main.get_node("%Navigation").get_children():
		if child is Button:
			buttons.append(child as Button)
	return buttons


func panels(main: MainScreen) -> Array[Node]:
	return main.get_node("%PanelHost").get_children()


## Der Knopf "Kampf beginnen" in der Zeile dieses Boss der Boss-Auswahl (Reihenfolge der Inhalte:
## 0 = Warlock, 1 = Deathknight).
func boss_fight_button(main: MainScreen, boss_index: int = 0) -> Button:
	var fight_buttons: Array[Button] = []
	for found_node in main.find_children("*", "Button", true, false):
		if (found_node as Button).text == "Kampf beginnen":
			fight_buttons.append(found_node as Button)
	return fight_buttons[boss_index]


func visible_panel_count(main: MainScreen) -> int:
	var visible_count := 0
	for panel in panels(main):
		if (panel as Control).visible:
			visible_count += 1
	return visible_count
