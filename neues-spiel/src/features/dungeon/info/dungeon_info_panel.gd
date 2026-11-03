class_name DungeonInfoPanel
extends PanelContainer
## Die Dungeon-Info-Box (PRD Fähigkeiten-Upgrades 11): Titel und die Abschnitte aus
## `DungeonInfoData`, als Tooltip beim Darüberfahren, angepinnt im Popup und im Pausenmenü. Eine
## Szene für alle drei Orte. Sie zeigt nur an, was der `DungeonInfoBuilder` baut: Nachteile in
## gedämpftem Orange, Verbesserungen in Grün, Affixe mit Farbpunkt, Items mit Symbol. Ein
## einklappbarer Abschnitt (die möglichen Upgrades) startet eingeklappt.

## Die Texte, Maße und Farben der Box.
@export var texts: DungeonInfoUiConfig
## Die Symbole der Items (`ItemDef.icon_ref`).
@export var item_icon_config: ItemIconConfig

@onready var _title_label: Label = %TitleLabel
@onready var _sections: VBoxContainer = %Sections


func _ready() -> void:
	custom_minimum_size.x = texts.panel_width_px


## Zeigt diesen Inhalt (ersetzt den alten).
func show_info(data: DungeonInfoData) -> void:
	_title_label.text = data.title
	for old_section in _sections.get_children():
		_sections.remove_child(old_section)
		old_section.queue_free()
	for section in data.sections:
		_sections.add_child(_build_section(section))


## Die Überschriften der Abschnitte von oben nach unten (zum Prüfen).
func get_section_headings() -> Array[String]:
	var headings: Array[String] = []
	for section_box in _sections.get_children():
		headings.append(str(section_box.get_meta(&"heading")))
	return headings


## Die Zeilen eines Abschnitts als Text (zum Prüfen).
func get_line_texts(heading: String) -> Array[String]:
	var line_texts: Array[String] = []
	for section_box in _sections.get_children():
		if str(section_box.get_meta(&"heading")) != heading:
			continue
		for row in (section_box.get_meta(&"lines") as VBoxContainer).get_children():
			line_texts.append((row.get_node("Text") as Label).text)
	return line_texts


## Ist der einklappbare Abschnitt dieser Überschrift gerade aufgeklappt (zum Prüfen)?
func is_section_expanded(heading: String) -> bool:
	for section_box in _sections.get_children():
		if str(section_box.get_meta(&"heading")) == heading:
			return (section_box.get_meta(&"lines") as VBoxContainer).visible
	return false


## Der Knopf, der den Abschnitt ein- oder ausklappt (zum Prüfen und Bedienen), oder `null`.
func find_toggle_button(heading: String) -> Button:
	for section_box in _sections.get_children():
		if str(section_box.get_meta(&"heading")) != heading:
			continue
		return (
			section_box.get_meta(&"toggle") as Button if section_box.has_meta(&"toggle") else null
		)
	return null


func _build_section(section: InfoSection) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.set_meta(&"heading", section.heading)
	box.theme_type_variation = &"TightVBox"
	var lines_box := VBoxContainer.new()
	lines_box.theme_type_variation = &"TightVBox"
	for line in section.lines:
		lines_box.add_child(_build_row(line))
	box.set_meta(&"lines", lines_box)
	if section.is_collapsible:
		var toggle := Button.new()
		toggle.text = texts.upgrades_show_text
		toggle.theme_type_variation = &"SecondaryButton"
		toggle.alignment = HORIZONTAL_ALIGNMENT_LEFT
		toggle.pressed.connect(_on_toggle_pressed.bind(toggle, lines_box))
		box.set_meta(&"toggle", toggle)
		box.add_child(toggle)
		lines_box.visible = false
	else:
		var heading_label := Label.new()
		heading_label.text = section.heading
		heading_label.theme_type_variation = &"SectionHeadingLabel"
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
	var label := Label.new()
	label.name = "Text"
	label.text = line.text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_label(label, line.tone)
	row.add_child(label)
	return row


func _style_label(label: Label, tone: InfoLine.Tone) -> void:
	match tone:
		InfoLine.Tone.WORSE:
			label.add_theme_color_override(&"font_color", texts.worse_color)
		InfoLine.Tone.BETTER:
			label.add_theme_color_override(&"font_color", texts.better_color)
		InfoLine.Tone.SUBHEADING:
			label.theme_type_variation = &"AccentLabel"


func _find_icon(line: InfoLine) -> Texture2D:
	if line.icon_ref.is_empty() or item_icon_config == null:
		return null
	return item_icon_config.get_texture(line.icon_ref)


func _on_toggle_pressed(toggle: Button, lines_box: VBoxContainer) -> void:
	lines_box.visible = not lines_box.visible
	toggle.text = texts.upgrades_hide_text if lines_box.visible else texts.upgrades_show_text
