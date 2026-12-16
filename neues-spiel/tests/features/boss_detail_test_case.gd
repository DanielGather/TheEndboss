class_name BossDetailTestCase
extends UiStateTestCase
## Gemeinsame Helfer der Tests des Boss-Detailfensters (test_boss_detail_window*.gd): die
## Boss-Auswahl mit einem Spielstand bauen und das Fenster eines Bosses öffnen.

const BossSelectPanelScene = preload("res://src/features/boss_arena/boss_select_panel.tscn")

var _panel: BossSelectPanel


func after_each() -> void:
	BossArena.selected_condition_ids = PackedStringArray()
	InterfaceService.setup(InterfaceService.interface_config)
	super.after_each()


func _open_with(save_data: SaveData, boss_index: int = 0) -> BossDetailWindow:
	start_game_with(save_data)
	_panel = add_child_autofree(BossSelectPanelScene.instantiate()) as BossSelectPanel
	_panel.get_tiles()[boss_index].activated.emit()
	return _panel.get_detail_window()


## Das Fenster des Warlock; `cleared_tier` > 0: so hohe Stufe schon geschafft.
func _open_warlock(cleared_tier: int = 0) -> BossDetailWindow:
	var records: Dictionary[String, BossRecord] = {}
	if cleared_tier > 0:
		records["warlock"] = BossRecord.create(
			cleared_tier, cleared_tier, 1000, 1, "", cleared_tier
		)
	return _open_with(SaveData.create_new(game_content).with_boss_records(records))


## Der Text des Labels mit diesem Unique Name im Fenster.
func _text(window: BossDetailWindow, unique_name: String) -> String:
	return (window.get_node("%" + unique_name) as Label).text


func _power_bar(window: BossDetailWindow) -> ProgressBar:
	return window.get_node("%PowerBar") as ProgressBar


## Hakt die Bedingung an dieser Stelle an oder ab, wie ein Klick.
func _toggle(window: BossDetailWindow, index: int) -> void:
	var box := window.get_condition_boxes()[index]
	box.button_pressed = not box.button_pressed
