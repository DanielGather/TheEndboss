class_name GridItemViewTestCase
extends GutTest
## Gemeinsame Hilfen der Tests von `GridItemView` (Item im Raster): ein Item im Raster bauen, Maus-
## und Tastenereignisse als `InputEvent` bauen. Die Tests ziehen und klicken ohne Maus, sie rufen
## die virtuellen Funktionen des Controls direkt auf.

const ViewScene = preload("res://src/features/inventory_grid/grid_item_view.tscn")
const CONFIG_PATH: String = "res://src/config/inventory_grid_ui_config.tres"
## Kantenlänge einer Zelle in Pixeln (`cell_size_px` der echten Config).
const CELL: float = 44.0

var game_content: GameContent
var config: InventoryGridUiConfig


func before_all() -> void:
	game_content = SaveFixture.load_content()
	config = load(CONFIG_PATH) as InventoryGridUiConfig


func after_each() -> void:
	# Ein Test, der ein Ziehen nachstellt, soll nichts im Fenster hinterlassen.
	get_viewport().gui_cancel_drag()


func build_view(
	item_id: String,
	rotation: int = 0,
	upgrade_level: int = 0,
	from_grid: GridLayouts.GridName = GridLayouts.GridName.STORAGE,
	item_affixes: ItemAffixes = null
) -> GridItemView:
	var view := add_child_autofree(ViewScene.instantiate()) as GridItemView
	var item := game_content.get_item(item_id) as GridEquipmentItemDef
	var grid_entry := GridItemEntry.create("inst-1", item_id, 3, 2, rotation)
	# Rüstung und Schmuck haben nur gewürfelte Werte (`item_affixes`); ohne sie ist der Block leer.
	var item_stats := CharacterStats.compute_item_stats(
		item_id, upgrade_level, game_content, null, 1.0, null, item_affixes
	)
	view.show_entry(grid_entry, from_grid, item, item_stats, upgrade_level)
	return view


func right_click() -> InputEventMouseButton:
	var mouse_event := InputEventMouseButton.new()
	mouse_event.button_index = MOUSE_BUTTON_RIGHT
	mouse_event.pressed = true
	return mouse_event


func left_click() -> InputEventMouseButton:
	var mouse_event := InputEventMouseButton.new()
	mouse_event.button_index = MOUSE_BUTTON_LEFT
	mouse_event.pressed = true
	return mouse_event


func key_event(keycode: Key, is_echo: bool = false) -> InputEventKey:
	var key_event := InputEventKey.new()
	key_event.physical_keycode = keycode
	key_event.pressed = true
	key_event.echo = is_echo
	return key_event
