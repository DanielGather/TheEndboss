class_name GridItemLook
extends RefCounted
## Was ein Item im Raster zeigt: Es füllt eine `GridItemView` mit Werten, Qualität, den Zeilen des
## Infokastens, Sockeln und Marken und gibt die Werte für `show_entry` zurück.
## Aus `ItemGridBoard` herausgelöst (PRD Item-Affixe, Etappe 1), damit das Raster unter der
## Zeilen-Grenze bleibt und die Anzeige eines Stücks einen eigenen Ort hat. Liest wie das Raster den
## `GameState`; hält keinen Spielzustand.

## Farben, Maße und Texte des Rasters.
var ui_config: InventoryGridUiConfig
## Farben und Texte der Rahmen.
var frame_ui_config: FrameUiConfig
## Texte und Farbe des Verkaufswerts; `null` = keine Zeile dazu.
var sale_ui_config: SaleUiConfig
## Welches Raster die Items zeigt (im Lager sind Rahmen gedämpft).
var grid_name: GridLayouts.GridName = GridLayouts.GridName.ACTIVE
## Die Rahmen-Boni dieses Rasters (leer außerhalb des aktiven Rasters).
var frame_result: FrameBonusResult = FrameBonusResult.new()
## Die Rahmen dieses Rasters nach Instanz-ID.
var frame_items: Dictionary[String, GridEquipmentItemDef] = {}


static func create(
	grid_ui_config: InventoryGridUiConfig,
	frame_config: FrameUiConfig,
	sale_config: SaleUiConfig,
	shown_grid_name: GridLayouts.GridName,
	shown_frame_result: FrameBonusResult,
	shown_frame_items: Dictionary[String, GridEquipmentItemDef]
) -> GridItemLook:
	var look := GridItemLook.new()
	look.ui_config = grid_ui_config
	look.frame_ui_config = frame_config
	look.sale_ui_config = sale_config
	look.grid_name = shown_grid_name
	look.frame_result = shown_frame_result
	look.frame_items = shown_frame_items
	return look


## Der Typ dieses Rahmens (gewürfelt oder, ohne Eintrag, der feste aus der Instanz-ID).
static func get_frame_type(frame_instance_id: String) -> FrameTypeDef:
	return FrameTypeRoll.resolve(
		frame_instance_id,
		GameState.save_data.meta_progression.frame_types,
		GameState.game_content.frame_types
	)


