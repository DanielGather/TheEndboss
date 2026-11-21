class_name UiModal
extends Control
## Ein Fenster über dem abgedunkelten Spiel (PRD UI-Überarbeitung, Etappe 6; neu, ohne Vorbild in
## TheIdle): Titel, Schließen-Knopf (✕) und Inhalt. Es zoomt weich auf und zu (`UiMotion`); Esc,
## ✕ und ein Klick daneben schließen es. Es gilt beim Schließen sofort als geschlossen und
## verschwindet nach dem Zuzoomen. Es läuft auch im pausierten Baum. Die einbindende Szene hängt
## ihren Inhalt als Kinder ein; `_ready()` verschiebt ihn in den Inhaltsbereich (wie
## `TitledPanel`). Auf großen Bildschirmen wird es nicht größer als `max_panel_size_px` und steht
## mittig.

## Das Fenster wurde geschlossen (✕, Esc, Klick daneben oder `close`).
signal closed

## Symbol und Tooltip des Schließen-Knopfs.
@export var ui_config: ModalUiConfig
## Der Titel im Kopf des Fensters.
@export var title: String = "":
	set(new_title):
		title = new_title
		if is_node_ready():
			_title_label.text = title

var _is_open: bool = false

@onready var _dimmer: Control = %Dimmer
@onready var _frame: Control = %Frame
@onready var _panel: Control = %Panel
@onready var _title_label: Label = %TitleLabel
@onready var _close_button: Button = %CloseButton
@onready var _accent_line: ColorRect = %AccentLine
@onready var _body: VBoxContainer = %Body


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	for child in get_children():
		if child != _dimmer and child != _frame:
			child.reparent(_body)
	_title_label.text = title
	_close_button.icon = ui_config.close_icon
	_close_button.tooltip_text = ui_config.close_tooltip
	_close_button.pressed.connect(close)
	_dimmer.gui_input.connect(_on_dimmer_input)
	resized.connect(_fit_frame)
	_fit_frame()


## Zeigt unter dem Kopf eine Linie in der Akzentfarbe des Inhalts (Regel 14).
func set_accent(color: Color) -> void:
	_accent_line.color = color
	_accent_line.visible = true


## Der Bereich, in dem der Inhalt steht.
func get_body() -> VBoxContainer:
	return _body


func open() -> void:
	visible = true
	_is_open = true
	UiMotion.pop_in(_panel, _dimmer)
	AudioService.play(SoundEvent.Id.UI_POP)


## Schließt das Fenster; versteckt wird es nach dem Zuzoomen.
func close() -> void:
	if not _is_open:
		return
	_is_open = false
	UiMotion.pop_out(_panel, _dimmer, _hide_after_close)
	AudioService.play(SoundEvent.Id.UI_POP)
	closed.emit()


func is_open() -> bool:
	return _is_open


func _unhandled_input(event: InputEvent) -> void:
	if not _is_open or not event.is_action_pressed(&"ui_cancel"):
		return
	get_viewport().set_input_as_handled()
	close()


func _on_dimmer_input(event: InputEvent) -> void:
	var mouse_event := event as InputEventMouseButton
	if (
		mouse_event != null
		and mouse_event.pressed
		and mouse_event.button_index == MOUSE_BUTTON_LEFT
	):
		close()


## Die Ränder um das Fenster: die üblichen aus dem Theme (`ModalMargin`), auf großen Flächen so viel
## mehr, dass das Fenster `max_panel_size_px` nicht übersteigt.
func _fit_frame() -> void:
	var largest := ui_config.max_panel_size_px
	var side := maxi(
		get_theme_constant(&"margin_left", &"ModalMargin"), int((size.x - largest.x) / 2.0)
	)
	var top := maxi(
		get_theme_constant(&"margin_top", &"ModalMargin"), int((size.y - largest.y) / 2.0)
	)
	for side_name: StringName in [&"margin_left", &"margin_right"]:
		_frame.add_theme_constant_override(side_name, side)
	for edge_name: StringName in [&"margin_top", &"margin_bottom"]:
		_frame.add_theme_constant_override(edge_name, top)


## Nach dem Zuzoomen: verstecken, außer es wurde inzwischen wieder geöffnet.
func _hide_after_close() -> void:
	if not _is_open:
		visible = false
