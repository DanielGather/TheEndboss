class_name DebugItemGiver
extends VBoxContainer
## Der Debug-Item-Geber (Beschluss 23): je ein Knopf für jeden Rohstoff und Barren, der die
## eingestellte Menge gibt. Ohne Bergbau gibt es vor dem Dungeon keine Rohstoffquelle, Schmelze und
## Schmiede wären sonst nicht zu testen. Dazu je ein Knopf "Rahmen ins Lager" (PRD Juwelier 11),
## um Rahmen ohne Herstellen auszuprobieren: nach Katalog sortiert, die Gruppe vor dem Namen. Der
## Knopf "Alle Rahmen prüfen" schreibt für jeden Rahmen eine Zeile in die Konsole (PRD
## Rahmenkatalog 6). Dazu je Relikt ein Knopf mit einem Regler für den Wurf (PRD_Sockel_Praegen 11)
## und eine Zeile für verderbte Runen mit Stufe und Bonus (PRD Barriere/Schwarzglut/Verderben 7).
## Dazu das Formular „Stück mit Werten“ (`DebugGearForm`, Item-Umbau Teil 1, Etappe 11) und die
## Zeile „Werkbank“ (kostenlos, Ausgang des Verderbens erzwingen, `DebugWorkbenchRow`, Teil 2).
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

## Der Wurf der Relikte aus dem Geber (0 bis 100 %, PRD_Sockel_Praegen 11); null ohne Relikte.
var _relic_roll_slider: HSlider = null
## Der Typ der Rahmen aus dem Geber (Metadaten: Typ-ID, leer = fester Wurf); null ohne Rahmen.
var _frame_type_option: OptionButton = null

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
		_add_frame_type_row()
	_add_artwork_ring_buttons()
	_add_artwork_armor_buttons()
	_add_bag_buttons()
	_add_unique_buttons()
	_add_relic_buttons()
	_add_staff_and_rune_buttons()
	_add_rune_word_buttons()
	_add_corrupted_rune_row()
	_add_gear_form()
	_add_workbench_row()
	_add_unique_pity_row()


## Die Zeile „Pech-Ausgleich der Unikate“ (Item-Umbau Teil 3, Etappe 7).
func _add_unique_pity_row() -> void:
	if GameState.game_content.dungeon == null or GameState.game_content.dungeon.pity_rules == null:
		return
	var pity_row := DebugUniquePityRow.new()
	add_child(pity_row)
	move_child(pity_row, _button_grid.get_index())


## Das Formular „Stück mit Werten“ (Item-Umbau Teil 1, Etappe 11): ein Rüstungs- oder Schmuckstück
## mit gewähltem Grundwert, zwei Affixen, Tiers, Würfen, Qualität und Sockeln ins Lager.
func _add_gear_form() -> void:
	if GameState.game_content.gear_affixes == null:
		return
	var gear_form := DebugGearForm.new()
	add_child(gear_form)
	move_child(gear_form, _button_grid.get_index())


## Die Zeile „Werkbank“ (Item-Umbau Teil 2, Etappe 7): kostenlos umschmieden, Ausgang des
## Verderbens erzwingen.
func _add_workbench_row() -> void:
	var reforge := GameState.game_content.reforge_config
	if reforge == null or reforge.corruption == null:
		return
	var workbench_row := DebugWorkbenchRow.new()
	add_child(workbench_row)
	move_child(workbench_row, _button_grid.get_index())


## Je Stab ein Knopf (ins Lager) und je Rune und Stufe einer (PRD Stäbe/Runen/Passivbaum).
func _add_staff_and_rune_buttons() -> void:
	var game_content := GameState.game_content
	for item in game_content.items:
		if not item is StaffItemDef:
			continue
		var staff_button := Button.new()
		staff_button.text = "[Stab] %s ins Lager" % item.display_name
		staff_button.theme_type_variation = &"SecondaryButton"
		staff_button.pressed.connect(_on_give_bag_pressed.bind(item))
		_add_to_grid(staff_button)
	if game_content.runes == null:
		return
	for rune_item_id in game_content.runes.get_item_ids():
		var rune_item := game_content.runes.get_item(rune_item_id)
		var rune_button := Button.new()
		rune_button.text = "[Rune] +%d %s" % [config.runes_per_click, rune_item.display_name]
		rune_button.theme_type_variation = &"SecondaryButton"
		rune_button.pressed.connect(_on_give_rune_pressed.bind(rune_item))
		_add_to_grid(rune_button)
	# Auslöser-Runen (PRD Zauber, Auslöser, Runenwörter 5.3): bis Etappe 11 nur hier zu bekommen.
	for trigger_item_id in game_content.runes.get_trigger_item_ids():
		var trigger_item := game_content.runes.get_trigger_item(trigger_item_id)
		var trigger_button := Button.new()
		trigger_button.text = (
			"[Auslöser] +%d %s" % [config.runes_per_click, trigger_item.display_name]
		)
		trigger_button.theme_type_variation = &"SecondaryButton"
		trigger_button.pressed.connect(_on_give_rune_pressed.bind(trigger_item))
		_add_to_grid(trigger_button)


