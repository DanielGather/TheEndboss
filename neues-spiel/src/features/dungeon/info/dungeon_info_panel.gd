class_name DungeonInfoPanel
extends PanelContainer
## Die Dungeon-Info-Box (PRD Fähigkeiten-Upgrades 11): Titel und die Abschnitte aus
## `DungeonInfoData`, als Tooltip beim Darüberfahren, angepinnt im Popup und im Pausenmenü. Eine
## Szene für alle drei Orte. Sie zeigt nur an, was der `DungeonInfoBuilder` baut: Nachteile in
## gedämpftem Orange, Verbesserungen in Grün, Affixe mit Farbpunkt, Items mit Symbol.

## Die Texte, Maße und Farben der Box.
@export var texts: DungeonInfoUiConfig
## Die Symbole der Items (`ItemDef.icon_ref`).
@export var item_icon_config: ItemIconConfig

## Breit: Die Abschnitte sind breiter und stehen in `column_count` Spalten (großes Fenster der
## Dungeon-Regeln). Sonst stehen sie untereinander (Tooltip).
var is_wide: bool = false
## Wie viele Spalten das breite Fenster hat (mindestens 1).
var column_count: int = 1
## Zeigt den Titel über den Abschnitten (aus im Detailfenster der Boss-Auswahl, dort steht der
## Name schon im Kopf).
var show_title: bool = true

var _section_boxes: Array[VBoxContainer] = []

@onready var _title_label: Label = %TitleLabel
@onready var _sections: HBoxContainer = %Sections


func _ready() -> void:
	custom_minimum_size.x = texts.panel_width_px


## Zeigt diesen Inhalt (ersetzt den alten); `categories` wählt die Seiten, leer = alle.
func show_info(data: DungeonInfoData, categories: Array[InfoSection.Category] = []) -> void:
	_title_label.text = data.title
	_title_label.visible = show_title
	for old_column in _sections.get_children():
		_sections.remove_child(old_column)
		old_column.queue_free()
	_section_boxes.clear()
	var columns: Array[VBoxContainer] = []
	var column_heights: Array[float] = []
	for column_index in column_count if is_wide else 1:
		var column := VBoxContainer.new()
		column.theme_type_variation = &"WideGapVBox"
		column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_sections.add_child(column)
		columns.append(column)
		column_heights.append(0.0)
	# Jeder Abschnitt kommt in die bisher kürzeste Spalte, damit die Spalten ähnlich lang werden.
	for section in data.get_sections(categories):
		var section_box := _build_section(section)
		var shortest := column_heights.find(column_heights.min())
		columns[shortest].add_child(section_box)
		column_heights[shortest] += _estimate_height(section)
		_section_boxes.append(section_box)


## Die Überschriften der Abschnitte von oben nach unten (zum Prüfen).
func get_section_headings() -> Array[String]:
	var headings: Array[String] = []
	for section_box in _section_boxes:
		headings.append(str(section_box.get_meta(&"heading")))
	return headings


## Der Kasten eines Abschnitts mit dieser Überschrift (zum Prüfen), oder `null`.
func find_section_box(heading: String) -> VBoxContainer:
	for section_box in _section_boxes:
		if str(section_box.get_meta(&"heading")) == heading:
			return section_box
	return null


## Die Zeilen eines Abschnitts als Text (zum Prüfen).
func get_line_texts(heading: String) -> Array[String]:
	var line_texts: Array[String] = []
	for section_box in _section_boxes:
		if str(section_box.get_meta(&"heading")) != heading:
			continue
		for row in (section_box.get_meta(&"lines") as VBoxContainer).get_children():
			line_texts.append((row.get_node("Text") as Label).text)
	return line_texts


