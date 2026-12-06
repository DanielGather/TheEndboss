class_name RecipeInfo
extends HBoxContainer
## Ein Rezept auf einen Blick: links die Form des Stücks (jedes Feld, das es im Raster belegt; bei
## einem Rahmen zusätzlich die Bonusfelder), rechts Name, Zeile mit Kosten, Größe im Raster,
## die Sockel (prägbar oder nicht) und die Werte (bei einem Rahmen seine Boni). Der Baustein steckt
## in jeder Karte der Übersicht und zeigt als Zusammenfassung das gewählte Rezept im Fenster der
## Station. Er liest nur ein `RecipeChoice` und kennt den Spielstand nicht; Maße und Texte stehen
## in der `RecipePickerUiConfig`.

## Maße und Texte.
@export var ui_config: RecipePickerUiConfig

@onready var _preview_box: CenterContainer = %PreviewBox
@onready var _preview: FramePatternPreview = %Preview
@onready var _texts: VBoxContainer = %Texts
@onready var _title_label: Label = %TitleLabel
@onready var _subtitle_label: Label = %SubtitleLabel
@onready var _footprint_label: Label = %FootprintLabel
@onready var _socket_label: Label = %SocketLabel
@onready var _stat_list: ItemStatList = %StatList
@onready var _detail_label: Label = %DetailLabel


func _ready() -> void:
	_preview_box.custom_minimum_size = Vector2(ui_config.preview_box_px)
	_preview.cell_size_px = ui_config.preview_cell_px
	_preview.show_grid = true
	# Ohne feste Breite berechnet ein umbrechendes Label seine Höhe für Breite 0 (turmhoch).
	_texts.custom_minimum_size.x = ui_config.text_width_px
	_title_label.custom_minimum_size.x = ui_config.text_width_px
	_socket_label.custom_minimum_size.x = ui_config.text_width_px
	_detail_label.custom_minimum_size.x = ui_config.text_width_px


## Zeigt dieses Rezept.
func show_choice(choice: RecipeChoice) -> void:
	var shape := choice.item.get_shape()
	_preview.item_color = choice.item.color
	_preview.show_shape(shape)
	_preview_box.visible = true
	_title_label.text = choice.title
	_subtitle_label.text = choice.subtitle
	_subtitle_label.visible = true
	# Gesperrt: Schloss und Grund hell, damit der Grund lesbar bleibt (PRD GUI-Untermenüs G8).
	_subtitle_label.theme_type_variation = (
		&"InventoryLockedLabel" if choice.is_locked else &"InventoryDimLabel"
	)
	_footprint_label.text = ui_config.describe_footprint(shape)
	_footprint_label.visible = true
	_socket_label.text = choice.socket_line
	_socket_label.visible = not choice.socket_line.is_empty()
	_socket_label.theme_type_variation = (
		&"InventoryTextLabel" if choice.has_sockets else &"InventoryDimLabel"
	)

	var is_frame := choice.item.frame != null
	var has_stats := not is_frame and ItemStatList.has_any_stat(choice.item.stats)
	_stat_list.visible = has_stats
	if has_stats:
		_stat_list.show_stats(choice.item.stats)
	_detail_label.visible = not choice.detail_lines.is_empty()
	_detail_label.text = "\n".join(choice.detail_lines)
	if not is_frame and not has_stats and choice.detail_lines.is_empty():
		_detail_label.visible = true
		_detail_label.text = ui_config.no_stats_text


## Macht alles außer der Zeile unter dem Namen blass (`alpha` 0 bis 1, 1 = normal): So sieht ein
## gesperrtes Rezept gesperrt aus, und sein Grund ("🔒 Schaffe Krypta Stufe 1") bleibt lesbar.
func set_dimmed(alpha: float) -> void:
	for part: CanvasItem in [
		_preview_box, _title_label, _footprint_label, _socket_label, _stat_list, _detail_label
	]:
		part.modulate.a = alpha


## Der Text der Sockel-Zeile (zum Prüfen).
func get_socket_text() -> String:
	return _socket_label.text


## Der Text der Überschrift (zum Prüfen).
func get_title_text() -> String:
	return _title_label.text


## Zeigt statt eines Rezepts diesen Hinweis ("Wähle ein Rezept.").
func show_empty(hint_text: String) -> void:
	_preview_box.visible = false
	_title_label.text = hint_text
	_subtitle_label.visible = false
	_footprint_label.visible = false
	_socket_label.visible = false
	_stat_list.visible = false
	_detail_label.visible = false
