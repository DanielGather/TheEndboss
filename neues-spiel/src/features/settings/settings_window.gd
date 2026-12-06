class_name SettingsWindow
extends Control
## Das Einstellungen-Fenster (PRD Sound-System 3): ein Rahmen über dem abgedunkelten Spiel mit dem
## Abschnitt "Ton": vier Regler (Gesamt, Ambiente, Effekte, Oberfläche, 0 bis 100 % in
## Fünferschritten) mit Prozentanzeige, dem Schalter "Ton aus" und den Knöpfen "Standard" und
## "Schließen". Darunter der Abschnitt "Darstellung" mit dem Regler "UI-Größe" (PRD
## UI-Überarbeitung 3; Grenzen und Schritte aus der `InterfaceConfig`). Die UI-Größe wirkt erst
## beim Loslassen, sonst wüchse der Regler unter der Maus; Pfeiltasten wirken sofort. Dazu der
## Schalter "Animationen reduzieren". Das Fenster zoomt weich auf und zu (`UiMotion`): Es gilt
## sofort als geschlossen und verschwindet erst nach dem Zuzoomen. Dazu „Blitzen verringern“ (PRD
## Elemente und Zustände 6.5): dämpft Lichtblitze und Lichter im Kampf.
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
##
## PRD GUI-Untermenüs P17: Kopfzeile mit Titel links und Enzyklopädie-Knopf rechts („Erste
## Schritte“, dort steht die Steuerung); der Abschnitt „Steuerung“ verweist dorthin, eine eigene
## Tastenbelegung gibt es nicht. „Standard“ fragt erst kurz nach (die Knopfzeile weicht der Frage,
## Fokus auf „Abbrechen“); Esc bricht die Frage ab, sonst schließt es das Fenster.
##
## PRD Damage-Meter A5: „Position zurücksetzen“ im Abschnitt „Darstellung“ setzt das Live-Meter an
## seine Startlage (oben rechts, Sichtbarkeit bleibt) und speichert sofort; „Standard“ lässt das
## Meter, wo es ist.

## Das Fenster wurde geschlossen (Knopf oder Esc).
signal closed
## Der Spieler will diese Seite der Enzyklopädie lesen; das Fenster hat sich schon geschlossen.
signal encyclopedia_requested(page: InfoSection.Category, subject_id: String)

## Texte und Maße.
@export var ui_config: SettingsUiConfig
## Startlage des Damage-Meters und Text des Knopfs „Position zurücksetzen“.
@export var damage_meter_config: DamageMeterConfig
## Zeigt den Enzyklopädie-Knopf. Aus im Pausenmenü der Läufe: Dort lässt sich die Enzyklopädie
## nicht öffnen, der Verweis im Abschnitt „Steuerung“ bleibt als Text.
@export var shows_encyclopedia: bool = true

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
@onready var _title_label: Label = %TitleLabel
@onready var _encyclopedia_button: EncyclopediaButton = %EncyclopediaButton
@onready var _section_label: Label = %SectionLabel
@onready var _rows: VBoxContainer = %Rows
@onready var _muted_check: CheckButton = %MutedCheck
@onready var _display_section_label: Label = %DisplaySectionLabel
@onready var _display_rows: VBoxContainer = %DisplayRows
@onready var _reduce_motion_check: CheckButton = %ReduceMotionCheck
@onready var _reduce_flashing_check: CheckButton = %ReduceFlashingCheck
@onready var _reset_meter_button: Button = %ResetMeterButton
@onready var _controls_section_label: Label = %ControlsSectionLabel
@onready var _controls_hint_label: Label = %ControlsHintLabel
@onready var _error_label: Label = %ErrorLabel
@onready var _defaults_button: Button = %DefaultsButton
@onready var _close_button: Button = %CloseButton
@onready var _buttons: HBoxContainer = %Buttons
@onready var _defaults_question_box: VBoxContainer = %DefaultsQuestionBox
@onready var _defaults_question_label: Label = %DefaultsQuestionLabel
@onready var _defaults_confirm_button: Button = %DefaultsConfirmButton
@onready var _defaults_cancel_button: Button = %DefaultsCancelButton


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_title_label.text = ui_config.title
	_encyclopedia_button.visible = shows_encyclopedia
	_encyclopedia_button.page_requested.connect(_on_encyclopedia_page_requested)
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
	_reduce_flashing_check.text = ui_config.reduce_flashing_label
	_reduce_flashing_check.toggled.connect(_on_reduce_flashing_toggled)
	_reset_meter_button.text = damage_meter_config.reset_position_text
	_reset_meter_button.pressed.connect(_on_reset_meter_pressed)
	_controls_section_label.text = ui_config.controls_section_title
	_controls_hint_label.text = ui_config.controls_hint
	_defaults_question_label.text = ui_config.defaults_question
	_defaults_confirm_button.text = ui_config.defaults_confirm_button
	_defaults_cancel_button.text = ui_config.defaults_cancel_button
	_defaults_confirm_button.pressed.connect(_on_defaults_confirmed)
	_defaults_cancel_button.pressed.connect(_end_defaults_question)
	_show_defaults_question(false)
	_muted_check.toggled.connect(_on_muted_toggled)
	_defaults_button.pressed.connect(_on_defaults_pressed)
	_close_button.pressed.connect(close)