## Füllt die Ansicht für diesen Eintrag. Ausrüstung bekommt Werte und Qualität, ein Relikt seinen
## Look (Stufe, Wurf), Material eine Mengenzahl, eine Tasche Marke, Streifen und ihre Zeilen im
## Infokasten. Vor `add_child` und `show_entry` aufrufen.
func apply(view: GridItemView, grid_entry: GridItemEntry, item: ItemDef) -> Shown:
	var shown := Shown.new()
	var equipment := item as GridEquipmentItemDef
	if equipment != null:
		var quality_tier := ItemQuality.get_tier(
			GameState.save_data.item_qualities, grid_entry.instance_id
		)
		var item_affixes := GameState.save_data.meta_progression.gear.get_affixes(
			grid_entry.instance_id
		)
		shown.item_stats = CharacterStats.compute_item_stats(
			item.id,
			GameState.game_content,
			frame_result.get_stat_bonus(grid_entry.instance_id),
			GameState.game_content.quality_config.get_stat_factor(quality_tier),
			item_affixes
		)
		if item_affixes != null and item_affixes.is_corrupted:
			_set_corrupted_gear(view)
		if item_affixes != null and GameState.game_content.gear_affixes != null:
			view.affix_lines = GearAffixLines.build(
				item_affixes,
				GameState.game_content.gear_affixes,
				GameState.game_content.quality_config.get_stat_factor(quality_tier),
				frame_result.get_stat_bonus(grid_entry.instance_id)
			)
		_set_frame_look(view, grid_entry, equipment)
		_set_sockets(view, grid_entry, equipment, quality_tier)
		if equipment is StaffItemDef:
			_set_staff_runes(view, grid_entry, equipment as StaffItemDef, quality_tier)
		view.sale_line = _build_sale_line(item.id, quality_tier)
		if sale_ui_config != null:
			view.sale_color = sale_ui_config.gold_color
		view.quality_look = QualityLook.create(
			equipment,
			quality_tier,
			GameState.save_data.item_artwork_effects.get(grid_entry.instance_id, ""),
			GameState.game_content
		)
		if equipment.is_unique() and GameState.game_content.gear_affixes.unique != null:
			_set_unique(view, equipment, quality_tier)
	elif item is RelicItemDef:
		var relic := (item as RelicItemDef).relic
		var rolls_t: PackedFloat32Array = GameState.get_relics().relic_rolls.get(
			grid_entry.instance_id, PackedFloat32Array()
		)
		view.quality_look = RelicLook.create(relic, rolls_t, GameState.game_content)
		view.value_text = relic.get_badge_text(rolls_t)
	elif item is CorruptedRuneItemDef:
		_set_corrupted_rune(view, grid_entry, item as CorruptedRuneItemDef)
	elif item is TriggerRuneItemDef:
		view.extra_tooltip_lines = RuneTexts.build_trigger_item_lines(
			item as TriggerRuneItemDef, GameState.game_content, GameState.game_content.runes.ui
		)
	elif item is RuneItemDef:
		var loadout := GameState.get_staff_loadout() as StaffLoadout
		view.extra_tooltip_lines = RuneTexts.build_item_lines(
			item as RuneItemDef,
			GameState.game_content,
			GameState.game_content.runes.ui,
			loadout.skill_rune if loadout != null else null
		)
		_append_rune_crit_block(view, (item as RuneItemDef).support_rune)
	else:
		view.extra_tooltip_lines = _build_container_lines(grid_entry, item)
		if _opens_window(item):
			view.hint_tooltip_lines = [ui_config.tooltip_bag_hint] as Array[String]
		view.has_stripes = ItemCategory.is_container_kind(ItemCategory.of(item))
		view.marker_text = _build_marker_text(grid_entry, item)
	return shown


## "Verkaufswert: 6 Gold" (PRD Gold 4); ohne Goldwerte im Inhalt keine Zeile.
func _build_sale_line(item_id: String, quality_tier: ItemQuality.Tier) -> String:
	if sale_ui_config == null or GameState.game_content.gold_config == null:
		return ""
	var sale_value := ItemSaleValue.get_value(item_id, quality_tier, GameState.game_content)
	return sale_ui_config.tooltip_format.format({"gold": sale_ui_config.format_gold(sale_value)})


## Die Marke oben links: bei einer Tasche ihre Innengröße ("▦ 5×4"), bei einer Station "⚒", sonst
## keine.
func _build_marker_text(grid_entry: GridItemEntry, item: ItemDef) -> String:
	if item is StationItemDef:
		return ui_config.station_marker_text
	var bag := item as BagItemDef
	if bag == null or bag.container_def == null:
		return ""
	var inner := _get_bag_size(grid_entry, bag)
	return ui_config.bag_marker_format % [inner.x, inner.y]


## Öffnet ein Doppelklick dieses Item in einem Fenster (eine Tasche mit Innenraster, eine Station)?
func _opens_window(item: ItemDef) -> bool:
	var bag := item as BagItemDef
	return item is StationItemDef or (bag != null and bag.container_def != null)


## Zeilen im Infokasten: bei einem Stapel "27 / 50 im Stapel", bei einer Tasche Innengröße und
## Filter und der Hinweis zum Öffnen.
func _build_container_lines(grid_entry: GridItemEntry, item: ItemDef) -> Array[String]:
	var lines: Array[String] = []
	var stackable := item as StackableItemDef
	if stackable != null:
		lines.append(
			ui_config.tooltip_stack_format.format(
				{"count": grid_entry.count, "max": stackable.stack_max}
			)
		)
	var bag := item as BagItemDef
	if bag != null and bag.container_def != null:
		var inner := _get_bag_size(grid_entry, bag)
		lines.append(
			ui_config.tooltip_bag_format.format(
				{
					"width": inner.x,
					"height": inner.y,
					"filter": _build_filter_text(bag.container_def)
				}
			)
		)
	return lines


