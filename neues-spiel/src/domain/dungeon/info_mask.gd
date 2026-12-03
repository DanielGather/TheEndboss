class_name InfoMask
extends RefCounted
## Verdeckt Namen von gesperrten Inhalten in einer Info-Box (Enzyklopädie: kein Spoiler). Reine
## Funktion (Regel 5).


## Derselbe Inhalt, jeder dieser Namen durch `hidden_text` ersetzt (auch im Titel, in Überschriften
## und Tooltips). Von einem Abschnitt, der genau nach einem `closed_headings` heißt, bleibt nur
## `hidden_text`.
static func apply(
	data: DungeonInfoData,
	hidden_names: Array[String],
	hidden_text: String,
	closed_headings: Array[String] = []
) -> DungeonInfoData:
	var masked := DungeonInfoData.new()
	masked.title = _mask(data.title, hidden_names, hidden_text)
	for section in data.sections:
		if closed_headings.has(section.heading):
			var closed := InfoSection.create(hidden_text, section.category)
			closed.add(InfoLine.create(hidden_text))
			masked.add_section(closed)
			continue
		var masked_section := InfoSection.create(
			_mask(section.heading, hidden_names, hidden_text), section.category
		)
		if section.has_heading_color:
			masked_section.with_heading_color(section.heading_color)
		for line in section.lines:
			masked_section.add(_mask_line(line, hidden_names, hidden_text))
		masked.add_section(masked_section)
	return masked


static func _mask_line(
	line: InfoLine, hidden_names: Array[String], hidden_text: String
) -> InfoLine:
	var masked := InfoLine.create(_mask(line.text, hidden_names, hidden_text), line.tone)
	masked.with_tooltip(_mask(line.tooltip, hidden_names, hidden_text)).with_icon(line.icon_ref)
	if not line.key_text.is_empty():
		masked.with_key(line.key_text, _mask(line.key_effect, hidden_names, hidden_text))
	if line.has_swatch:
		masked.with_swatch(line.swatch_color)
	if line.has_color:
		masked.with_color(line.color)
	return masked


static func _mask(text: String, hidden_names: Array[String], hidden_text: String) -> String:
	var masked := text
	for hidden_name in hidden_names:
		masked = masked.replace(hidden_name, hidden_text)
	return masked