## Zeigt das Fenster mit den aktuellen Lautstärken; der erste Regler hat den Fokus.
func open() -> void:
	_show_settings(AudioService.get_settings())
	_is_scale_dragging = false
	_error_label.visible = false
	_show_defaults_question(false)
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
	_show_defaults_question(false)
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


func get_reduce_flashing_check() -> CheckButton:
	return _reduce_flashing_check


func get_muted_check() -> CheckButton:
	return _muted_check


func get_defaults_button() -> Button:
	return _defaults_button


func get_close_button() -> Button:
	return _close_button


func get_encyclopedia_button() -> EncyclopediaButton:
	return _encyclopedia_button


func get_defaults_confirm_button() -> Button:
	return _defaults_confirm_button


func get_defaults_cancel_button() -> Button:
	return _defaults_cancel_button


## Die Rückfrage zu „Standard“ ist zu sehen.
func is_asking_for_defaults() -> bool:
	return _defaults_question_box.visible


## Die Überschriften der Abschnitte von oben nach unten.
func get_section_titles() -> Array[String]:
	var titles: Array[String] = []
	for label: Label in [_section_label, _display_section_label, _controls_section_label]:
		titles.append(label.text)
	return titles


## Die Meldung über einen Speicherfehler, oder leer, wenn keine zu sehen ist.
func get_error_text() -> String:
	return _error_label.text if _error_label.visible else ""


## Esc bricht eine offene Rückfrage ab, sonst schließt es das Fenster, solange es offen ist.
func _unhandled_input(event: InputEvent) -> void:
	if not _is_open or not event.is_action_pressed(&"ui_cancel"):
		return
	get_viewport().set_input_as_handled()
	if is_asking_for_defaults():
		_end_defaults_question()
		return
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
	_reduce_flashing_check.set_pressed_no_signal(InterfaceService.is_flashing_reduced())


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


func _on_reduce_flashing_toggled(is_reduced: bool) -> void:
	InterfaceService.apply_settings(
		InterfaceService.get_settings().with_reduce_flashing(is_reduced)
	)
	_save()


## Das Damage-Meter an seine Startlage (Sichtbarkeit bleibt); gespeichert wird sofort.
func _on_reset_meter_pressed() -> void:
	var current := InterfaceService.get_damage_meter_settings(damage_meter_config)
	var outcome := InterfaceService.apply_damage_meter_settings(
		current.with_anchor(damage_meter_config.default_anchor)
	)
	_error_label.text = ui_config.save_failed_text
	_error_label.visible = not outcome.is_ok
	if not outcome.is_ok:
		push_error(
			"%s: Lage des Damage-Meters nicht gespeichert. %s" % [outcome.code, outcome.message]
		)


## Nach dem Zuzoomen: verstecken, außer es wurde inzwischen wieder geöffnet.
func _hide_after_close() -> void:
	if not _is_open:
		visible = false


func _on_muted_toggled(is_muted: bool) -> void:
	AudioService.apply_settings(AudioService.get_settings().with_muted(is_muted))
	_save()


## „Standard“ fragt erst nach; der Fokus liegt auf „Abbrechen“, damit Enter nichts zurücksetzt.
func _on_defaults_pressed() -> void:
	_show_defaults_question(true)
	_defaults_cancel_button.grab_focus()


func _end_defaults_question() -> void:
	_show_defaults_question(false)
	_defaults_button.grab_focus()


## Die Frage ersetzt die Knopfzeile, damit das Fenster nicht springt.
func _show_defaults_question(is_asking: bool) -> void:
	_defaults_question_box.visible = is_asking
	_buttons.visible = not is_asking


func _on_defaults_confirmed() -> void:
	_reset_to_defaults()
	_end_defaults_question()


func _on_encyclopedia_page_requested(page: InfoSection.Category, subject_id: String) -> void:
	close()
	encyclopedia_requested.emit(page, subject_id)


func _reset_to_defaults() -> void:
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
