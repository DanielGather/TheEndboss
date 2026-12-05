class_name VocationCard
extends UiTile
## Eine große Bildkarte der Auswahl (PRD Berufungen und Passivbaum 4.5): Zeichen (`VocationEmblem`),
## Name, Satz der Berufung und die zwei Kernregeln in je einem Satz. Klick, Enter oder Leertaste
## lösen `activated` aus (`UiTile`); die gewählte Karte trägt einen Rand und Schein in ihrer
## Akzentfarbe. Text bleibt in der Textfarbe des Themes (Kontrast), die Akzentfarbe ist nur Schein.

var vocation: VocationDef = null

var _config: VocationUiConfig = null
var _is_selected: bool = false
var _emblem: VocationEmblem = VocationEmblem.new()
var _badge: Label = Label.new()


## Baut die Karte für diese Berufung.
func setup(shown_vocation: VocationDef, config: VocationUiConfig) -> void:
	vocation = shown_vocation
	_config = config
	name = "Card_%s" % vocation.id
	custom_minimum_size.x = config.card_min_size.x
	# Sechs Karten teilen sich die Breite (PRD Zauber2 Etappe 6): schmal bei großer UI, breiter,
	# wenn Platz ist.
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var margin := MarginContainer.new()
	margin.theme_type_variation = &"UpgradeCardContentMargin"
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(margin)
	var column := VBoxContainer.new()
	column.theme_type_variation = &"WideGapVBox"
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(column)
	_badge.text = config.current_badge_text
	_badge.theme_type_variation = &"BadgeLabel"
	_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_badge.visible = false
	column.add_child(_badge)
	_emblem.custom_minimum_size = Vector2.ONE * config.emblem_size_px
	_emblem.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_emblem.show_vocation(vocation)
	column.add_child(_emblem)
	column.add_child(_label(vocation.display_name, &"DetailTitleLabel", true))
	column.add_child(_label(vocation.description, &"", true))
	column.add_child(_label(config.core_rules_heading_text, &"DimLabel", false))
	for node_def in vocation.nodes:
		if node_def != null and node_def.is_core:
			column.add_child(
				_label(
					config.core_rule_format.format(
						{"name": node_def.display_name, "summary": node_def.get_summary()}
					),
					&"",
					false
				)
			)
	custom_minimum_size.y = config.card_min_size.y
	hover_changed.connect(func(_is_hovered: bool) -> void: _apply_frame())
	_apply_frame()


## Markiert die Karte als gewählt (Rand und Schein in der Akzentfarbe).
func set_selected(is_selected: bool) -> void:
	_is_selected = is_selected
	_apply_frame()


func is_selected() -> bool:
	return _is_selected


## Zeigt die Marke „Aktuell“ (beim Wechsel die heutige Berufung).
func set_current(is_current: bool) -> void:
	_badge.visible = is_current


## Der ganze Text der Karte (für Tests und Vorlesen).
func get_text() -> String:
	var texts: PackedStringArray = []
	for label: Label in find_children("*", "Label", true, false):
		if label.visible:
			texts.append(label.text)
	return "\n".join(texts)


func _label(text: String, variation: StringName, centered: bool) -> Label:
	var label := Label.new()
	label.text = text
	label.theme_type_variation = variation
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if centered:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return label


func _apply_frame() -> void:
	if _config == null:
		return
	var frame := StyleBoxFlat.new()
	frame.bg_color = _config.card_color
	frame.set_corner_radius_all(_config.card_corner_px)
	var border := _config.selected_border_px if _is_selected else _config.card_border_px
	frame.set_border_width_all(border)
	var is_lit := _is_selected or is_hovered()
	frame.border_color = vocation.accent_color if is_lit else _config.card_border_color
	if _is_selected:
		frame.shadow_color = Color(vocation.accent_color, 0.55)
		frame.shadow_size = _config.selected_glow_px
	add_theme_stylebox_override(&"panel", frame)
