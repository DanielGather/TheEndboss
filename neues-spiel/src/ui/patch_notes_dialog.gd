class_name PatchNotesDialog
extends Control
## Der Dialog mit den Patchnotes (neu, PRD Patchnotes im Spiel): ein Rahmen über dem abgedunkelten
## Spiel mit der Liste der Abschnitte (Version und Datum als Überschrift, darunter die Stichpunkte
## als Liste), scrollbar, und einem Knopf "OK". Zwei Gebrauchsweisen derselben Szene:
##   - `show_update`: nach einem Update, "Neu in Version X", mit den Abschnitten seit der letzten
##     gesehenen Version;
##   - `show_all`: ein Klick auf die Versionsnummer, "Patchnotes", mit allen Abschnitten.
## "OK" und Esc schließen und melden `closed`. Er zoomt wie `UiModal` weich auf und zu (PRD
## UI-Überarbeitung 5.6) und gilt beim Schließen sofort als zu.
##
## Ein Baustein: Er kennt weder `GameState` noch Adapter. Er zeigt, was er bekommt, und entscheidet
## nichts; wann er erscheint und was danach gemerkt wird, regelt die Hauptszene.
##
## PRD GUI-Untermenüs P18: Kopfzeile mit Titel links und Enzyklopädie-Knopf rechts („Erste
## Schritte“, eine eigene Seite zu den Patchnotes gibt es nicht); die Versionen stehen als
## Abschnitte mit Abstand, die neueste oben in Akzentfarbe mit „Neueste Version“. „OK“ steht unten
## rechts und hat den Fokus (Enter schließt); Pfeil hoch/runter, Bild-auf/-ab und Pos1/Ende
## scrollen den Text, auch wenn der Fokus auf einem Knopf liegt.

## Der Dialog wurde geschlossen (Knopf oder Esc).
signal closed
## Der Spieler will diese Seite der Enzyklopädie lesen; der Dialog hat sich schon geschlossen.
signal encyclopedia_requested(page: InfoSection.Category, subject_id: String)

## Texte und Maße.
@export var ui_config: PatchNotesUiConfig

var _is_open: bool = false

@onready var _dimmer: Control = %Dimmer
@onready var _panel: TitledPanel = %Panel
@onready var _title_label: Label = %TitleLabel
@onready var _encyclopedia_button: EncyclopediaButton = %EncyclopediaButton
@onready var _text: RichTextLabel = %Text
@onready var _close_button: Button = %CloseButton


func _ready() -> void:
	visible = false
	_text.custom_minimum_size = Vector2(ui_config.text_width_px, ui_config.text_height_px)
	_close_button.text = ui_config.close_button
	_close_button.pressed.connect(close)
	_encyclopedia_button.page_requested.connect(_on_encyclopedia_page_requested)


## Zeigt die Neuerungen nach einem Update ("Neu in Version X").
func show_update(entries: Array[ChangelogEntry], current_version: String) -> void:
	_open(ui_config.update_title_format.format({"version": current_version}), entries)


## Zeigt alle Patchnotes.
func show_all(entries: Array[ChangelogEntry]) -> void:
	_open(ui_config.all_title, entries)


func close() -> void:
	if not _is_open:
		return
	_is_open = false
	UiMotion.pop_out(_panel, _dimmer, _hide_after_close)
	AudioService.play(SoundEvent.Id.UI_POP)
	closed.emit()


func is_open() -> bool:
	return _is_open


## Die Überschrift des Rahmens, wie sie angezeigt wird.
func get_title() -> String:
	return _title_label.text


func get_encyclopedia_button() -> EncyclopediaButton:
	return _encyclopedia_button


## Der Text der Liste ohne Formatierung.
func get_text() -> String:
	return _text.get_parsed_text()


## Esc schließt den Dialog, solange er offen ist.
func _unhandled_input(event: InputEvent) -> void:
	if not _is_open or not event.is_action_pressed(&"ui_cancel"):
		return
	get_viewport().set_input_as_handled()
	close()


## Scrolltasten bewegen den Text, solange der Dialog offen ist. In `_input`, also vor der
## Fokus-Navigation: Sonst würden Pfeil hoch/runter den Fokus auf Knöpfe hinter dem Dialog setzen,
## und mit dem Fokus im Text scrollte er doppelt.
func _input(event: InputEvent) -> void:
	if not _is_open:
		return
	var scroll_bar := _text.get_v_scroll_bar()
	var target := scroll_bar.value
	if event.is_action_pressed(&"ui_down", true):
		target += ui_config.scroll_step_px
	elif event.is_action_pressed(&"ui_up", true):
		target -= ui_config.scroll_step_px
	elif event.is_action_pressed(&"ui_page_down", true):
		target += scroll_bar.page
	elif event.is_action_pressed(&"ui_page_up", true):
		target -= scroll_bar.page
	elif event.is_action_pressed(&"ui_end"):
		target = scroll_bar.max_value
	elif event.is_action_pressed(&"ui_home"):
		target = scroll_bar.min_value
	else:
		return
	get_viewport().set_input_as_handled()
	scroll_bar.value = target


## Der Text als BBCode: je Abschnitt eine fette Überschrift mit Version und Datum, darunter die
## Stichpunkte als Liste, zwischen den Abschnitten eine Leerzeile. Die erste (neueste) Überschrift
## steht in der Akzentfarbe des Themes (`AccentLabel`) mit dem Zusatz aus `newest_heading_format`.
## Eckige Klammern in den Stichpunkten werden unschädlich gemacht, damit ein "[" in den Notizen nie
## als Formatierung gilt. Ohne Abschnitte steht der Hinweistext da.
func build_bbcode(entries: Array[ChangelogEntry]) -> String:
	if entries.is_empty():
		return _escape(ui_config.empty_text)
	var sections: Array[String] = []
	for entry in entries:
		var heading := ui_config.entry_heading_format.format(
			{"version": entry.version, "date": entry.date_text}
		)
		var heading_bbcode := "[b]%s[/b]" % _escape(heading)
		if sections.is_empty():
			var accent := get_theme_color(&"font_color", &"AccentLabel")
			var newest_heading := ui_config.newest_heading_format.format({"heading": heading})
			heading_bbcode = (
				"[color=#%s][b]%s[/b][/color]" % [accent.to_html(false), _escape(newest_heading)]
			)
		var bullet_lines: Array[String] = []
		for line in entry.lines:
			bullet_lines.append(_escape(line))
		sections.append(
			(
				"[font_size=%d]%s[/font_size]\n[ul]\n%s\n[/ul]"
				% [ui_config.heading_font_size_px, heading_bbcode, "\n".join(bullet_lines)]
			)
		)
	return "\n\n".join(sections)


func _open(title: String, entries: Array[ChangelogEntry]) -> void:
	_title_label.text = title
	_text.text = build_bbcode(entries)
	_text.scroll_to_line(0)
	visible = true
	_is_open = true
	UiMotion.pop_in(_panel, _dimmer)
	AudioService.play(SoundEvent.Id.UI_POP)
	_close_button.grab_focus()


func _on_encyclopedia_page_requested(page: InfoSection.Category, subject_id: String) -> void:
	close()
	encyclopedia_requested.emit(page, subject_id)


## Nach dem Zuzoomen: verstecken, außer er wurde inzwischen wieder geöffnet.
func _hide_after_close() -> void:
	if not _is_open:
		visible = false


func _escape(text: String) -> String:
	return text.replace("[", "[lb]")
