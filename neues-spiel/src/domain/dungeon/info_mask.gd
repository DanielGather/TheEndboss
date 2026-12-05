class_name InfoMask
extends RefCounted
## Verdeckt Namen von gesperrten Inhalten in einer Info-Box (Enzyklopädie: kein Spoiler). Reine
## Funktion (Regel 5).

## Der erste Platzhalter für Namen, die lesbar bleiben (U+E000, privater Bereich von Unicode).
const FIRST_KEPT_TOKEN: int = 0xE000


## Derselbe Inhalt, jeder dieser Namen durch `hidden_text` ersetzt (auch im Titel, in Überschriften
## und Tooltips). Von einem Abschnitt, der genau nach einem `closed_headings` heißt, bleibt nur
## `hidden_text`. `kept_names` bleiben ganz lesbar, auch wenn ein verdeckter Name in ihnen steckt
## (die Berufung „Blutmagier“ neben der noch ungefundenen Rune „Blutmagie“).
static func apply(
	data: DungeonInfoData,
	hidden_names: Array[String],
	hidden_text: String,
	closed_headings: Array[String] = [],
	kept_names: Array[String] = []
) -> DungeonInfoData:
	var masked := DungeonInfoData.new()
	masked.title = _mask(data.title, hidden_names, hidden_text, kept_names)
	for section in data.sections:
		if closed_headings.has(section.heading):
			var closed := InfoSection.create(hidden_text, section.category)
			closed.add(InfoLine.create(hidden_text))
			masked.add_section(closed)
			continue
		var masked_section := InfoSection.create(
			_mask(section.heading, hidden_names, hidden_text, kept_names), section.category
		)
		if section.has_heading_color:
			masked_section.with_heading_color(section.heading_color)
		for line in section.lines:
			masked_section.add(_mask_line(line, hidden_names, hidden_text, kept_names))
		masked.add_section(masked_section)
	return masked


static func _mask_line(
	line: InfoLine, hidden_names: Array[String], hidden_text: String, kept_names: Array[String]
) -> InfoLine:
	var masked := InfoLine.create(
		_mask(line.text, hidden_names, hidden_text, kept_names), line.tone
	)
	masked.with_tooltip(_mask(line.tooltip, hidden_names, hidden_text, kept_names)).with_icon(
		line.icon_ref
	)
	if not line.key_text.is_empty():
		masked.with_key(
			line.key_text, _mask(line.key_effect, hidden_names, hidden_text, kept_names)
		)
	if line.has_swatch:
		masked.with_swatch(line.swatch_color)
	if line.has_color:
		masked.with_color(line.color)
	return masked


## Ersetzt die verdeckten Namen; die bleibenden stehen solange hinter Platzhaltern.
static func _mask(
	text: String, hidden_names: Array[String], hidden_text: String, kept_names: Array[String]
) -> String:
	var masked := text
	for kept_index in kept_names.size():
		masked = masked.replace(kept_names[kept_index], char(FIRST_KEPT_TOKEN + kept_index))
	for hidden_name in hidden_names:
		masked = masked.replace(hidden_name, hidden_text)
	for kept_index in kept_names.size():
		masked = masked.replace(char(FIRST_KEPT_TOKEN + kept_index), kept_names[kept_index])
	return masked