## Zwei Knöpfe für die Runenwörter (PRD Zauber, Auslöser, Runenwörter 7): alle aufdecken (zeigt die
## Seite „Runenwörter“ vollständig und den Entdeckungs-Effekt) oder alle vergessen (um das Entdecken
## neu auszuprobieren).
func _add_rune_word_buttons() -> void:
	if GameState.game_content.runes == null or GameState.game_content.runes.words == null:
		return
	for reveal_all: bool in [true, false]:
		var word_button := Button.new()
		word_button.text = (
			"[Runenwort] Alle aufdecken" if reveal_all else "[Runenwort] Alle vergessen"
		)
		word_button.theme_type_variation = &"SecondaryButton"
		word_button.pressed.connect(_on_rune_words_pressed.bind(reveal_all))
		_add_to_grid(word_button)


func _on_rune_words_pressed(reveal_all: bool) -> void:
	var outcome := GameState.set_debug_known_rune_words(reveal_all)
	if outcome.is_ok:
		_message_label.text = (
			"Alle Runenwörter aufgedeckt." if reveal_all else "Alle Runenwörter vergessen."
		)
	else:
		_message_label.text = outcome.message
	_message_label.visible = true


## Eine Zeile für verderbte Runen (PRD Barriere/Schwarzglut/Verderben 7): Rune, Stufe (bis
## `max_item_level`) und Bonus wählen (Elementgeprägt je Element), dann ins Lager. So lässt sich
## jeder Bonus ausprobieren, ohne zu würfeln.
func _add_corrupted_rune_row() -> void:
	var catalog := GameState.game_content.runes
	if catalog == null or catalog.corruption == null:
		return
	var row := HFlowContainer.new()
	var rune_option := OptionButton.new()
	for rune in catalog.support_runes:
		rune_option.add_item(rune.display_name)
		rune_option.set_item_metadata(rune_option.item_count - 1, rune.id)
	var level_option := OptionButton.new()
	for level in range(1, catalog.config.max_item_level + 1):
		level_option.add_item("Stufe %d" % level, level)
	level_option.select(catalog.config.max_level - 1)
	var bonus_option := OptionButton.new()
	bonus_option.add_item("Kein Bonus")
	bonus_option.set_item_metadata(0, [&"", Element.Kind.NONE])
	for bonus in catalog.corruption.bonuses:
		var elements: Array[Element.Kind] = [Element.Kind.NONE]
		if not bonus.rolled_elements.is_empty():
			elements = bonus.rolled_elements
		for element in elements:
			var suffix := "" if element == Element.Kind.NONE else " (%s)" % _element_name(element)
			bonus_option.add_item(bonus.display_name + suffix)
			bonus_option.set_item_metadata(bonus_option.item_count - 1, [bonus.id, element])
	var give_button := Button.new()
	give_button.text = "[Verderbt] ins Lager"
	give_button.theme_type_variation = &"SecondaryButton"
	give_button.pressed.connect(
		func() -> void: _on_give_corrupted_pressed(rune_option, level_option, bonus_option)
	)
	for control: Control in [rune_option, level_option, bonus_option, give_button]:
		row.add_child(control)
	add_child(row)
	move_child(row, _button_grid.get_index())


func _on_give_corrupted_pressed(
	rune_option: OptionButton, level_option: OptionButton, bonus_option: OptionButton
) -> void:
	var rune_id: StringName = rune_option.get_selected_metadata()
	var bonus_pick: Array = bonus_option.get_selected_metadata()
	var outcome := GameState.add_debug_corrupted_rune(
		rune_id, level_option.get_selected_id(), bonus_pick[0], bonus_pick[1]
	)
	_message_label.text = (
		(
			"Verderbte Rune %s, %s, %s ins Lager gelegt."
			% [
				rune_option.get_item_text(rune_option.selected),
				level_option.get_item_text(level_option.selected),
				bonus_option.get_item_text(bonus_option.selected)
			]
		)
		if outcome.is_ok
		else outcome.message
	)
	_message_label.visible = true


func _element_name(element: Element.Kind) -> String:
	var elements := GameState.game_content.element_config
	var element_def := elements.get_element(element) if elements != null else null
	return element_def.display_name if element_def != null else str(element)


func _on_give_rune_pressed(rune_item: StackableItemDef) -> void:
	var outcome := GameState.add_debug_runes(rune_item.id, config.runes_per_click)
	_message_label.text = (
		"%d× %s gegeben." % [config.runes_per_click, rune_item.display_name]
		if outcome.is_ok
		else outcome.message
	)
	_message_label.visible = true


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


## Je Tasche ein Knopf: eine leere Tasche ins Lager (PRD Essenzen 6, Etappe 1), z. B. die
## Essenz-Tasche für einen Spielstand, der sie noch nicht hat.
func _add_bag_buttons() -> void:
	for item in GameState.game_content.items:
		if not item is BagItemDef:
			continue
		var bag_button := Button.new()
		bag_button.text = "[Tasche] %s ins Lager" % item.display_name
		bag_button.theme_type_variation = &"SecondaryButton"
		bag_button.pressed.connect(_on_give_bag_pressed.bind(item))
		_add_to_grid(bag_button)


