class_name ConsumablePreparation
extends VBoxContainer
## Der Bereich „Vorbereitung“ in der Dungeon-Auswahl (PRD_Verbrauchsgueter_Verbannen 7): je
## Verbrauchsgut Symbol, Name, „eingesetzt / vorhanden“ und Knöpfe −/+ (0 bis Bestand und
## `max_per_run`), Tooltip mit der Beschreibung. Verbraucht wird erst beim Betreten des Dungeons
## (`DungeonPanel`). Die Auswahl bleibt als Vorschlag für den nächsten Start (in dieser Sitzung),
## begrenzt auf den Bestand. Ohne Bestand steht nur „Verbrauchsgüter findest du in Truhen.“
##
## PRD GUI-Untermenüs P8: Die Überschrift ist ein Knopf, der den Bereich ein- und aufklappt (Enter
## oder Leertaste); sie nennt, wie viele eingesetzt sind, damit das auch eingeklappt sichtbar ist.
## Nach −/+ bleibt der Fokus auf demselben Knopf, obwohl die Zeilen neu gebaut werden.

## Größe der Symbole in Pixeln der Basisauflösung. Darstellungsdetail.
const ICON_SIZE_PX: int = 32

## Der Vorschlag für den nächsten Start (ID -> Anzahl), über das Öffnen hinweg.
static var _remembered: Dictionary[String, int] = {}
## Ob der Spieler den Bereich eingeklappt hat, über das Öffnen hinweg (in dieser Sitzung).
static var _is_collapsed: bool = false

## Symbol der Überschrift, solange der Bereich offen ist.
@export var expanded_icon: Texture2D
## Symbol der Überschrift, solange der Bereich eingeklappt ist.
@export var collapsed_icon: Texture2D

var _catalog: ConsumableCatalog = null
var _stock: Dictionary[String, int] = {}
var _relic_row: HFlowContainer = null

@onready var _toggle_button: Button = %ToggleButton
@onready var _content: VBoxContainer = %Content
@onready var _empty_label: Label = %EmptyLabel
@onready var _rows: VBoxContainer = %Rows


func _ready() -> void:
	_toggle_button.toggled.connect(_on_toggled)
	_show_fold()


## Baut die Zeilen aus Katalog und Bestand; der Vorschlag wird auf den Bestand begrenzt.
func refresh(catalog: ConsumableCatalog, stock: Dictionary[String, int]) -> void:
	_catalog = catalog
	_stock = stock
	_remembered = RunModifiersBuilder.clamp_to_stock(_remembered, stock, catalog)
	_toggle_button.text = catalog.preparation_heading + _describe_plan()
	_show_fold()
	_empty_label.text = catalog.empty_text
	for row in _rows.get_children():
		_rows.remove_child(row)
		row.queue_free()
	var has_any := false
	for consumable in catalog.consumables:
		if stock.get(consumable.id, 0) <= 0:
			continue
		has_any = true
		_add_row(consumable)
	_empty_label.visible = not has_any


## Die Zeile „Aktive Relikte“ (PRD_Sockel_Praegen 7.1): je geprägtes Relikt im aktiven Raster sein
## Stein mit Tooltip; doppelte und nicht passende ausgegraut, mit Grund.
func show_relics(relics: RelicEffectSet, game_content: GameContent) -> void:
	if _relic_row == null:
		_relic_row = HFlowContainer.new()
		_relic_row.name = "ActiveRelics"
		_content.add_child(_relic_row)
	for old_part in _relic_row.get_children():
		_relic_row.remove_child(old_part)
		old_part.queue_free()
	var visual := game_content.relics.visual
	var label := Label.new()
	label.text = visual.active_relics_label
	label.theme_type_variation = &"DimLabel"
	_relic_row.add_child(label)
	if relics.relics.is_empty():
		var none_label := Label.new()
		none_label.text = visual.no_active_relics_text
		none_label.theme_type_variation = &"DimLabel"
		_relic_row.add_child(none_label)
		return
	var modifiers := RunModifiersBuilder.build({}, game_content.consumables, relics)
	var dropped := StartUpgrades.count_dropped(modifiers.start_upgrades, game_content.dungeon)
	if dropped > 0:
		var warning := Label.new()
		var dropped_format := CountText.pick(
			dropped, visual.start_upgrades_dropped_one_format, visual.start_upgrades_dropped_format
		)
		warning.text = dropped_format.format({"count": str(dropped)})
		warning.theme_type_variation = &"DangerLabel"
		_relic_row.add_child(warning)
	for active in relics.relics:
		var gem := RelicGemIcon.new()
		gem.setup(
			active.relic, visual.get_tier_color(active.relic.tier), visual.preparation_icon_size_px
		)
		gem.mouse_filter = Control.MOUSE_FILTER_STOP
		var lines := RelicLook.describe_lines(active.relic, active.rolls_t, game_content)
		lines.push_front(active.relic.display_name)
		if not active.is_active():
			gem.modulate = Color(1.0, 1.0, 1.0, 0.35)
			var reason := (
				visual.duplicate_text
				if active.status == ActiveRelic.Status.DUPLICATE
				else visual.no_room_text
			)
			lines.append(reason)
		gem.tooltip_text = "\n".join(lines)
		_relic_row.add_child(gem)
		var drawback := active.relic.describe_drawback(active.rolls_t)
		if active.is_active() and not drawback.is_empty():
			var warning := Label.new()
			warning.text = visual.cursed_warning_format.format({"drawback": drawback})
			warning.theme_type_variation = &"DangerLabel"
			_relic_row.add_child(warning)


