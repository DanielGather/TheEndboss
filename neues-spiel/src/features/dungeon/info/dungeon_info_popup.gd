class_name DungeonInfoPopup
extends PopupPanel
## Die angepinnte Dungeon-Info-Box (PRD Fähigkeiten-Upgrades 11.2): ein Fenster mit der Box,
## scrollbar, mit "Schließen". Esc und ein Klick daneben schließen es ebenfalls. Es läuft auch in
## der Pause (Pausenmenü). Zeigt nur an: Den Inhalt baut `DungeonInfoSource`.

@onready var _scroll: ScrollContainer = %Scroll
@onready var _panel: DungeonInfoPanel = %Panel
@onready var _close_button: Button = %CloseButton


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_close_button.text = _panel.texts.close_button_text
	_close_button.pressed.connect(hide)


## Zeigt diesen Inhalt in der Mitte des Fensters.
func show_info(data: DungeonInfoData) -> void:
	_panel.show_info(data)
	_scroll.custom_minimum_size = Vector2(
		_panel.texts.panel_width_px + 32, _panel.texts.popup_height_px
	)
	popup_centered()
	_close_button.grab_focus()


## Die Box darin (zum Prüfen).
func get_panel() -> DungeonInfoPanel:
	return _panel


## Der Knopf "Schließen" (zum Prüfen).
func get_close_button() -> Button:
	return _close_button