## Je Unikat ein Knopf: ein gewürfeltes Stück ins Lager (PRD Boss-Ressourcen und Unikate 7).
func _add_unique_buttons() -> void:
	for item in GameState.game_content.items:
		var equipment := item as GridEquipmentItemDef
		if equipment == null or not equipment.is_unique():
			continue
		var unique_button := Button.new()
		unique_button.text = "[Unikat] %s ins Lager" % item.display_name
		unique_button.theme_type_variation = &"SecondaryButton"
		unique_button.pressed.connect(_on_give_unique_pressed.bind(item))
		_add_to_grid(unique_button)


func _on_give_unique_pressed(unique_item: ItemDef) -> void:
	var outcome := GameState.add_debug_unique(unique_item.id)
	_message_label.text = (
		"%s ins Lager gelegt." % unique_item.display_name if outcome.is_ok else outcome.message
	)
	_message_label.visible = true


func _on_give_bag_pressed(bag_item: ItemDef) -> void:
	var outcome := GameState.add_debug_equipment_to_storage(bag_item.id)
	_message_label.text = (
		"%s ins Lager gelegt." % bag_item.display_name if outcome.is_ok else outcome.message
	)
	_message_label.visible = true


## Ein Regler für den Wurf und je Relikt ein Knopf: das Relikt mit diesem Wurf ins Lager.
func _add_relic_buttons() -> void:
	var relics := GameState.game_content.relics
	if relics == null or relics.relics.is_empty():
		return
	var roll_label := Label.new()
	_relic_roll_slider = HSlider.new()
	_relic_roll_slider.max_value = 100.0
	_relic_roll_slider.step = 1.0
	_relic_roll_slider.value = 50.0
	_relic_roll_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_relic_roll_slider.value_changed.connect(
		func(roll_percent: float) -> void: roll_label.text = "Relikt-Wurf %d %%" % roll_percent
	)
	roll_label.text = "Relikt-Wurf %d %%" % _relic_roll_slider.value
	var roll_row := HBoxContainer.new()
	roll_row.add_child(roll_label)
	roll_row.add_child(_relic_roll_slider)
	add_child(roll_row)
	move_child(roll_row, _button_grid.get_index())
	var all_button := Button.new()
	all_button.text = "[Relikt] Alle Relikte ins Lager"
	all_button.theme_type_variation = &"SecondaryButton"
	all_button.pressed.connect(_on_give_all_relics_pressed)
	_add_to_grid(all_button)
	for relic in relics.relics:
		var relic_button := Button.new()
		relic_button.text = "[Relikt] %s ins Lager" % relic.display_name
		relic_button.theme_type_variation = &"SecondaryButton"
		relic_button.pressed.connect(_on_give_relic_pressed.bind(relic))
		_add_to_grid(relic_button)


## Alle Relikte des Katalogs mit dem eingestellten Wurf, so viele das Lager fasst
## (PRD_Relikte_Katalog 11).
func _on_give_all_relics_pressed() -> void:
	var given := 0
	for relic in GameState.game_content.relics.relics:
		if GameState.add_debug_relic(relic.id, _relic_roll_slider.value / 100.0).is_ok:
			given += 1
	_message_label.text = "%d Relikte ins Lager gelegt." % given
	_message_label.visible = true


func _on_give_relic_pressed(relic: RelicDef) -> void:
	var roll_t := _relic_roll_slider.value / 100.0
	var outcome := GameState.add_debug_relic(relic.id, roll_t)
	if outcome.is_ok:
		_message_label.text = (
			"%s (Wurf %d %%) ins Lager gelegt." % [relic.display_name, roll_t * 100.0]
		)
	else:
		_message_label.text = outcome.message
	_message_label.visible = true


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


## Eine Auswahl für den Typ der Rahmen aus dem Geber (PRD Barriere/Schwarzglut/Verderben 7): z. B.
## „Schutz“, um die Barriere ohne Glück beim Herstellen auszuprobieren.
func _add_frame_type_row() -> void:
	var frame_types := GameState.game_content.frame_types
	if frame_types == null:
		return
	_frame_type_option = OptionButton.new()
	_frame_type_option.add_item("Rahmen-Typ: fester Wurf")
	_frame_type_option.set_item_metadata(0, "")
	for type_def in frame_types.types:
		_frame_type_option.add_item("Rahmen-Typ: %s" % type_def.display_name)
		_frame_type_option.set_item_metadata(_frame_type_option.item_count - 1, type_def.id)
	add_child(_frame_type_option)
	move_child(_frame_type_option, _button_grid.get_index())


func _on_give_frame_pressed(frame_item: GridEquipmentItemDef) -> void:
	var frame_type_id: String = (
		_frame_type_option.get_selected_metadata() if _frame_type_option != null else ""
	)
	var outcome := GameState.add_debug_equipment_to_storage(
		frame_item.id, ItemQuality.Tier.NORMAL, "", frame_type_id
	)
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
