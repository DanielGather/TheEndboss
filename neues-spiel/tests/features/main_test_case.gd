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


## Öffnet in der Boss-Auswahl das Detailfenster dieses Boss (Reihenfolge der Inhalte: 0 = Warlock,
## 1 = Deathknight) und gibt seinen Knopf "Kampf beginnen" zurück.
func boss_fight_button(main: MainScreen, boss_index: int = 0) -> Button:
	var panel := main.get_panel(FeatureFlags.Feature.BOSS) as BossSelectPanel
	panel.get_tiles()[boss_index].activated.emit()
	return panel.get_detail_window().get_fight_button()


func visible_panel_count(main: MainScreen) -> int:
	var visible_count := 0
	for panel in panels(main):
		if (panel as Control).visible:
			visible_count += 1
	return visible_count