func _build_section(section: InfoSection) -> VBoxContainer:
	var box := VBoxContainer.new()
	if not is_wide:
		box.custom_minimum_size.x = _get_section_width()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.set_meta(&"heading", section.heading)
	box.theme_type_variation = &"TightVBox"
	var lines_box := VBoxContainer.new()
	lines_box.theme_type_variation = &"TightVBox"
	for line in section.lines:
		lines_box.add_child(_build_row(line))
	box.set_meta(&"lines", lines_box)
	var heading_label := Label.new()
	heading_label.text = section.heading
	heading_label.theme_type_variation = &"SectionHeadingLabel"
	if section.has_heading_color:
		heading_label.add_theme_color_override(&"font_color", section.heading_color)
	box.add_child(heading_label)
	box.add_child(lines_box)
	return box


func _build_row(line: InfoLine) -> HBoxContainer:
	var row := HBoxContainer.new()
	if line.has_swatch:
		var swatch := ColorRect.new()
		swatch.color = line.swatch_color
		swatch.custom_minimum_size = Vector2.ONE * texts.swatch_size_px
		swatch.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(swatch)
	var icon_texture := _find_icon(line)
	if icon_texture != null:
		var icon := TextureRect.new()
		icon.texture = icon_texture
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.custom_minimum_size = Vector2.ONE * texts.icon_size_px
		row.add_child(icon)
	if not line.key_text.is_empty():
		row.add_child(_build_key_cell(line.key_text))
	var label := Label.new()
	label.name = "Text"
	label.text = line.text if line.key_text.is_empty() else line.key_effect
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_label(label, line.tone)
	if line.has_color:
		label.add_theme_color_override(&"font_color", line.color)
	row.add_child(label)
	if not line.tooltip.is_empty():
		row.add_child(_build_term_marker(line.tooltip))
	return row


## Die Taste einer Zeile der Steuerung als Plakette in einer Spalte fester Breite (P16).
func _build_key_cell(key_text: String) -> HBoxContainer:
	var cell := HBoxContainer.new()
	cell.name = "Key"
	cell.custom_minimum_size.x = texts.key_column_width_px
	var cap := Label.new()
	cap.text = key_text
	cap.theme_type_variation = &"KeyCapLabel"
	cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cap.custom_minimum_size.x = texts.key_cap_min_width_px
	cap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	cell.add_child(cap)
	return cell


## Das kleine "i" hinter einer Zeile: Beim Darüberfahren erklärt der Tooltip den Begriff.
func _build_term_marker(tooltip_text: String) -> Label:
	var marker := Label.new()
	marker.name = "Marker"
	marker.text = texts.term_marker_text
	marker.tooltip_text = tooltip_text
	marker.mouse_filter = Control.MOUSE_FILTER_STOP
	marker.mouse_default_cursor_shape = Control.CURSOR_HELP
	marker.theme_type_variation = &"AccentLabel"
	marker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	marker.custom_minimum_size = Vector2.ONE * texts.icon_size_px
	marker.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	return marker


## Das "i" der Zeile mit diesem Text (zum Prüfen), oder `null`.
func find_term_marker(line_text: String) -> Label:
	for section_box in _section_boxes:
		for row in (section_box.get_meta(&"lines") as VBoxContainer).get_children():
			if (row.get_node("Text") as Label).text == line_text:
				return row.get_node_or_null("Marker") as Label
	return null


## Grobe Höhe eines Abschnitts in Zeilen: Überschrift plus die Zeilen mit ihren Umbrüchen.
func _estimate_height(section: InfoSection) -> float:
	var characters_per_line := maxf(_get_section_width() / 13.0, 1.0)
	var height := 2.0
	for line in section.lines:
		height += ceilf(line.text.length() / characters_per_line)
	return height


func _get_section_width() -> int:
	return texts.wide_section_width_px if is_wide else texts.panel_width_px - 32


func _style_label(label: Label, tone: InfoLine.Tone) -> void:
	match tone:
		InfoLine.Tone.WORSE:
			label.add_theme_color_override(&"font_color", texts.worse_color)
		InfoLine.Tone.BETTER:
			label.add_theme_color_override(&"font_color", texts.better_color)


func _find_icon(line: InfoLine) -> Texture2D:
	if line.icon_ref.is_empty() or item_icon_config == null:
		return null
	return item_icon_config.get_texture(line.icon_ref)
