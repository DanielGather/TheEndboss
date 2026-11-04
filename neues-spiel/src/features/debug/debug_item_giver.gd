class_name DebugItemGiver
extends VBoxContainer
## Der Debug-Item-Geber (Beschluss 23): je ein Knopf für jeden Rohstoff und Barren, der die
## eingestellte Menge gibt. Ohne Bergbau gibt es vor dem Dungeon keine Rohstoffquelle, Schmelze und
## Schmiede wären sonst nicht zu testen. Dazu je ein Knopf "Rahmen ins Lager" (PRD Juwelier 11),
## um Rahmen ohne Herstellen auszuprobieren.
##
## Er bucht über `GameState.collect_dungeon_loot`, nicht an den Spielregeln vorbei: Die
## 16-Slot-Regel
## gilt, und der `SaveService` speichert. Er gehört nur in den Debug-Build (Regel 10): In einem
## Release-Build entfernt er sich beim Start selbst, jede Szene, die ihn einbindet, ist damit
## geschützt.

## Wie viel ein Klick gibt.
@export var config: DebugItemGiverConfig

@onready var _button_grid: GridContainer = %ButtonGrid
@onready var _message_label: Label = %MessageLabel


## Ist der Geber verfügbar? Nur im Debug-Build. Der Parameter erlaubt einen Test des
## Release-Zweigs.
static func is_available(is_debug_build: bool = OS.is_debug_build()) -> bool:
	return is_debug_build


func _ready() -> void:
	if not is_available():
		queue_free()
		return

	for item in GameState.game_content.items:
		if item is StackableItemDef:
			_add_button(item as StackableItemDef)
	for item in GameState.game_content.items:
		if item is GridEquipmentItemDef and item.frame != null:
			_add_frame_button(item as GridEquipmentItemDef)


func _add_button(item: StackableItemDef) -> void:
	var give_button := Button.new()
	give_button.text = "+%d %s" % [config.quantity_per_click, item.display_name]
	give_button.theme_type_variation = &"SecondaryButton"
	give_button.pressed.connect(_on_give_pressed.bind(item))
	_button_grid.add_child(give_button)


func _add_frame_button(frame_item: GridEquipmentItemDef) -> void:
	var give_button := Button.new()
	give_button.text = "%s ins Lager" % frame_item.display_name
	give_button.theme_type_variation = &"SecondaryButton"
	give_button.pressed.connect(_on_give_frame_pressed.bind(frame_item))
	_button_grid.add_child(give_button)


func _on_give_frame_pressed(frame_item: GridEquipmentItemDef) -> void:
	var outcome := GameState.add_debug_equipment_to_storage(frame_item.id)
	if outcome.is_ok:
		_message_label.text = "%s ins Lager gelegt." % frame_item.display_name
	else:
		_message_label.text = outcome.message
	_message_label.visible = true


func _on_give_pressed(item: StackableItemDef) -> void:
	var loot: Dictionary[String, int] = {item.id: config.quantity_per_click}
	var outcome := GameState.collect_dungeon_loot(loot)
	if outcome.is_ok:
		_message_label.text = "%d× %s gegeben." % [config.quantity_per_click, item.display_name]
	else:
		_message_label.text = outcome.message
	_message_label.visible = true
