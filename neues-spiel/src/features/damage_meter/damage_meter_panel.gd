class_name DamageMeterPanel
extends PanelContainer
## Das Live-Meter (PRD Damage-Meter A5, E10, E11): ein kleines Fenster über Dungeon und Boss-Kampf.
## Kopfzeile mit Titel, Gesamt-DPS und Schließen-Knopf, darunter die Linie in der Akzentfarbe des
## Meters (Regel 14) und je Quelle eine Zeile (`DamageMeterRowView`): Name, DPS seit Erhalt,
## Gesamtschaden, Anteil und ein Balken in der Farbe der Quelle (`DamageMeterColors`), dessen Länge
## der Anteil am höchsten DPS ist. Sortiert nach DPS mit Hysterese (`DamageMeterOrder`), höchstens
## `max_rows` Zeilen, der Rest als „+ N weitere“; ohne Schaden ein Hinweis. Die Zahlen erneuern
## sich alle `refresh_interval_ms`, nicht jedes Bild; in der Pause steht das Meter (es läuft mit
## dem Baum).
##
## Das Meter entscheidet nichts und zählt nichts: Es liest das `DamageMeterTally`, das ihm Dungeon
## oder Boss-Kampf mit `bind` geben, samt der Laufzeit. Ungebunden ist es versteckt.
##
## Bedienung: Ziehen an der Kopfzeile verschiebt es (immer ganz im Bild, auch nach einer Änderung
## von Fenster- oder UI-Größe; oben bleibt der Platz `top_reserved_px` für die Leisten des HUD
## frei). Rechtsklick auf die Kopfzeile öffnet ein Menü mit „Position zurücksetzen“ und
## „Ausblenden“; die Action `toggle_damage_meter` (T) und der Schließen-Knopf blenden aus und ein.
## Sichtbarkeit und Lage (Anteil des freien Platzes, 0–1) gehören dem `InterfaceService`, der sie in
## den Einstellungen speichert; das Meter folgt seiner Meldung (auch „Position zurücksetzen“ im
## Einstellungen-Fenster). Klicks auf das Meter verbraucht es (`mouse_filter` STOP); weil der
## Boss-Kampf `fire` abfragt statt als Ereignis zu lesen, meldet `is_holding_pointer`, dass ein
## Klick auf dem Meter begann.

## Die Action, die das Meter ein- und ausblendet (E10).
const TOGGLE_ACTION: StringName = &"toggle_damage_meter"
## Einträge des Kontextmenüs der Kopfzeile.
const MENU_RESET_POSITION: int = 0
const MENU_HIDE: int = 1

## Werte, Texte, Namen und Farben des Meters.
@export var config: DamageMeterConfig
## Symbol des Schließen-Knopfs (dasselbe wie bei allen Fenstern).
@export var close_ui: ModalUiConfig

var _tally: DamageMeterTally = null
## Liefert die Laufzeit des Kampfes in ms (gedeckelte Deltas, ohne Pause).
var _run_time_ms: Callable = Callable()
var _settings: DamageMeterSettings = null
## Die Zeilen-IDs der letzten Anzeige in ihrer Reihenfolge (für die Hysterese).
var _order_ids: Array[StringName] = []
var _row_views: Array[DamageMeterRowView] = []
var _colors: Dictionary[StringName, Color] = {}
var _since_refresh_ms: float = 0.0
var _is_dragging: bool = false
## Abstand der Lage des Meters zum Zeiger beim Ziehen.
var _drag_offset: Vector2 = Vector2.ZERO
## Die Lage während des Ziehens (gespeichert erst beim Loslassen).
var _drag_anchor: Vector2 = Vector2.ZERO
## Ein Linksklick begann auf dem Meter und ist noch nicht losgelassen.
var _is_holding_pointer: bool = false