## Die Innengröße dieser Tasche samt Ausbau.
func _get_bag_size(grid_entry: GridItemEntry, bag: BagItemDef) -> Vector2i:
	var growth := GameState.save_data.holdings.growth
	return growth.grow_bag(grid_entry.instance_id, bag.container_def).size


## Die erlaubten Kategorien einer Tasche als Text ("Material, Schmuck"), "Alles" ohne Filter.
func _build_filter_text(container_def: ContainerDef) -> String:
	if container_def.accepted_categories.is_empty() and container_def.accepted_item_ids.is_empty():
		return ui_config.bag_filter_all_text
	var names: Array[String] = []
	for kind in container_def.accepted_categories:
		names.append(ui_config.get_kind_text(kind))
	# Einzeln genannte Items (z. B. die Taschen, die ein Rucksack aufnimmt) mit ihrem Namen.
	for accepted_id in container_def.accepted_item_ids:
		var accepted_item := GameState.game_content.get_item(accepted_id)
		names.append(accepted_id if accepted_item == null else accepted_item.display_name)
	return ui_config.bag_filter_separator.join(names)


## Rahmenfarbe und Zusatzzeilen des Infokastens: für einen Rahmen sein Typ, seine Boni und der
## Stand, für ein Item der Bonus seines Rahmens und der des voll umrahmten Rasters.
func _set_frame_look(
	view: GridItemView, grid_entry: GridItemEntry, item: GridEquipmentItemDef
) -> void:
	var game_content := GameState.game_content
	if not CharacterStats.is_jewelcrafting_enabled(game_content):
		return
	if item.frame != null:
		view.tile_tint = _dim_if_in_storage(frame_ui_config.frame_color)
		var status: FrameStatus = frame_result.frame_statuses.get(grid_entry.instance_id, null)
		var type_def := get_frame_type(grid_entry.instance_id)
		view.extra_tooltip_lines = FrameTooltipLines.for_frame(
			type_def, item.shape, status, game_content.frame_types, frame_ui_config
		)
		return

	var lines: Array[String] = []
	var frame_instance_id: String = frame_result.frame_of_item.get(grid_entry.instance_id, "")
	if not frame_instance_id.is_empty() and frame_items.has(frame_instance_id):
		lines.append(
			FrameTooltipLines.for_item_in_frame(
				frame_items[frame_instance_id].display_name,
				frame_result.frame_statuses[frame_instance_id],
				game_content.frame_types,
				frame_ui_config
			)
		)
	if frame_result.is_grid_full:
		lines.append(FrameTooltipLines.for_full_grid(game_content.frame_types, frame_ui_config))
	view.extra_tooltip_lines = lines


## Eine verderbte Rune (PRD Barriere/Schwarzglut/Verderben 6.4): ihr Zusatzbonus als Zeile in seiner
## Akzentfarbe, darunter wozu sie passt und ihre Wirkung.
## Verderbte Ausrüstung: der Rahmen der verderbten Runen und eine Zeile im Infokasten.
func _set_corrupted_gear(view: GridItemView) -> void:
	var corruption := GameState.game_content.reforge_config.corruption
	view.is_corrupted_gear = true
	view.accent_tooltip_line = corruption.corrupted_note
	view.accent_tooltip_color = corruption.corrupted_text_color


## Trägt der Spieler ein Unikat, dessen Krit-Regel diese Rune aussticht, sagt es eine Zeile (PRD
## Boss-Ressourcen und Unikate 5.2).
func _append_rune_crit_block(view: GridItemView, rune: SupportRuneDef) -> void:
	var game_content := GameState.game_content
	if game_content.gear_affixes == null:
		return
	var block_line := UniqueTexts.describe_rune_crit_block(
		rune,
		GameState.get_active_unique_items(),
		game_content.gear_affixes.unique,
		game_content.runes.ui
	)
	if not block_line.is_empty():
		view.extra_tooltip_lines.append(block_line)


