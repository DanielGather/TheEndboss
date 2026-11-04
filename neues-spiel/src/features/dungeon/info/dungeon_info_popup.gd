class_name DungeonInfoPopup
extends PopupPanel
## Das Regeln-Fenster (PRD Fähigkeiten-Upgrades 11.2): ein eigenes Menü wie das Hauptmenü, das fast
## den ganzen Bildschirm füllt (`popup_screen_ratio`). Links die Leiste mit den Seiten (Überblick,
## Fähigkeiten, Upgrades, Werte, Gegner, Elite-Gegner, Affixe, Beute), rechts die Abschnitte der
## gewählten Seite, je nach Breite in Spalten, scrollbar. Unten "Schließen"; Esc und ein Klick
## daneben schließen es ebenfalls. Es läuft auch in der Pause (Pausenmenü). Zeigt nur an: Den Inhalt
## baut `DungeonInfoSource`, die Seiten ordnet `InfoSection.Category`.

## Der Platz, den Rand und Leiste neben dem Inhalt brauchen, in Pixeln.
const CHROME_WIDTH_PX: float = 120.0

var _data: DungeonInfoData = null
var _navigation_group := ButtonGroup.new()
var _navigation_buttons: Dictionary[InfoSection.Category, Button] = {}

@onready var _panel: DungeonInfoPanel = %Panel
@onready var _navigation: VBoxContainer = %Navigation
@onready var _scroll: ScrollContainer = %Scroll
@onready var _close_button: Button = %CloseButton


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_panel.is_wide = true
	_panel.custom_minimum_size.x = 0.0
	_navigation.custom_minimum_size.x = _panel.texts.navigation_width_px
	_close_button.text = _panel.texts.close_button_text
	_close_button.pressed.connect(hide)


## Zeigt diesen Inhalt in einem großen Fenster in der Mitte des Bildschirms, auf der ersten Seite.
func show_info(data: DungeonInfoData) -> void:
	_data = data
	_build_navigation()
	var screen_width := get_tree().root.get_visible_rect().size.x
	var content_width := (
		screen_width * _panel.texts.popup_screen_ratio
		- _panel.texts.navigation_width_px
		- CHROME_WIDTH_PX
	)
	_panel.column_count = clampi(
		int(content_width / (_panel.texts.wide_section_width_px + 24.0)), 1, 4
	)
	select_category(data.get_categories()[0])
	popup_centered_ratio(_panel.texts.popup_screen_ratio)
	_close_button.grab_focus()


## Wechselt auf diese Seite (zum Bedienen und Prüfen).
func select_category(category: InfoSection.Category) -> void:
	_navigation_buttons[category].button_pressed = true
	_panel.show_info(_data, [category] as Array[InfoSection.Category])
	_scroll.scroll_vertical = 0


## Die Seiten der linken Leiste in ihrer Reihenfolge (zum Prüfen).
func get_navigation_labels() -> Array[String]:
	var labels: Array[String] = []
	for category in _navigation_buttons:
		labels.append(_navigation_buttons[category].text)
	return labels


## Die Box darin (zum Prüfen).
func get_panel() -> DungeonInfoPanel:
	return _panel


## Der Knopf "Schließen" (zum Prüfen).
func get_close_button() -> Button:
	return _close_button


## Ein Knopf je Seite, auf der etwas steht (die Leiste wird bei jedem Öffnen neu gebaut).
func _build_navigation() -> void:
	for old_button in _navigation.get_children():
		_navigation.remove_child(old_button)
		old_button.queue_free()
	_navigation_buttons.clear()
	for category in _data.get_categories():
		var nav_button := Button.new()
		nav_button.text = _panel.texts.get_category_label(category)
		nav_button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		nav_button.theme_type_variation = &"NavButton"
		nav_button.toggle_mode = true
		nav_button.button_group = _navigation_group
		nav_button.pressed.connect(select_category.bind(category))
		_navigation.add_child(nav_button)
		_navigation_buttons[category] = nav_button