@onready var _header: Control = %Header
@onready var _title_label: Label = %TitleLabel
@onready var _total_label: Label = %TotalLabel
@onready var _close_button: Button = %CloseButton
@onready var _accent_line: ColorRect = %AccentLine
@onready var _column_heads: HBoxContainer = %ColumnHeads
@onready var _empty_label: Label = %EmptyLabel
@onready var _rows: VBoxContainer = %Rows
@onready var _more_label: Label = %MoreLabel
@onready var _context_menu: PopupMenu = %ContextMenu


func _ready() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	custom_minimum_size.x = config.panel_width_px
	_title_label.text = config.meter_title
	_accent_line.color = config.accent_color
	_header.tooltip_text = config.header_tooltip
	_header.gui_input.connect(_on_header_gui_input)
	_close_button.icon = close_ui.close_icon
	_close_button.tooltip_text = config.close_tooltip_format.format(
		{"key": InputActionText.get_key_text(TOGGLE_ACTION)}
	)
	_close_button.pressed.connect(_set_shown.bind(false))
	_empty_label.text = config.empty_text
	_build_column_heads()
	for index in config.max_rows:
		var row_view := DamageMeterRowView.create(config)
		_rows.add_child(row_view)
		_row_views.append(row_view)
	_context_menu.add_item(config.reset_position_text, MENU_RESET_POSITION)
	_context_menu.add_item(config.hide_text, MENU_HIDE)
	_context_menu.id_pressed.connect(_on_menu_id_pressed)
	_settings = InterfaceService.get_damage_meter_settings(config)
	InterfaceService.damage_meter_settings_changed.connect(_on_settings_changed)
	get_viewport().size_changed.connect(_place)
	resized.connect(_place)
	# Kein Container ordnet das Meter: Es nimmt selbst die Größe seines Inhalts an (auch kleiner,
	# wenn Zeilen verschwinden oder ein umbrochener Hinweis nach dem ersten Layout kürzer wird).
	minimum_size_changed.connect(reset_size)


## Zeigt dieses Zählwerk (null = keines: versteckt); `run_time_ms` liefert die Laufzeit in ms.
## Dungeon zu Laufbeginn, Boss-Kampf beim Anlegen.
func bind(tally: DamageMeterTally, run_time_ms: Callable) -> void:
	_tally = tally
	_run_time_ms = run_time_ms
	_order_ids.clear()
	_update_visibility()
	refresh()


## Liest das Zählwerk und zeigt es sofort (sonst alle `refresh_interval_ms`).
func refresh() -> void:
	_since_refresh_ms = 0.0
	if _tally == null:
		return
	var run_ms := float(_run_time_ms.call())
	var rows := DamageMeterOrder.stabilize(
		_order_ids, _tally.get_rows(run_ms), config.reorder_hysteresis_percent
	)
	_order_ids.clear()
	var top_dps := 0.0
	for row in rows:
		_order_ids.append(row.owner_id)
		top_dps = maxf(top_dps, row.dps_since_gain)
	_total_label.text = DamageMeterTexts.format_total_dps(_tally.get_total_dps(run_ms), config)
	_empty_label.visible = rows.is_empty()
	_column_heads.visible = not rows.is_empty()
	var total := _tally.get_total_effective()
	for index in _row_views.size():
		var row_view := _row_views[index]
		row_view.visible = index < rows.size()
		if row_view.visible:
			_show_row(row_view, rows[index], top_dps, total)
	var hidden_count := maxi(rows.size() - _row_views.size(), 0)
	_more_label.visible = hidden_count > 0
	_more_label.text = DamageMeterTexts.format_more(hidden_count, config)


## Begann ein Linksklick auf dem Meter (oder ist sein Menü offen)? Dann gehört der Klick dem Meter,
## nicht dem Kampf.
func is_holding_pointer() -> bool:
	return _is_holding_pointer or _context_menu.visible


## Das Zählwerk, das das Meter zeigt (null = keines).
func get_tally() -> DamageMeterTally:
	return _tally


