class_name SettingsWindow
extends Control
## Das Einstellungen-Fenster (PRD Sound-System 3): ein Rahmen über dem abgedunkelten Spiel mit dem
## Abschnitt "Ton": vier Regler (Gesamt, Ambiente, Effekte, Oberfläche, 0 bis 100 % in
## Fünferschritten) mit Prozentanzeige, dem Schalter "Ton aus" und den Knöpfen "Standard" und
## "Schließen". Das Fenster ist für weitere Einstellungen (Phase 10) erweiterbar.
##
## Ein Regler wirkt sofort (`AudioService.apply_settings`). Gespeichert wird beim Loslassen eines
## Reglers (`drag_ended`), beim Schalter, bei "Standard" und beim Schließen. Beim Bewegen von
## "Effekte" und "Oberfläche" erklingt ein Probeton (höchstens alle `preview_min_interval_ms`),
## damit man hört, was man einstellt. Ein Speicherfehler zeigt eine kurze Meldung im Fenster; die
## Werte gelten trotzdem bis zum Beenden.
##
## Bedienung mit der Tastatur: Die Regler sind fokussierbar (Pfeiltasten ändern den Wert, Tab
## wechselt), Esc schließt. Es läuft auch im pausierten Baum (Pausenmenü), deshalb
## `PROCESS_MODE_ALWAYS`. Das Fenster entscheidet nichts und kennt weder Datei noch Repository: Es
## spricht nur mit dem `AudioService`.

## Das Fenster wurde geschlossen (Knopf oder Esc).
signal closed

## Texte und Maße.
@export var ui_config: SettingsUiConfig

var _sliders: Dictionary[AudioBus.Id, HSlider] = {}
var _percent_labels: Dictionary[AudioBus.Id, Label] = {}
var _last_preview_ms: int = -1000000

@onready var _panel: TitledPanel = %Panel
@onready var _section_label: Label = %SectionLabel
@onready var _rows: VBoxContainer = %Rows
@onready var _muted_check: CheckButton = %MutedCheck
@onready var _error_label: Label = %ErrorLabel
@onready var _defaults_button: Button = %DefaultsButton
@onready var _close_button: Button = %CloseButton


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_panel.title = ui_config.title
	_section_label.text = ui_config.audio_section_title
	_muted_check.text = ui_config.muted_label
	_defaults_button.text = ui_config.defaults_button
	_close_button.text = ui_config.close_button
	_error_label.visible = false
	for bus_id: AudioBus.Id in AudioBus.Id.values():
		_build_row(bus_id)
	_muted_check.toggled.connect(_on_muted_toggled)
	_defaults_button.pressed.connect(_on_defaults_pressed)
	_close_button.pressed.connect(close)


## Zeigt das Fenster mit den aktuellen Lautstärken; der erste Regler hat den Fokus.
func open() -> void:
	_show_settings(AudioService.get_settings())
	_error_label.visible = false
	visible = true
	AudioService.play(SoundEvent.Id.UI_POP)
	_sliders[AudioBus.Id.MASTER].grab_focus()


## Speichert und schließt (Knopf oder Esc).
func close() -> void:
	if not visible:
		return
	_save()
	visible = false
	AudioService.play(SoundEvent.Id.UI_POP)
	closed.emit()


func is_open() -> bool:
	return visible


## Der Regler dieses Kanals (zum Prüfen).
func get_slider(bus_id: AudioBus.Id) -> HSlider:
	return _sliders[bus_id]


## Die Prozentanzeige dieses Kanals, wie angezeigt.
func get_percent_text(bus_id: AudioBus.Id) -> String:
	return _percent_labels[bus_id].text


func get_muted_check() -> CheckButton:
	return _muted_check


func get_defaults_button() -> Button:
	return _defaults_button


func get_close_button() -> Button:
	return _close_button


