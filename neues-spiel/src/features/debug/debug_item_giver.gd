class_name DebugItemGiver
extends VBoxContainer
## Der Debug-Item-Geber (Beschluss 23): je ein Knopf für jeden Rohstoff und Barren, der die
## eingestellte Menge gibt. Ohne Bergbau gibt es vor dem Dungeon keine Rohstoffquelle, Schmelze und
## Schmiede wären sonst nicht zu testen. Dazu je ein Knopf "Rahmen ins Lager" (PRD Juwelier 11),
## um Rahmen ohne Herstellen auszuprobieren: nach Katalog sortiert, die Gruppe vor dem Namen. Der
## Knopf "Alle Rahmen prüfen" schreibt für jeden Rahmen eine Zeile in die Konsole (PRD
## Rahmenkatalog 6).
##
## Er bucht über `GameState.collect_dungeon_loot`, nicht an den Spielregeln vorbei: Die
## 16-Slot-Regel
## gilt, und der `SaveService` speichert. Er gehört nur in den Debug-Build (Regel 10): In einem
## Release-Build entfernt er sich beim Start selbst, jede Szene, die ihn einbindet, ist damit
## geschützt.

## Wie viel ein Klick gibt.
@export var config: DebugItemGiverConfig
## Die Gruppennamen der Rahmen (Groß, Klein, Mehrfach) vor ihren Knöpfen.
@export var jewelcrafting_ui_config: JewelcraftingUiConfig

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
	var frame_items := _collect_frame_items()
	for frame_item in FrameCatalogCheck.sort_frames(frame_items):
		_add_frame_button(frame_item)
	if not frame_items.is_empty():
		_add_check_frames_button()
	_add_artwork_ring_buttons()
	_add_artwork_armor_buttons()


func _collect_frame_items() -> Array[GridEquipmentItemDef]:
	var frame_items: Array[GridEquipmentItemDef] = []
	for item in GameState.game_content.items:
		if item is GridEquipmentItemDef and item.frame != null:
			frame_items.append(item)
	return frame_items


func _add_button(item: StackableItemDef) -> void:
	var give_button := Button.new()
	give_button.text = "+%d %s" % [config.quantity_per_click, item.display_name]
	give_button.theme_type_variation = &"SecondaryButton"
	give_button.pressed.connect(_on_give_pressed.bind(item))
	_add_to_grid(give_button)


func _add_frame_button(frame_item: GridEquipmentItemDef) -> void:
	var give_button := Button.new()
	give_button.text = (
		"[%s] %s ins Lager"
		% [
			jewelcrafting_ui_config.get_group_title(frame_item.frame.catalog_group),
			frame_item.display_name
		]
	)
	give_button.theme_type_variation = &"SecondaryButton"
	give_button.pressed.connect(_on_give_frame_pressed.bind(frame_item))
	_add_to_grid(give_button)


## Je Effekt des Pools ein Knopf: ein Kunstwerk-Ring mit genau diesem Effekt ins Lager (PRD
## Crafting-Qualität 8), um die Effekte im Spiel auszuprobieren.
func _add_artwork_ring_buttons() -> void:
	var ring_item := GameState.game_content.get_item(config.artwork_ring_item_id)
	if ring_item == null:
		return
	for pool_entry in GameState.game_content.artwork_effect_pool.entries:
		var artwork_button := Button.new()
		artwork_button.text = (
			"[Kunstwerk] %s: %s ins Lager"
			% [ring_item.display_name, pool_entry.effect.display_name]
		)
		artwork_button.theme_type_variation = &"SecondaryButton"
		artwork_button.pressed.connect(
			_on_give_artwork_ring_pressed.bind(ring_item, pool_entry.effect)
		)
		_add_to_grid(artwork_button)


## Je Effekt der Schmiede ein Knopf: ein Kunstwerk-Rüstungsteil mit genau diesem Effekt ins Lager
## (PRD Schmiede-Kunstwerke), um die Effekte im Spiel auszuprobieren.
func _add_artwork_armor_buttons() -> void:
	var armor_item := GameState.game_content.get_item(config.artwork_armor_item_id)
	var forge_pool := GameState.game_content.forge_artwork_effect_pool
	if armor_item == null or forge_pool == null:
		return
	for pool_entry in forge_pool.entries:
		var artwork_button := Button.new()
		artwork_button.text = (
			"[Kunstwerk] %s: %s ins Lager"
			% [armor_item.display_name, pool_entry.effect.display_name]
		)
		artwork_button.theme_type_variation = &"SecondaryButton"
		artwork_button.pressed.connect(
			_on_give_artwork_ring_pressed.bind(armor_item, pool_entry.effect)
		)
		_add_to_grid(artwork_button)


func _add_check_frames_button() -> void:
	var check_button := Button.new()
	check_button.text = "Alle Rahmen prüfen"
	check_button.theme_type_variation = &"SecondaryButton"
	check_button.pressed.connect(_on_check_frames_pressed)
	_add_to_grid(check_button)


## Lange Knopftexte brechen um, statt die Spalte zu verbreitern (sonst ragt das Hauptfenster über
## den Bildschirm hinaus); die Spalten teilen sich die Breite.
func _add_to_grid(grid_button: Button) -> void:
	grid_button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	grid_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_button_grid.add_child(grid_button)


## Schreibt je Rahmen eine Zeile in die Konsole und meldet die Zahl der Rahmen, die nicht ins aktive
## Raster passen.
func _on_check_frames_pressed() -> void:
	var game_content := GameState.game_content
	var report_lines := FrameCatalogCheck.build_report(
		_collect_frame_items(), game_content.inventory_grid_config.active_grid_size
	)
	var misfit_count := 0
	for report_line in report_lines:
		print(report_line)
		if report_line.contains("NICHT"):
			misfit_count += 1
	_message_label.text = (
		"%d Rahmen geprüft, %d passen nicht ins aktive Raster (siehe Konsole)."
		% [report_lines.size(), misfit_count]
	)
	_message_label.visible = true


func _on_give_frame_pressed(frame_item: GridEquipmentItemDef) -> void:
	var outcome := GameState.add_debug_equipment_to_storage(frame_item.id)
	if outcome.is_ok:
		_message_label.text = "%s ins Lager gelegt." % frame_item.display_name
	else:
		_message_label.text = outcome.message
	_message_label.visible = true


func _on_give_artwork_ring_pressed(ring_item: ItemDef, effect: ArtworkEffectDef) -> void:
	var outcome := GameState.add_debug_equipment_to_storage(
		ring_item.id, ItemQuality.Tier.ARTWORK, effect.id
	)
	if outcome.is_ok:
		_message_label.text = (
			"%s (Kunstwerk, %s) ins Lager gelegt." % [ring_item.display_name, effect.display_name]
		)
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