## Die Laufzeit (ms), bis zu der das Zählwerk zählt (0 ohne Zählwerk); die Auswertung rechnet damit.
func get_run_ms() -> float:
	return float(_run_time_ms.call()) if _tally != null else 0.0


## Die gezeigten Zeilen von oben nach unten.
func get_visible_row_views() -> Array[DamageMeterRowView]:
	var shown: Array[DamageMeterRowView] = []
	for row_view in _row_views:
		if row_view.visible:
			shown.append(row_view)
	return shown


## „+ N weitere“, oder leer, wenn alle Zeilen passen.
func get_more_text() -> String:
	return _more_label.text if _more_label.visible else ""


func is_showing_empty_hint() -> bool:
	return _empty_label.visible


func get_empty_hint_text() -> String:
	return _empty_label.text


## Die Gesamt-DPS der Kopfzeile, wie angezeigt.
func get_total_text() -> String:
	return _total_label.text


func get_title_text() -> String:
	return _title_label.text


## Die Farbe der Linie unter der Kopfzeile.
func get_accent_color() -> Color:
	return _accent_line.color


func get_header() -> Control:
	return _header


func get_close_button() -> Button:
	return _close_button


func get_context_menu() -> PopupMenu:
	return _context_menu


func _process(delta: float) -> void:
	if not visible:
		return
	_since_refresh_ms += delta * 1000.0
	if _since_refresh_ms >= config.refresh_interval_ms:
		refresh()


