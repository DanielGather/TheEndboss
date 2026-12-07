class_name InventoryWindow
extends PanelContainer
## Ein Fenster des Inventars (PRD Inventar 3.4): Kopfzeile mit Titel (Item-Name), dahinter grau der
## Ort ("· in Lager") und rechts ein ✕-Knopf, darunter der Inhalt (Raster mit Überschrift,
## Belegt-Zeile und Knopfleiste, die der Aufrufer einhängt, `get_content()`). Die Kopfzeile ist
## ziehbar; das Fenster bleibt im Bildbereich des Elternknotens. Ein Klick ins Fenster holt es nach
## vorne (`focus_requested`), ✕ meldet `close_requested`. Das Fenster entscheidet nichts: Die
## Ordnung der Fenster, Esc und die Öffnen-Art gehören dem `InventoryWindowManager`.
##
## Feste Fenster (Lager, aktives Raster) haben kein ✕ (`is_closable = false`).

## Der Spieler will das Fenster schließen (✕).
signal close_requested(window: InventoryWindow)
## Ein Klick ins Fenster: Es soll nach vorne.
signal focus_requested(window: InventoryWindow)

## Texte und Maße.
@export var ui_config: InventoryGridUiConfig
## Symbol und Tooltip des ✕ (dieselben wie bei allen Fenstern, PRD UI-Überarbeitung 5.6).
@export var close_ui: ModalUiConfig

## Schlüssel des Fensters (z. B. die Instanz des Items, zu dem es gehört).
var window_key: StringName = &""
## Hat das Fenster einen ✕-Knopf?
var is_closable: bool = true:
	set(new_value):
		is_closable = new_value
		if is_node_ready():
			_close_button.visible = is_closable
## Kann die Kopfzeile das Fenster verschieben? Nicht in der Seitenleiste.
var is_draggable: bool = true

var _is_dragging: bool = false
var _drag_offset: Vector2 = Vector2.ZERO
var _flash_tween: Tween = null

@onready var _header: Control = %Header
@onready var _title_label: Label = %TitleLabel
@onready var _location_label: Label = %LocationLabel
@onready var _close_button: Button = %CloseButton
@onready var _content: VBoxContainer = %Content


func _ready() -> void:
	# Kinder, die die einbindende Szene gesetzt hat, gehören in den Inhaltsbereich (wie beim
	# `TitledPanel`). Der Rumpf mit Kopfzeile und Inhalt ist das einzige Kind, das dem Fenster
	# selbst gehört.
	var body := _header.get_parent()
	for child in get_children():
		if child != body:
			child.reparent(_content)
	_close_button.icon = close_ui.close_icon
	_close_button.tooltip_text = close_ui.close_tooltip
	_close_button.visible = is_closable
	_close_button.pressed.connect(func() -> void: close_requested.emit(self))
	_header.gui_input.connect(_on_header_gui_input)
	# Schwebend wächst ein Fenster mit seinem Inhalt von selbst, schrumpft aber nicht (die Werkbank
	# wechselt zwischen hohen und kurzen Schritten): Es passt sich dann der Mindestgröße an und
	# bleibt im Bildbereich.
	minimum_size_changed.connect(_shrink_to_content)


## Setzt Titel und Ort ("Lager"; leer = kein Ort).
func set_titles(title: String, location: String) -> void:
	var subtitle := ""
	if not location.is_empty():
		subtitle = ui_config.window_location_format % location
	set_header(title, subtitle)


## Setzt Titel und den grauen Zusatz dahinter wörtlich (leer = kein Zusatz).
func set_header(title: String, subtitle: String) -> void:
	_title_label.text = title
	_location_label.text = subtitle
	_location_label.visible = not subtitle.is_empty()


func get_title() -> String:
	return _title_label.text


func get_location_text() -> String:
	return _location_label.text


## Der Bereich unter der Kopfzeile, in den der Inhalt gehört.
func get_content() -> VBoxContainer:
	return _content


## Blendet das Fenster ein: Deckkraft 0 bis 1 und Größe von `window_open_start_scale` auf 1, um die
## Fenstermitte (PRD Inventar-Look 2.6).
func play_open_animation() -> void:
	pivot_offset = size / 2.0
	modulate.a = 0.0
	scale = Vector2.ONE * ui_config.window_open_start_scale
	var open_tween := create_tween().set_parallel(true)
	open_tween.tween_property(self, "modulate:a", 1.0, ui_config.window_open_duration_s)
	open_tween.tween_property(self, "scale", Vector2.ONE, ui_config.window_open_duration_s)


## Lässt das Fenster grün aufblinken (ein schon offenes Fenster wurde noch einmal geöffnet).
func flash() -> void:
	if _flash_tween != null:
		_flash_tween.kill()
	self_modulate = ui_config.window_flash_color
	_flash_tween = create_tween()
	_flash_tween.tween_property(
		self, "self_modulate", Color.WHITE, ui_config.window_flash_duration_s
	)


## Schiebt das Fenster so, dass es mit dem Rand `window_margin_px` in `bounds` bleibt (soweit es
## hineinpasst; sonst oben links).
func keep_inside(bounds: Rect2) -> void:
	var margin := float(ui_config.window_margin_px)
	var max_position := bounds.end - size - Vector2(margin, margin)
	var min_position := bounds.position + Vector2(margin, margin)
	position = Vector2(
		maxf(min_position.x, minf(position.x, max_position.x)),
		maxf(min_position.y, minf(position.y, max_position.y))
	)


func _shrink_to_content() -> void:
	if is_draggable and get_parent() is not Container:
		_fit_to_content.call_deferred()


## Passt die Größe dem Inhalt an und rückt das Fenster wieder ganz in den Bildbereich: Wächst es
## weit unten (z. B. ein höherer Schritt der Werkbank), ragte es sonst über den Rand.
func _fit_to_content() -> void:
	reset_size()
	var parent_control := get_parent_control()
	if parent_control != null and get_parent() is not Container:
		keep_inside(Rect2(Vector2.ZERO, parent_control.size))


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		focus_requested.emit(self)


func _on_header_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_is_dragging = event.pressed and is_draggable
		_drag_offset = position - get_parent_control().get_local_mouse_position()
		focus_requested.emit(self)
	elif event is InputEventMouseMotion and _is_dragging:
		var parent_control := get_parent_control()
		position = parent_control.get_local_mouse_position() + _drag_offset
		keep_inside(Rect2(Vector2.ZERO, parent_control.size))