## Ein Unikat (PRD Boss-Ressourcen und Unikate 5.1): sein eigener Look mit Effekt und rotem Preis,
## oben die Seltenheit in ihrer Farbe.
func _set_unique(
	view: GridItemView, equipment: GridEquipmentItemDef, quality_tier: ItemQuality.Tier
) -> void:
	var unique_config := GameState.game_content.gear_affixes.unique
	view.quality_look = QualityLook.create_unique(equipment, quality_tier, GameState.game_content)
	view.accent_tooltip_line = unique_config.rarity_name
	view.accent_tooltip_color = unique_config.rarity_color


func _set_corrupted_rune(
	view: GridItemView, grid_entry: GridItemEntry, item: CorruptedRuneItemDef
) -> void:
	var game_content := GameState.game_content
	var ui := game_content.runes.ui
	var piece := GameState.get_corrupted_runes().get_rune(grid_entry.instance_id)
	var bonus := RuneTexts.find_bonus(piece, game_content)
	if bonus != null:
		view.accent_tooltip_line = game_content.runes.corruption.bonus_line_format.format(
			{"bonus": bonus.display_name}
		)
		view.accent_tooltip_color = bonus.accent_color
	view.corrupted_bonus = bonus
	view.extra_tooltip_lines = RuneTexts.build_corrupted_item_lines(item, ui, bonus)
	view.detail_tooltip_lines = RuneTexts.build_corrupted_detail_lines(
		item.support_rune, item.level, bonus, game_content
	)


## Sockel-Punkte und die Zeilen der Sockel unter den übrigen Zeilen (PRD_Sockel_Praegen 5.3).
## Ein Stab zeigt seine Runenplätze als Punkte (wie Sockel) und im Infokasten seine Eigenschaft in
## seiner Akzentfarbe, die Plätze und die Runen darin.
func _set_staff_runes(
	view: GridItemView,
	grid_entry: GridItemEntry,
	staff: StaffItemDef,
	quality_tier: ItemQuality.Tier
) -> void:
	var game_content := GameState.game_content
	if game_content.runes == null or game_content.staff_config == null:
		return
	var rune_set := GameState.get_staff_runes().get_set(grid_entry.instance_id)
	var staff_rules := GameState.get_staff_rune_rules()
	var pips := RuneWordPips.build(
		staff,
		quality_tier,
		rune_set,
		game_content,
		grid_entry.instance_id,
		GameState.get_corrupted_runes(),
		staff_rules
	)
	view.socket_colors = pips.colors
	view.socket_links = pips.links
	view.socket_link_colors = pips.link_colors
	view.socket_pips_along_shape = true
	view.accent_tooltip_line = StaffTexts.describe_trait(staff, game_content.staff_config)
	view.accent_tooltip_color = staff.accent_color
	view.extra_tooltip_lines.append_array(
		RuneTexts.build_staff_lines(
			staff,
			quality_tier,
			rune_set,
			game_content,
			game_content.runes.ui,
			grid_entry.instance_id,
			GameState.get_corrupted_runes(),
			staff_rules
		)
	)


func _set_sockets(
	view: GridItemView,
	grid_entry: GridItemEntry,
	equipment: GridEquipmentItemDef,
	quality_tier: ItemQuality.Tier
) -> void:
	var game_content := GameState.game_content
	var sockets := ItemSockets.of(
		grid_entry.instance_id,
		equipment,
		quality_tier,
		GameState.get_relics(),
		game_content,
		GameState.save_data.meta_progression.gear
	)
	view.socket_colors = SocketPips.build_colors(sockets, game_content)
	view.socket_links = SocketPips.build_links(sockets)
	view.socket_lines = SocketPips.build_lines(sockets, game_content)
	view.detail_tooltip_lines = SocketPips.build_detail_lines(sockets, game_content)


func _dim_if_in_storage(color: Color) -> Color:
	var shown_color := color
	if grid_name == GridLayouts.GridName.STORAGE:
		shown_color.a *= frame_ui_config.storage_dim_factor
	return shown_color


## Was `apply` für `GridItemView.show_entry` errechnet hat.
class Shown:
	extends RefCounted

	## Die Werte des Stücks, wie der Infokasten sie zeigt (leer bei allem außer Ausrüstung).
	var item_stats: StatBlock = StatBlock.new()
