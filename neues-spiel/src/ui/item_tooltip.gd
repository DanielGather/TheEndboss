class_name ItemTooltip
extends VBoxContainer
## Der Inhalt des Infokastens am Zeiger (ItemTooltip.tsx in TheIdle): Symbol und Name des Items, ab
## Stufe 1 die Stufe ("+2"), darunter seine Werte als `ItemStatList` oder "Keine Werte", wenn alle
## Werte einer Ausrüstung oder eines Schmuckstücks 0 sind. Ein neuer Wert taucht automatisch hier
## auf, weil `ItemStatList` über alle Charakterwerte geht (wie in der Schmiede).
##
## Feste Blöcke mit Linie dazwischen (PRD GUI-Untermenüs P1, Nachbesserung C): Kopf, Werte,
## Beschreibung, Eigenschaften (Stab-Eigenschaft, Qualität, Sockel, Rahmen, Tascheninhalt, mit Alt
## die Details) und Fuß (Verkaufswert in Goldfarbe, Bedienhinweise, „Alt halten“). Ein leerer Block
## fällt samt Linie weg. Zeilen, die breiter als `tooltip_max_width_px` wären, brechen um.
##
## Godot setzt den Baustein als Tooltip ein (`GridItemView._make_custom_tooltip`): Es legt ihn in
## ein Popup mit der Theme-Variante `TooltipPanel` (Rahmen und Hintergrund), bestimmt Größe und Ort
## und hält den Rand zum Fenster ein (`placeTooltip` der Referenz entfällt). Der Baustein kennt den
## `GameState` nicht und rechnet nichts: Er bekommt das Item und seine Werte (schon mit
## Qualität und Rahmenbonus, `CharacterStats.compute_item_stats`).

## Größe des Symbols und der Text ohne Werte.
@export var ui_config: InventoryGridUiConfig

var _item: ItemDef = null
var _item_stats: StatBlock = null
var _extra_lines: Array[String] = []
var _quality_look: QualityLook = null
var _extra_labels: Array[Label] = []
var _show_details: bool = false
var _detail_lines: Array[String] = []
var _is_details_held: bool = false
var _accent_line: String = ""
var _accent_color: Color = Color.WHITE
var _footer_lines: Array[String] = []
var _sale_line: String = ""
var _sale_color: Color = Color.WHITE
var _sale_label: Label = null
var _affix_lines: Array[GearAffixLine] = []

@onready var _icon: ItemIcon = %Icon
@onready var _name_label: Label = %NameLabel
@onready var _category_label: Label = %CategoryLabel
@onready var _description_label: Label = %DescriptionLabel
@onready var _stat_list: ItemStatList = %StatList
@onready var _affix_block: GearAffixBlock = %AffixBlock
@onready var _no_stats_label: Label = %NoStatsLabel
@onready var _stats_separator: HSeparator = %StatsSeparator
@onready var _description_separator: HSeparator = %DescriptionSeparator
@onready var _properties_separator: HSeparator = %PropertiesSeparator
@onready var _properties: VBoxContainer = %Properties
@onready var _footer_separator: HSeparator = %FooterSeparator
@onready var _footer: VBoxContainer = %Footer


func _ready() -> void:
	_icon.set_icon_size(ui_config.tooltip_icon_size_px)
	_no_stats_label.text = ui_config.no_stats_text
	_refresh()


## Zeigt dieses Item mit diesen Werten. Darf vor dem Einhängen in den Baum aufgerufen
## werden: `_make_custom_tooltip` füllt den Baustein, bevor Godot ihn einhängt.
## `extra_lines` sind weitere Zeilen unter den Werten (Rahmen: Boni und Füllstand, Item im Rahmen:
## der Rahmenbonus), siehe `FrameTooltipLines`. `quality_look` (null = Normal) setzt Name und Farbe
## mit der Stufe und stellt die Qualitäts-Zeilen (bei einem Kunstwerk mit Effekt) vor die anderen.
## `show_details` (Feature-Flag `inventory_labels`) fügt die Zeile "Kategorie · Größe" unter dem
## Namen und die Beschreibung des Items unter den Werten hinzu. `detail_lines` (und die des Looks)
## stehen nur, solange die Aktion `tooltip_details` (Alt) gehalten wird; sonst steht im Fuß der
## Hinweis darauf. `footer_lines` sind Bedienhinweise im Fuß, unter dem Verkaufswert.
func show_item(
	item: ItemDef,
	item_stats: StatBlock,
	extra_lines: Array[String] = [],
	quality_look: QualityLook = null,
	show_details: bool = false,
	detail_lines: Array[String] = [],
	footer_lines: Array[String] = []
) -> void:
	_item = item
	_footer_lines = footer_lines
	_detail_lines = detail_lines.duplicate()
	if quality_look != null:
		_detail_lines.append_array(quality_look.detail_lines)
	_show_details = show_details
	_item_stats = item_stats
	_extra_lines = extra_lines
	_quality_look = quality_look
	if is_node_ready():
		_refresh()