## Die Tooltips der Steine in der Zeile „Aktive Relikte“ (für Tests).
func get_relic_tooltips() -> Array[String]:
	var tooltips: Array[String] = []
	if _relic_row == null:
		return tooltips
	for part in _relic_row.get_children():
		if part is RelicGemIcon:
			tooltips.append((part as Control).tooltip_text)
	return tooltips


## Die eingesetzten Verbrauchsgüter (ID -> Anzahl über 0).
func get_planned() -> Dictionary[String, int]:
	return _remembered.duplicate()


## Ändert die Anzahl eines Verbrauchsguts um `step` (begrenzt auf 0 bis Bestand und
## `max_per_run`).
func change(consumable_id: String, step: int) -> void:
	var focus_owner := get_viewport().gui_get_focus_owner() if is_inside_tree() else null
	var had_focus := focus_owner != null and _rows.is_ancestor_of(focus_owner)
	var wanted := _remembered.duplicate()
	wanted[consumable_id] = maxi(0, int(wanted.get(consumable_id, 0)) + step)
	_remembered = RunModifiersBuilder.clamp_to_stock(wanted, _stock, _catalog)
	refresh(_catalog, _stock)
	var step_button := get_step_button(consumable_id, step)
	if had_focus and step_button != null:
		step_button.grab_focus()


## Der Knopf −1 oder +1 (`step`) dieses Verbrauchsguts, oder `null`, wenn es keine Zeile hat.
func get_step_button(consumable_id: String, step: int) -> Button:
	var row := _rows.get_node_or_null(consumable_id)
	if row == null:
		return null
	return row.get_node("Plus" if step > 0 else "Minus") as Button


## Der Knopf der Überschrift: klappt den Bereich ein und auf (gedrückt = offen).
func get_toggle_button() -> Button:
	return _toggle_button


## Die Zeilen, die gerade zu sehen sind (für Tests: „Würfelmarke 1 / 4“).
func get_row_texts() -> Array[String]:
	var texts: Array[String] = []
	for row in _rows.get_children():
		texts.append(
			"%s %s" % [(row.get_node("Name") as Label).text, (row.get_node("Count") as Label).text]
		)
	return texts


## Die Ergänzung der Überschrift: wie viele eingesetzt sind (leer, wenn keins).
func _describe_plan() -> String:
	var count := 0
	for consumable_id in _remembered:
		count += _remembered[consumable_id]
	if count <= 0:
		return ""
	return _catalog.planned_summary_format.format({"count": str(count)})


func _show_fold() -> void:
	_toggle_button.set_pressed_no_signal(not _is_collapsed)
	_toggle_button.icon = collapsed_icon if _is_collapsed else expanded_icon
	_content.visible = not _is_collapsed


func _on_toggled(is_open: bool) -> void:
	_is_collapsed = not is_open
	_show_fold()


func _add_row(consumable: ConsumableDef) -> void:
	var row := HBoxContainer.new()
	row.name = consumable.id
	row.tooltip_text = consumable.describe()
	_rows.add_child(row)
	var icon := ConsumableIcon.new()
	row.add_child(icon)
	icon.setup(consumable, ICON_SIZE_PX)
	var name_label := Label.new()
	name_label.name = "Name"
	name_label.text = consumable.display_name
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.tooltip_text = consumable.describe()
	name_label.mouse_filter = Control.MOUSE_FILTER_PASS
	row.add_child(name_label)
	var minus := Button.new()
	minus.name = "Minus"
	minus.text = "−"
	minus.pressed.connect(change.bind(consumable.id, -1))
	row.add_child(minus)
	var count_label := Label.new()
	count_label.name = "Count"
	count_label.text = (
		_catalog
		. stock_format
		. format(
			{
				"chosen": str(_remembered.get(consumable.id, 0)),
				"stock": str(_stock.get(consumable.id, 0)),
			}
		)
	)
	row.add_child(count_label)
	var plus := Button.new()
	plus.name = "Plus"
	plus.text = "+"
	plus.pressed.connect(change.bind(consumable.id, 1))
	row.add_child(plus)
