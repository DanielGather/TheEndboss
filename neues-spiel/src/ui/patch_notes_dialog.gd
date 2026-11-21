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

## Der Dialog wurde geschlossen (Knopf oder Esc).
signal closed

## Texte und Maße.
@export var ui_config: PatchNotesUiConfig

var _is_open: bool = false

@onready var _dimmer: Control = %Dimmer
@onready var _panel: TitledPanel = %Panel
@onready var _text: RichTextLabel = %Text
@onready var _close_button: Button = %CloseButton


func _ready() -> void:
	visible = false
	_text.custom_minimum_size = Vector2(ui_config.text_width_px, ui_config.text_height_px)
	_close_button.text = ui_config.close_button
	_close_button.pressed.connect(close)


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
	return _panel.title


## Der Text der Liste ohne Formatierung.
func get_text() -> String:
	return _text.get_parsed_text()


## Esc schließt den Dialog, solange er offen ist.
func _unhandled_input(event: InputEvent) -> void:
	if not _is_open or not event.is_action_pressed(&"ui_cancel"):
		return
	get_viewport().set_input_as_handled()
	close()


## Der Text als BBCode: je Abschnitt eine fette Überschrift mit Version und Datum, darunter die
## Stichpunkte als Liste. Eckige Klammern in den Stichpunkten werden unschädlich gemacht, damit ein
## "[" in den Notizen nie als Formatierung gilt. Ohne Abschnitte steht der Hinweistext da.
func build_bbcode(entries: Array[ChangelogEntry]) -> String:
	if entries.is_empty():
		return _escape(ui_config.empty_text)
	var parts: Array[String] = []
	for entry in entries:
		var heading := ui_config.entry_heading_format.format(
			{"version": entry.version, "date": entry.date_text}
		)
		parts.append(
			(
				"[font_size=%d][b]%s[/b][/font_size]"
				% [ui_config.heading_font_size_px, _escape(heading)]
			)
		)
		var bullet_lines: Array[String] = []
		for line in entry.lines:
			bullet_lines.append(_escape(line))
		parts.append("[ul]\n%s\n[/ul]" % "\n".join(bullet_lines))
	return "\n".join(parts)


func _open(title: String, entries: Array[ChangelogEntry]) -> void:
	_panel.title = title
	_text.text = build_bbcode(entries)
	_text.scroll_to_line(0)
	visible = true
	_is_open = true
	UiMotion.pop_in(_panel, _dimmer)
	AudioService.play(SoundEvent.Id.UI_POP)
	_close_button.grab_focus()


## Nach dem Zuzoomen: verstecken, außer er wurde inzwischen wieder geöffnet.
func _hide_after_close() -> void:
	if not _is_open:
		visible = false


func _escape(text: String) -> String:
	return text.replace("[", "[lb]")