## Eine abgesetzte Zeile über den übrigen in dieser Farbe (die Eigenschaft eines Stabs in seiner
## Akzentfarbe); leer = keine. Vor `show_item` aufrufen.
func set_accent_line(text: String, color: Color) -> void:
	_accent_line = text
	_accent_color = color


## Die gewürfelten Werte des Stücks (`GearAffixLines`, PRD Item-Affixe 7): Grundwert abgesetzt
## oben, darunter die Affixe, je mit Tier und Bereich. Sie ersetzen die Werte-Liste, sonst stünde
## jeder Wert doppelt da; leer = die Werte-Liste wie bisher (Stäbe, Rahmen, Relikte). Vor
## `show_item` aufrufen.
func set_affix_lines(lines: Array[GearAffixLine]) -> void:
	_affix_lines = lines


## Der Block der gewürfelten Werte (für Tests).
func get_affix_block() -> GearAffixBlock:
	return _affix_block


## Die erste Zeile im Fuß (der Verkaufswert) in dieser Farbe; leer = keine. Vor `show_item`
## aufrufen.
func set_sale_line(text: String, color: Color) -> void:
	_sale_line = text
	_sale_color = color


func _refresh() -> void:
	if _item == null:
		return

	_icon.show_item(_item)
	_show_name()

	var has_affixes := not _affix_lines.is_empty()
	var has_stats := not has_affixes and ItemStatList.has_any_stat(_item_stats)
	_affix_block.show_lines(_affix_lines)
	_stat_list.visible = has_stats
	_no_stats_label.visible = not has_stats and not has_affixes and _should_have_stats()
	_stats_separator.visible = has_stats or has_affixes or _no_stats_label.visible
	if has_stats:
		_stat_list.show_stats(_item_stats)
	_show_details_lines()
	_show_extra_lines()


## Kategorie und Größe unter dem Namen, die Beschreibung unter den Werten.
func _show_details_lines() -> void:
	_category_label.visible = _show_details
	_description_label.visible = _show_details and not _item.description.is_empty()
	_description_separator.visible = _description_label.visible
	if not _show_details:
		return
	var bounds := GridGeometry.get_shape_bounds(_item.get_shape().get_cells())
	_category_label.text = ui_config.tooltip_category_format.format(
		{"category": ui_config.get_category_text(_item), "size": "%d×%d" % [bounds.x, bounds.y]}
	)
	_description_label.text = _item.description
	_fit_width(_description_label)


## „Keine Werte“ sagt nur bei Ausrüstung und Schmuck etwas aus. Stäbe erklären sich in ihren Zeilen.
func _should_have_stats() -> bool:
	if _item is StaffItemDef:
		return false
	var kind := ItemCategory.of(_item)
	return kind == ItemCategory.Kind.GEAR or kind == ItemCategory.Kind.JEWEL


## Der Name des Items, mit Stufe und in der Farbe der Stufe, wenn das Item eine Qualität hat.
func _show_name() -> void:
	if _quality_look == null:
		_name_label.text = _item.display_name
		_name_label.remove_theme_color_override(&"font_color")
		return
	_name_label.text = _quality_look.name_text
	_name_label.add_theme_color_override(&"font_color", _quality_look.color)


func _show_extra_lines() -> void:
	for old_label in _extra_labels:
		old_label.get_parent().remove_child(old_label)
		old_label.free()
	_extra_labels.clear()
	_sale_label = null
	if not _accent_line.is_empty():
		var accent_label := _add_line(_properties, _accent_line, &"InventoryTextLabel")
		accent_label.add_theme_color_override(&"font_color", _accent_color)
	var all_lines: Array[String] = []
	if _quality_look != null:
		all_lines.append_array(_quality_look.lines)
	all_lines.append_array(_extra_lines)
	for line in all_lines:
		var extra_label := _add_line(_properties, line, &"InventoryDimLabel")
		if _quality_look != null and _quality_look.danger_lines.has(line):
			extra_label.add_theme_color_override(&"font_color", ui_config.tooltip_danger_color)
	if _is_details_held:
		for line in _detail_lines:
			_add_line(_properties, line, &"InventoryAccentLabel")
	_show_footer()
	set_process(not _detail_lines.is_empty())
	_properties.visible = _properties.get_child_count() > 0
	_properties_separator.visible = _properties.visible
	_footer.visible = _footer.get_child_count() > 0
	_footer_separator.visible = _footer.visible


