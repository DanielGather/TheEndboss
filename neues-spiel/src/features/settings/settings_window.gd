class_name SettingsWindow
extends Control
## Das Einstellungen-Fenster (PRD Sound-System 3): ein Rahmen über dem abgedunkelten Spiel mit dem
## Abschnitt "Ton": vier Regler (Gesamt, Ambiente, Effekte, Oberfläche, 0 bis 100 % in
## Fünferschritten) mit Prozentanzeige, dem Schalter "Ton aus" und den Knöpfen "Standard" und
## "Schließen". Darunter der Abschnitt "Darstellung" mit dem Regler "UI-Größe" (PRD
## UI-Überarbeitung 3; Grenzen und Schritte aus der `InterfaceConfig`). Die UI-Größe wirkt erst
## beim Loslassen, sonst wüchse der Regler unter der Maus; Pfeiltasten wirken sofort. Dazu der
## Schalter "Animationen reduzieren". Das Fenster zoomt weich auf und zu (`UiMotion`): Es gilt
## sofort als geschlossen und verschwindet erst nach dem Zuzoomen.
##
## Ein Lautstärke-Regler wirkt sofort (`AudioService.apply_settings`). Gespeichert wird beim
## Loslassen eines Reglers (`drag_ended`), beim Schalter, bei "Standard" und beim Schließen. Beim
## Bewegen von "Effekte" und "Oberfläche" erklingt ein Probeton (höchstens alle
## `preview_min_interval_ms`), damit man hört, was man einstellt. Ein Speicherfehler zeigt eine
## kurze Meldung im Fenster; die Werte gelten trotzdem bis zum Beenden.
##
## Bedienung mit der Tastatur: Die Regler sind fokussierbar (Pfeiltasten ändern den Wert, Tab
## wechselt), Esc schließt. Es läuft auch im pausierten Baum (Pausenmenü), deshalb
## `PROCESS_MODE_ALWAYS`. Das Fenster entscheidet nichts und kennt weder Datei noch Repository: Es
## spricht nur mit dem `AudioService` und dem `InterfaceService`.

## Das Fenster wurde geschlossen (Knopf oder Esc).
signal closed

## Texte und Maße.
@export var ui_config: SettingsUiConfig

var _sliders: Dictionary[AudioBus.Id, HSlider] = {}
var _percent_labels: Dictionary[AudioBus.Id, Label] = {}
var _last_preview_ms: int = -1000000
var _scale_slider: HSlider = null
var _scale_percent_label: Label = null
## Der Spieler zieht den Regler der UI-Größe gerade (dann wirkt sie erst beim Loslassen).
var _is_scale_dragging: bool = false
## Offen aus Sicht des Spielers; beim Zuzoomen schon false, obwohl das Fenster noch zu sehen ist.
var _is_open: bool = false

@onready var _dimmer: Panel = %Dimmer
@onready var _panel: TitledPanel = %Panel
@onready var _section_label: Label = %SectionLabel
@onready var _rows: VBoxContainer = %Rows
@onready var _muted_check: CheckButton = %MutedCheck
@onready var _display_section_label: Label = %DisplaySectionLabel
@onready var _display_rows: VBoxContainer = %DisplayRows
@onready var _reduce_motion_check: CheckButton = %ReduceMotionCheck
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
	_display_section_label.text = ui_config.display_section_title
	_build_scale_row()
	_reduce_motion_check.text = ui_config.reduce_motion_label
	_reduce_motion_check.toggled.connect(_on_reduce_motion_toggled)
	_muted_check.toggled.connect(_on_muted_toggled)
	_defaults_button.pressed.connect(_on_defaults_pressed)
	_close_button.pressed.connect(close)


## Zeigt das Fenster mit den aktuellen Lautstärken; der erste Regler hat den Fokus.
func open() -> void:
	_show_settings(AudioService.get_settings())
	_is_scale_dragging = false
	_error_label.visible = false
	visible = true
	_is_open = true
	UiMotion.pop_in(_panel, _dimmer)
	AudioService.play(SoundEvent.Id.UI_POP)
	_sliders[AudioBus.Id.MASTER].grab_focus()


## Speichert und schließt (Knopf oder Esc); versteckt wird es nach dem Zuzoomen.
func close() -> void:
	if not _is_open:
		return
	_save()
	_is_open = false
	UiMotion.pop_out(_panel, _dimmer, _hide_after_close)
	AudioService.play(SoundEvent.Id.UI_POP)
	closed.emit()


func is_open() -> bool:
	return _is_open


## Der Regler dieses Kanals (zum Prüfen).
func get_slider(bus_id: AudioBus.Id) -> HSlider:
	return _sliders[bus_id]


## Die Prozentanzeige dieses Kanals, wie angezeigt.
func get_percent_text(bus_id: AudioBus.Id) -> String:
	return _percent_labels[bus_id].text


## Der Regler der UI-Größe (zum Prüfen).
func get_scale_slider() -> HSlider:
	return _scale_slider


## Die Beschriftung des Reglers der UI-Größe, wie angezeigt.
func get_scale_name_text() -> String:
	return (_scale_slider.get_parent().get_child(0) as Label).text


## Die Prozentanzeige der UI-Größe, wie angezeigt.
func get_scale_percent_text() -> String:
	return _scale_percent_label.text


func get_reduce_motion_check() -> CheckButton:
	return _reduce_motion_check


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
	if not _is_open or not event.is_action_pressed(&"ui_cancel"):
		return
	get_viewport().set_input_as_handled()
	close()


