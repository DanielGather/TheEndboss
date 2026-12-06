class_name DamageMeterRowView
extends VBoxContainer
## Eine Zeile des Live-Meters (PRD Damage-Meter A5): Name, DPS seit Erhalt, Gesamtschaden und
## Anteil in einer Zeile, darunter der Balken in der Farbe der Quelle. Der Name steht immer als Text
## da; die Farbe ist nie die einzige Unterscheidung. Passt ein Name nicht in seine Spalte, endet er
## mit „…“ und zeigt sich ganz als Tooltip. Gebaut im Code, weil das Meter so viele Zeilen anlegt,
## wie `max_rows` erlaubt.

var _name_label: Label = null
var _dps_label: Label = null
var _total_label: Label = null
var _share_label: Label = null
var _bar: DamageMeterBar = null


## Eine leere Zeile mit den Spaltenbreiten und der Balkenhöhe der Config.
static func create(config: DamageMeterConfig) -> DamageMeterRowView:
	var row := DamageMeterRowView.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.theme_type_variation = &"TightVBox"
	var line := HBoxContainer.new()
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row._name_label = _new_label(0.0)
	row._name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row._name_label.clip_text = true
	row._name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	# Für den Tooltip eines abgeschnittenen Namens; Klicks gehen weiter ans Meter.
	row._name_label.mouse_filter = Control.MOUSE_FILTER_PASS
	row._name_label.resized.connect(row._update_name_tooltip)
	row._dps_label = _new_label(config.value_column_px)
	row._total_label = _new_label(config.value_column_px)
	row._share_label = _new_label(config.share_column_px)
	for label: Label in [row._name_label, row._dps_label, row._total_label, row._share_label]:
		line.add_child(label)
	row.add_child(line)
	row._bar = DamageMeterBar.new()
	row._bar.color = config.bar_track_color
	row._bar.custom_minimum_size = Vector2(0.0, config.bar_height_px)
	row.add_child(row._bar)
	return row


## Zeigt eine Zeile: Texte schon formatiert, Balken mit Anteil (0–1) und Farbe.
func show_row(
	source_name: String,
	dps_text: String,
	total_text: String,
	share_text: String,
	ratio: float,
	bar_color: Color
) -> void:
	_name_label.text = source_name
	_dps_label.text = dps_text
	_total_label.text = total_text
	_share_label.text = share_text
	_bar.show_fill(ratio, bar_color)
	_update_name_tooltip()


func get_source_name_text() -> String:
	return _name_label.text


func get_dps_text() -> String:
	return _dps_label.text


func get_total_text() -> String:
	return _total_label.text


func get_share_text() -> String:
	return _share_label.text


func get_bar() -> DamageMeterBar:
	return _bar


func get_name_label() -> Label:
	return _name_label


## Wie breit dieser Name in der Schrift der Namensspalte ist (ungekürzt).
func get_name_text_width(source_name: String) -> float:
	var font := _name_label.get_theme_font(&"font")
	var font_size := _name_label.get_theme_font_size(&"font_size")
	return font.get_string_size(source_name, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x


## Nur ein abgeschnittener Name zeigt sich ganz als Tooltip.
func _update_name_tooltip() -> void:
	var is_cut := get_name_text_width(_name_label.text) > _name_label.size.x
	_name_label.tooltip_text = _name_label.text if is_cut else ""


## Eine Zahl rechtsbündig in fester Spaltenbreite (0 = so breit wie der Text).
static func _new_label(column_px: float) -> Label:
	var label := Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.custom_minimum_size = Vector2(column_px, 0.0)
	if column_px > 0.0:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	return label