## Verkaufswert, Bedienhinweise und, wenn es Details gibt, der Hinweis auf Alt.
func _show_footer() -> void:
	if not _sale_line.is_empty():
		_sale_label = _add_line(_footer, _sale_line, &"InventoryTextLabel")
		_sale_label.add_theme_color_override(&"font_color", _sale_color)
	for line in _footer_lines:
		_add_line(_footer, line, &"InventoryDimLabel")
	if not _detail_lines.is_empty() and not _is_details_held:
		var key := InputActionText.get_key_text(&"tooltip_details")
		_add_line(
			_footer,
			ui_config.tooltip_details_hint_format.format({"key": key}),
			&"InventoryDimLabel"
		)


## Zeigt die Zeilen von Alt (oder wieder den Hinweis); der Kasten wächst mit.
func set_details_held(is_held: bool) -> void:
	if is_held == _is_details_held:
		return
	_is_details_held = is_held
	if is_node_ready():
		_show_extra_lines()


## Die Texte der Zeilen unter den Werten, Eigenschaften und Fuß (für Tests).
func get_line_texts() -> Array[String]:
	return get_property_texts() + get_footer_texts()


func get_property_texts() -> Array[String]:
	return _texts_of(_properties)


func get_footer_texts() -> Array[String]:
	return _texts_of(_footer)


## Die Zeilen des Blocks Eigenschaften (für Tests).
func get_property_labels() -> Array[Label]:
	var labels: Array[Label] = []
	for child in _properties.get_children():
		labels.append(child as Label)
	return labels


## Die Zeile mit dem Verkaufswert; `null`, wenn es keine gibt.
func get_sale_label() -> Label:
	return _sale_label


## Die sichtbaren Blöcke von oben nach unten: "head", "stats", "description", "properties",
## "footer".
func get_visible_blocks() -> Array[String]:
	var blocks: Array[String] = ["head"]
	var parts: Dictionary[String, bool] = {
		"stats": _stats_separator.visible,
		"description": _description_label.visible,
		"properties": _properties.visible,
		"footer": _footer.visible,
	}
	for block in parts:
		if parts[block]:
			blocks.append(block)
	return blocks


func get_separator_count() -> int:
	var separators: Array[HSeparator] = [
		_stats_separator, _description_separator, _properties_separator, _footer_separator
	]
	return separators.filter(func(separator: HSeparator) -> bool: return separator.visible).size()


func _texts_of(block: VBoxContainer) -> Array[String]:
	var texts: Array[String] = []
	for line_label in block.get_children():
		texts.append((line_label as Label).text)
	return texts


func _process(_delta: float) -> void:
	set_details_held(Input.is_action_pressed(&"tooltip_details"))


func _add_line(block: VBoxContainer, text: String, variation: StringName) -> Label:
	var extra_label := Label.new()
	extra_label.text = text
	extra_label.theme_type_variation = variation
	block.add_child(extra_label)
	_extra_labels.append(extra_label)
	_fit_width(extra_label)
	return extra_label


## Eine Zeile, die breiter als `tooltip_max_width_px` wäre, bricht dort um; eine kürzere bleibt so
## schmal, wie sie ist. Die umbrechende Zeile bekommt ihre Breite sofort: Godot misst das Popup des
## Tooltips, bevor es die Zeilen anordnet, und ohne Breite bräche sie nach jedem Wort um (das Popup
## wurde bildschirmhoch und schrumpft nicht wieder).
func _fit_width(line_label: Label) -> void:
	var font := line_label.get_theme_font(&"font")
	var font_size := line_label.get_theme_font_size(&"font_size")
	var width := (
		font.get_multiline_string_size(line_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	)
	var is_too_wide := width > ui_config.tooltip_max_width_px
	line_label.autowrap_mode = (
		TextServer.AUTOWRAP_WORD_SMART if is_too_wide else TextServer.AUTOWRAP_OFF
	)
	line_label.custom_minimum_size.x = ui_config.tooltip_max_width_px if is_too_wide else 0.0
	if is_too_wide:
		line_label.size.x = ui_config.tooltip_max_width_px
		line_label.update_minimum_size()
