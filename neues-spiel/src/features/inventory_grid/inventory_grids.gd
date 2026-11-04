class_name InventoryGrids
extends VBoxContainer
## Die beiden Raster, das Verbessern-Fenster und darunter Hinweis und Fehlermeldung
## (InventoryGrids.tsx in TheIdle). Die Referenz fängt dort die Zeigerereignisse selbst ab; hier
## übernehmen das Godots Drag & Drop (`ItemGridBoard`, `GridItemView`) und das Verbessern-Fenster
## (`UpgradePanel`). Diese Komposition hält nur, was dazwischen liegt:
## - Die Wahl per Rechtsklick (Beschluss 39) geht an beide Raster (Rahmen um das Item) und an das
##   Verbessern-Fenster. Sie folgt dem Item beim Verschieben ins andere Raster und fällt weg, wenn
##   das Item in keinem Raster mehr liegt.
## - Ein abgelehntes Verschieben erscheint als Meldung "Verschieben fehlgeschlagen: ..." (die
##   Meldung der Domain, `GRID_*`); das nächste Verschieben, das gelingt, nimmt sie weg.
## - Der Hinweis nennt die Taste zum Drehen aus der InputMap (Action `rotate_item`).
## Die Raster und das Fenster liegen in einer festen Zeile von links nach rechts: aktives Raster,
## Lager, Verbessern-Fenster. Anders als die Referenz (`flex-wrap`) bricht sie nicht um. Sie ist
## rund 1310 px breit (Zellen 44 px, aktives Raster 8 Spalten, Verbessern-Fenster 340 px) und passt nur in die Mittelspalte,
## wenn die Hauptszene dort die Seitenspalte ausblendet (`FeatureEntry.shows_side_column`). Titel
## und Texte stehen in der `InventoryGridUiConfig`.

## Titel der Raster, Hinweis und Meldung.
@export var ui_config: InventoryGridUiConfig

## Die per Rechtsklick gewählte Instanz (Zustand der Oberfläche; leer = nichts gewählt).
var _selected_instance_id: String = ""

@onready var _active_panel: TitledPanel = %ActivePanel
@onready var _storage_panel: TitledPanel = %StoragePanel
@onready var _active_board: ItemGridBoard = %ActiveBoard
@onready var _storage_board: ItemGridBoard = %StorageBoard
@onready var _upgrade_panel: UpgradePanel = %UpgradePanel
@onready var _hint_label: Label = %HintLabel
@onready var _error_label: Label = %ErrorLabel


func _ready() -> void:
	_active_panel.title = ui_config.active_grid_title
	_storage_panel.title = ui_config.storage_grid_title
	_hint_label.text = ui_config.hint_format % InputActionText.get_key_text(&"rotate_item")
	if GameState.game_content != null and GameState.game_content.inventory_grid_config.allow_mirror:
		_hint_label.text += (
			ui_config.mirror_hint_format % InputActionText.get_key_text(&"mirror_item")
		)
	_error_label.visible = false
	for board: ItemGridBoard in [_active_board, _storage_board]:
		board.item_selected.connect(_on_item_selected)
		board.move_rejected.connect(_on_move_rejected)
	GameState.grid_changed.connect(_on_grid_changed)


## Wählt das Item mit dieser Instanz-ID in beiden Rastern und im Verbessern-Fenster (leer = nichts).
func _select(instance_id: String) -> void:
	_selected_instance_id = instance_id
	_active_board.set_selected_instance_id(instance_id)
	_storage_board.set_selected_instance_id(instance_id)
	_upgrade_panel.show_selection(instance_id)


func _is_in_a_grid(instance_id: String) -> bool:
	if not GameState.has_game():
		return false
	for grid: Array[GridItemEntry] in [
		GameState.save_data.active_grid, GameState.save_data.storage_grid
	]:
		for grid_entry in grid:
			if grid_entry.instance_id == instance_id:
				return true
	return false


func _on_item_selected(instance_id: String) -> void:
	_select(instance_id)


func _on_move_rejected(message: String) -> void:
	_error_label.text = ui_config.move_failed_format % message
	_error_label.visible = true


func _on_grid_changed() -> void:
	_error_label.visible = false
	if not _selected_instance_id.is_empty() and not _is_in_a_grid(_selected_instance_id):
		_select("")