## Die Meldung über einen Speicherfehler, oder leer, wenn keine zu sehen ist.
func get_error_text() -> String:
	return _error_label.text if _error_label.visible else ""


## Esc schließt das Fenster, solange es offen ist.
func _unhandled_input(event: InputEvent) -> void:
	if not visible or not event.is_action_pressed(&"ui_cancel"):
		return
	get_viewport().set_input_as_handled()
	close()


## Eine Zeile: Beschriftung, Regler, Prozentanzeige.
func _build_row(bus_id: AudioBus.Id) -> void:
	var row := HBoxContainer.new()
	var name_label := Label.new()
	name_label.text = ui_config.get_bus_label(bus_id)
	name_label.custom_minimum_size = Vector2(ui_config.name_label_width_px, 0.0)
	row.add_child(name_label)

	var slider := HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 100.0
	slider.step = ui_config.step_percent
	slider.custom_minimum_size = Vector2(ui_config.slider_width_px, ui_config.slider_height_px)
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.focus_mode = Control.FOCUS_ALL
	slider.value_changed.connect(_on_slider_changed.bind(bus_id))
	slider.drag_ended.connect(_on_slider_drag_ended)
	row.add_child(slider)

	var percent_label := Label.new()
	percent_label.custom_minimum_size = Vector2(ui_config.percent_label_width_px, 0.0)
	percent_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(percent_label)

	_rows.add_child(row)
	_sliders[bus_id] = slider
	_percent_labels[bus_id] = percent_label


## Setzt Regler, Anzeige und Schalter auf diese Werte, ohne sie erneut anzuwenden.
func _show_settings(settings: AudioSettings) -> void:
	for bus_id: AudioBus.Id in AudioBus.Id.values():
		var percent := roundf(settings.get_volume(bus_id) * 100.0)
		_sliders[bus_id].set_value_no_signal(percent)
		_show_percent(bus_id, percent)
	_muted_check.set_pressed_no_signal(settings.is_muted)


func _show_percent(bus_id: AudioBus.Id, percent: float) -> void:
	_percent_labels[bus_id].text = ui_config.percent_format.format({"percent": str(int(percent))})


func _on_slider_changed(percent: float, bus_id: AudioBus.Id) -> void:
	_show_percent(bus_id, percent)
	AudioService.apply_settings(AudioService.get_settings().with_volume(bus_id, percent / 100.0))
	_play_preview(bus_id)


## Der Probeton: nur für "Effekte" und "Oberfläche", nicht öfter als der Mindestabstand erlaubt.
func _play_preview(bus_id: AudioBus.Id) -> void:
	var preview_event := SoundEvent.Id.UI_POP
	match bus_id:
		AudioBus.Id.SFX:
			preview_event = ui_config.sfx_preview_event
		AudioBus.Id.UI:
			preview_event = ui_config.ui_preview_event
		_:
			return
	var now_ms := Time.get_ticks_msec()
	if now_ms - _last_preview_ms < ui_config.preview_min_interval_ms:
		return
	_last_preview_ms = now_ms
	AudioService.play(preview_event)


func _on_slider_drag_ended(_has_value_changed: bool) -> void:
	_save()


func _on_muted_toggled(is_muted: bool) -> void:
	AudioService.apply_settings(AudioService.get_settings().with_muted(is_muted))
	_save()


func _on_defaults_pressed() -> void:
	var default_settings := AudioService.get_default_settings()
	AudioService.apply_settings(default_settings.with_muted(AudioService.get_settings().is_muted))
	_show_settings(AudioService.get_settings())
	_save()


## Speichert über den `AudioService`; ein Fehler wird geloggt und im Fenster gemeldet.
func _save() -> void:
	var outcome := AudioService.save_settings()
	_error_label.text = ui_config.save_failed_text
	_error_label.visible = not outcome.is_ok
	if not outcome.is_ok:
		push_error("%s: Lautstärken nicht gespeichert. %s" % [outcome.code, outcome.message])