## Die Zeile eines Kanals: Beschriftung, Regler, Prozentanzeige.
func _build_row(bus_id: AudioBus.Id) -> void:
	var slider := _new_slider(0.0, 100.0, ui_config.step_percent)
	slider.value_changed.connect(_on_slider_changed.bind(bus_id))
	slider.drag_ended.connect(_on_slider_drag_ended)
	var percent_label := _new_percent_label()
	_rows.add_child(_new_row(ui_config.get_bus_label(bus_id), slider, percent_label))
	_sliders[bus_id] = slider
	_percent_labels[bus_id] = percent_label


## Die Zeile der UI-Größe: Grenzen und Schrittweite aus der `InterfaceConfig`.
func _build_scale_row() -> void:
	var limits := InterfaceService.interface_config
	_scale_slider = _new_slider(limits.min_percent, limits.max_percent, limits.step_percent)
	_scale_slider.value_changed.connect(_on_scale_slider_changed)
	_scale_slider.drag_started.connect(_on_scale_slider_drag_started)
	_scale_slider.drag_ended.connect(_on_scale_slider_drag_ended)
	_scale_percent_label = _new_percent_label()
	_display_rows.add_child(_new_row(ui_config.ui_scale_label, _scale_slider, _scale_percent_label))


func _new_row(label_text: String, slider: HSlider, percent_label: Label) -> HBoxContainer:
	var row := HBoxContainer.new()
	var name_label := Label.new()
	name_label.text = label_text
	name_label.custom_minimum_size = Vector2(ui_config.name_label_width_px, 0.0)
	row.add_child(name_label)
	row.add_child(slider)
	row.add_child(percent_label)
	return row


func _new_slider(min_percent: float, max_percent: float, step_percent: float) -> HSlider:
	var slider := HSlider.new()
	slider.min_value = min_percent
	slider.max_value = max_percent
	slider.step = step_percent
	slider.custom_minimum_size = Vector2(ui_config.slider_width_px, ui_config.slider_height_px)
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.focus_mode = Control.FOCUS_ALL
	return slider


func _new_percent_label() -> Label:
	var percent_label := Label.new()
	percent_label.custom_minimum_size = Vector2(ui_config.percent_label_width_px, 0.0)
	percent_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	return percent_label


## Setzt Regler, Anzeigen und Schalter auf diese Lautstärken und die aktuelle UI-Größe, ohne sie
## erneut anzuwenden.
func _show_settings(settings: AudioSettings) -> void:
	for bus_id: AudioBus.Id in AudioBus.Id.values():
		var percent := roundf(settings.get_volume(bus_id) * 100.0)
		_sliders[bus_id].set_value_no_signal(percent)
		_show_percent(bus_id, percent)
	_muted_check.set_pressed_no_signal(settings.is_muted)
	var scale_percent := float(InterfaceService.get_settings().scale_percent)
	_scale_slider.set_value_no_signal(scale_percent)
	_show_scale_percent(scale_percent)
	_reduce_motion_check.set_pressed_no_signal(InterfaceService.is_motion_reduced())


func _show_percent(bus_id: AudioBus.Id, percent: float) -> void:
	_percent_labels[bus_id].text = _format_percent(percent)


func _show_scale_percent(percent: float) -> void:
	_scale_percent_label.text = _format_percent(percent)


func _format_percent(percent: float) -> String:
	return ui_config.percent_format.format({"percent": str(int(percent))})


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


## Während des Ziehens zeigt der Regler nur den Wert: Wirkte die UI-Größe sofort, wüchse oder
## schrumpfte der Regler unter der Maus. Sie wirkt beim Loslassen; Pfeiltasten (ohne Ziehen) wirken
## sofort, gespeichert wird dann beim Schließen.
func _on_scale_slider_changed(percent: float) -> void:
	_show_scale_percent(percent)
	if not _is_scale_dragging:
		_apply_scale(percent)


func _on_scale_slider_drag_started() -> void:
	_is_scale_dragging = true


func _on_scale_slider_drag_ended(_has_value_changed: bool) -> void:
	_is_scale_dragging = false
	_apply_scale(_scale_slider.value)
	_save()


func _apply_scale(percent: float) -> void:
	InterfaceService.apply_settings(
		InterfaceService.get_settings().with_scale_percent(
			roundi(percent), InterfaceService.interface_config
		)
	)


func _on_reduce_motion_toggled(is_reduced: bool) -> void:
	InterfaceService.apply_settings(InterfaceService.get_settings().with_reduce_motion(is_reduced))
	_save()


## Nach dem Zuzoomen: verstecken, außer es wurde inzwischen wieder geöffnet.
func _hide_after_close() -> void:
	if not _is_open:
		visible = false


func _on_muted_toggled(is_muted: bool) -> void:
	AudioService.apply_settings(AudioService.get_settings().with_muted(is_muted))
	_save()


func _on_defaults_pressed() -> void:
	var default_settings := AudioService.get_default_settings()
	AudioService.apply_settings(default_settings.with_muted(AudioService.get_settings().is_muted))
	InterfaceService.apply_settings(InterfaceService.get_default_settings())
	_show_settings(AudioService.get_settings())
	_save()


## Speichert Lautstärken und UI-Größe; ein Fehler wird geloggt und im Fenster gemeldet.
func _save() -> void:
	_error_label.text = ui_config.save_failed_text
	_error_label.visible = false
	for outcome: Outcome in [AudioService.save_settings(), InterfaceService.save_settings()]:
		if outcome.is_ok:
			continue
		_error_label.visible = true
		push_error("%s: Einstellungen nicht gespeichert. %s" % [outcome.code, outcome.message])
