class_name ConsumablePreparation
extends VBoxContainer
## Der Bereich „Vorbereitung“ in der Dungeon-Auswahl (PRD_Verbrauchsgueter_Verbannen 7): je
## Verbrauchsgut Symbol, Name, „eingesetzt / vorhanden“ und Knöpfe −/+ (0 bis Bestand und
## `max_per_run`), Tooltip mit der Beschreibung. Verbraucht wird erst beim Betreten des Dungeons
## (`DungeonPanel`). Die Auswahl bleibt als Vorschlag für den nächsten Start (in dieser Sitzung),
## begrenzt auf den Bestand. Ohne Bestand steht nur „Verbrauchsgüter findest du in Truhen.“

## Größe der Symbole in Pixeln der Basisauflösung. Darstellungsdetail.
const ICON_SIZE_PX: int = 32

## Der Vorschlag für den nächsten Start (ID -> Anzahl), über das Öffnen hinweg.
static var _remembered: Dictionary[String, int] = {}

var _catalog: ConsumableCatalog = null
var _stock: Dictionary[String, int] = {}

@onready var _heading_label: Label = %PreparationHeading
@onready var _empty_label: Label = %EmptyLabel
@onready var _rows: VBoxContainer = %Rows


## Baut die Zeilen aus Katalog und Bestand; der Vorschlag wird auf den Bestand begrenzt.
func refresh(catalog: ConsumableCatalog, stock: Dictionary[String, int]) -> void:
	_catalog = catalog
	_stock = stock
	_remembered = RunModifiersBuilder.clamp_to_stock(_remembered, stock, catalog)
	_heading_label.text = catalog.preparation_heading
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


## Die eingesetzten Verbrauchsgüter (ID -> Anzahl über 0).
func get_planned() -> Dictionary[String, int]:
	return _remembered.duplicate()


## Ändert die Anzahl eines Verbrauchsguts um `step` (begrenzt auf 0 bis Bestand und
## `max_per_run`).
func change(consumable_id: String, step: int) -> void:
	var wanted := _remembered.duplicate()
	wanted[consumable_id] = maxi(0, int(wanted.get(consumable_id, 0)) + step)
	_remembered = RunModifiersBuilder.clamp_to_stock(wanted, _stock, _catalog)
	refresh(_catalog, _stock)


## Die Zeilen, die gerade zu sehen sind (für Tests: „Würfelmarke 1 / 4“).
func get_row_texts() -> Array[String]:
	var texts: Array[String] = []
	for row in _rows.get_children():
		texts.append(
			"%s %s" % [(row.get_node("Name") as Label).text, (row.get_node("Count") as Label).text]
		)
	return texts


func _add_row(consumable: ConsumableDef) -> void:
	var row := HBoxContainer.new()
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
	plus.text = "+"
	plus.pressed.connect(change.bind(consumable.id, 1))
	row.add_child(plus)