## Merkt, ob ein Linksklick auf dem sichtbaren Meter beginnt (vor der Oberfläche, damit es auch für
## den Schließen-Knopf gilt); jedes Loslassen beendet es.
func _input(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	if button == null or button.button_index != MOUSE_BUTTON_LEFT:
		return
	if not button.pressed:
		_is_holding_pointer = false
		return
	var local_position := (make_input_local(button) as InputEventMouseButton).position
	_is_holding_pointer = (
		is_visible_in_tree() and Rect2(Vector2.ZERO, size).has_point(local_position)
	)


func _unhandled_input(event: InputEvent) -> void:
	if _tally == null or not event.is_action_pressed(TOGGLE_ACTION):
		return
	get_viewport().set_input_as_handled()
	_set_shown(not _settings.is_shown)


func _build_column_heads() -> void:
	var widths: Array[float] = [0.0, config.value_column_px, config.value_column_px]
	widths.append(config.share_column_px)
	var texts: Array[String] = [
		config.column_name_text,
		config.column_dps_text,
		config.column_total_text,
		config.column_share_text,
	]
	for index in texts.size():
		var head := Label.new()
		head.theme_type_variation = &"HintLabel"
		head.mouse_filter = Control.MOUSE_FILTER_IGNORE
		head.text = texts[index]
		head.custom_minimum_size = Vector2(widths[index], 0.0)
		if widths[index] > 0.0:
			head.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		else:
			head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_column_heads.add_child(head)


func _show_row(
	row_view: DamageMeterRowView, row: DamageMeterRow, top_dps: float, total: float
) -> void:
	row_view.show_row(
		config.owner_names.get(row.owner_id, String(row.owner_id)),
		DamageMeterTexts.format_amount(row.dps_since_gain, config),
		DamageMeterTexts.format_amount(row.total_effective, config),
		DamageMeterTexts.format_share(row.total_effective, total, config),
		row.dps_since_gain / top_dps if top_dps > 0.0 else 0.0,
		_get_color(row.owner_id)
	)


func _get_color(owner_id: StringName) -> Color:
	if not _colors.has(owner_id):
		_colors[owner_id] = DamageMeterColors.for_owner(owner_id, config, GameState.game_content)
	return _colors[owner_id]


func _set_shown(is_shown: bool) -> void:
	_apply_settings(_settings.with_shown(is_shown))


func _apply_settings(new_settings: DamageMeterSettings) -> void:
	var outcome := InterfaceService.apply_damage_meter_settings(new_settings)
	if not outcome.is_ok:
		push_error(
			"%s: Damage-Meter-Einstellungen nicht gespeichert. %s" % [outcome.code, outcome.message]
		)


func _on_settings_changed(new_settings: DamageMeterSettings) -> void:
	_settings = new_settings
	_update_visibility()


func _update_visibility() -> void:
	var was_visible := visible
	visible = _tally != null and _settings.is_shown
	_place()
	if visible and not was_visible:
		refresh()


## Legt das Meter an seine Lage im freien Platz (gespeicherte Lage, beim Ziehen die gezogene).
func _place() -> void:
	if _settings == null or not is_inside_tree():
		return
	var anchor := _drag_anchor if _is_dragging else _settings.anchor
	var bounds := _get_bounds()
	position = bounds.position + (bounds.size - size).max(Vector2.ZERO) * anchor


## Die Lage (0–1) für diese Position des Meters, in den freien Platz geklemmt.
func _anchor_for(target_position: Vector2) -> Vector2:
	var bounds := _get_bounds()
	var free_space := bounds.size - size
	var offset := target_position - bounds.position
	return (
		Vector2(
			offset.x / free_space.x if free_space.x > 0.0 else 0.0,
			offset.y / free_space.y if free_space.y > 0.0 else 0.0
		)
		. clamp(Vector2.ZERO, Vector2.ONE)
	)


## Der Bereich, in dem das Meter liegt: das Bild ohne Rand und ohne den Platz der HUD-Leisten oben.
func _get_bounds() -> Rect2:
	var view := get_viewport_rect()
	var margin := config.screen_margin_px
	var top := margin + config.top_reserved_px
	var bounds_size := view.size - Vector2(2.0 * margin, top + margin)
	return Rect2(view.position + Vector2(margin, top), bounds_size.max(Vector2.ZERO))


func _on_header_gui_input(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	if button != null:
		_on_header_button(button)
		return
	var motion := event as InputEventMouseMotion
	if motion == null or not _is_dragging:
		return
	_header.accept_event()
	if not motion.button_mask & MOUSE_BUTTON_MASK_LEFT:
		# Das Loslassen kam nicht an (etwa weil die Pause dazwischen kam): Ziehen endet hier.
		_finish_drag()
		return
	_drag_anchor = _anchor_for(_get_pointer(motion) + _drag_offset)
	_place()


func _on_header_button(button: InputEventMouseButton) -> void:
	if button.button_index == MOUSE_BUTTON_RIGHT and button.pressed:
		_header.accept_event()
		_open_context_menu(button.position)
		return
	if button.button_index != MOUSE_BUTTON_LEFT:
		return
	_header.accept_event()
	if button.pressed:
		_is_dragging = true
		_drag_anchor = _settings.anchor
		_drag_offset = position - _get_pointer(button)
		return
	if _is_dragging:
		_finish_drag()


func _finish_drag() -> void:
	_is_dragging = false
	_apply_settings(_settings.with_anchor(_drag_anchor))


## Der Zeiger eines Ereignisses der Kopfzeile in der Ebene des Meters (Lage der Kopfzeile in ihrer
## Ebene mal die Lage im Ereignis).
func _get_pointer(event: InputEventMouse) -> Vector2:
	return _header.get_global_transform() * event.position


## Öffnet das Menü am Zeiger (`header_position` in der Kopfzeile, umgerechnet in die Ebene, in der
## das Popup eingebettet liegt, wie das Zusatz-Menü der Schmiede).
func _open_context_menu(header_position: Vector2) -> void:
	var menu_position := _header.get_global_transform_with_canvas() * header_position
	_context_menu.popup(Rect2i(Vector2i(menu_position), Vector2i.ZERO))


func _on_menu_id_pressed(item_id: int) -> void:
	match item_id:
		MENU_RESET_POSITION:
			_apply_settings(_settings.with_anchor(config.default_anchor))
		MENU_HIDE:
			_set_shown(false)
