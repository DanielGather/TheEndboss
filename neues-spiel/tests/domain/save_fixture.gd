class_name SaveFixture
extends RefCounted
## Test-Hilfe für die Spielstand-Tests: der echte Inhalt und ein Spielstand, in dem jedes Feld einen
## Wert hat. Er ist gültig für den echten Inhalt (`game_content.tres`) und für die Prüfungen von
## `SaveData.from_dict`:
##   - Skills: Schmelzen Level 3 mit 150 XP, Schmieden Level 2 mit 70 XP
##   - aktives Raster: crafted-0 (gear_head, 2 x 2) bei Spalte 0, Zeile 0
##   - Lager: starter-0-gear_head (2 x 2) bei 0,0; crafted-1 (gear_hands, 2 x 2) bei 2,0;
##     boss-loot-0 (warlock_ring, 1 Zelle) bei 4,0; die Tasche starter-bag-0-bag_ore (2 x 2) bei
##     5,0; ein Stapel stack-0 mit 4 Kupferbarren bei 0,2
##   - Erzbeutel: stack-1 mit 12 Kupfererz bei 0,0
##   - next_stack_number 2
##   - Account-Stats: 2 gefertigt, 480.5 Schaden, 17 Kills, beste Laufzeit 125000 ms, beste Kills
##     40, Spielzeit 3600000 ms
##   - Upgrades: boss-loot-0 auf Stufe 1 (warlock_ring hat 3 Stufen)
##   - gewürfelte Werte (`meta_progression.gear`): keine; ein Test, der Werte braucht, gibt sie
##     einem Stück ausdrücklich (`rolled_piece`, `with_affixes`, `with_gear_piece`)
##   - Boss: warlock mit 5 Versuchen, 2 Siegen und Bestzeit 90000 ms (Unix 1, Version 0.1.0);
##     1 abgeholte Beute (boss-loot-0)

const GAME_CONTENT_PATH: String = "res://src/config/game_content.tres"


## Die echten Inhalte, aber mit Starter-Items im Lager: Im Spiel beginnt man ohne Items, viele Tests
## brauchen aber welche zum Verschieben.
static func load_content() -> GameContent:
	var content := (load(GAME_CONTENT_PATH) as GameContent).duplicate() as GameContent
	content.inventory_grid_config = content.inventory_grid_config.duplicate() as InventoryGridConfig
	content.inventory_grid_config.starter_storage_item_ids = (
		["gear_head", "gear_hands", "gear_feet"] as Array[String]
	)
	content.inventory_grid_config.starter_bag_item_ids = [] as Array[String]
	# Auch ohne Starter-Stab: Die Tests legen ihre Raster selbst fest. Den Starter-Stab prüfen
	# `test_staff_starter.gd` und die Tests der Stäbe mit dem echten Inhalt.
	content.staff_config = content.staff_config.duplicate() as StaffConfig
	content.staff_config.starter_staff_item_id = ""
	content.inventory_grid_config.starter_station_item_ids = [] as Array[String]
	# Die Navigation behält Schmelze (die Tests der Hauptszene prüfen sie); die Stationen im Lager
	# prüfen ihre eigenen Tests.
	content.feature_flags = content.feature_flags.duplicate() as FeatureFlags
	content.feature_flags.stations_in_inventory = false
	return content


## Der Spielstand mit einem Lehrlingsstab samt Fertigkeits-Rune im aktiven Raster (Instanz
## "test-staff", an der ersten freien Stelle): Ohne ihn startet kein Lauf und kein Boss-Kampf.
static func with_staff(save_data: SaveData, content: GameContent) -> SaveData:
	var active_def := save_data.holdings.get_container_def(ContainerIds.ACTIVE, content)
	var addition := InventoryGrid.add_item_to_grid(
		save_data.active_grid,
		active_def.size,
		content.get_item_shapes_by_item_id(),
		"novice_staff",
		"test-staff",
		active_def.frames_as_outline
	)
	var rune_set := StaffRuneSet.create(content.staff_config.starter_skill_rune_id)
	return save_data.with_active_grid((addition as GridAddition).entries).with_meta_progression(
		save_data.meta_progression.with_staff_runes(
			save_data.meta_progression.staff_runes.with_set("test-staff", rune_set)
		)
	)


## Ein gewürfelter Platz mit festem Tier und Wurf, z. B. `rolled(&"life", 6, 0.0)`.
static func rolled(affix_id: StringName, tier: int, roll_t: float) -> RolledAffix:
	return RolledAffix.create(affix_id, tier, roll_t)


## Die Werte eines Stücks, ausdrücklich gesetzt statt gewürfelt: der Grundwert (Affix, Tier, Wurf)
## und seine Affixe (`rolled(...)`). So rechnet ein Test die erwarteten Werte von Hand aus der
## `gear_affix_config.tres`: Wert = Bereich des Tiers an der Stelle des Wurfs, als Grundwert mal
## 1,5, gerundet auf den Schritt des Affixes; danach mal Qualität und Rahmen.
## Beispiel: `rolled_piece(&"life", 6, 0.0)` gibt 6 * 1,5 = 9 Leben.
static func rolled_piece(
	base_affix_id: StringName,
	base_tier: int,
	base_roll_t: float,
	affixes: Array[RolledAffix] = [],
	socket_count: int = 0,
	origin_id: String = "test"
) -> ItemAffixes:
	return ItemAffixes.create(
		rolled(base_affix_id, base_tier, base_roll_t), affixes, socket_count, origin_id
	)


## Der Helm der Tests: Grundwert Leben T6 mit Wurf 0 (6 * 1,5 = 9 Leben), der Affix
## Lebensregeneration T6 mit Wurf 0 (0,04 Leben/s) und ein Sockel.
static func hat_values() -> ItemAffixes:
	return rolled_piece(&"life", 6, 0.0, [rolled(&"life_regen", 6, 0.0)], 1)


## Ein Bestand gewürfelter Werte: Instanz-ID -> Werte.
static func gear_store(values_by_instance_id: Dictionary[String, ItemAffixes]) -> GearAffixStore:
	var gear := GearAffixStore.create_empty()
	for instance_id in values_by_instance_id:
		gear = gear.with_piece(instance_id, values_by_instance_id[instance_id])
	return gear


## Der Spielstand, in dem das Stück mit dieser Instanz-ID (es liegt schon in einem Raster) diese
## Werte trägt.
static func with_affixes(
	save_data: SaveData, instance_id: String, item_affixes: ItemAffixes
) -> SaveData:
	return save_data.with_meta_progression(
		save_data.meta_progression.with_gear(
			save_data.meta_progression.gear.with_piece(instance_id, item_affixes)
		)
	)


## Der Spielstand mit einem weiteren Rüstungs- oder Schmuckstück samt diesen Werten, an der ersten
## freien Stelle des aktiven Rasters (`in_active_grid`) oder des Lagers. Der eine Weg, in einem
## Test ein Stück mit Werten zu bekommen (`rolled_piece`).
static func with_gear_piece(
	save_data: SaveData,
	instance_id: String,
	item_id: String,
	item_affixes: ItemAffixes,
	in_active_grid: bool,
	content: GameContent
) -> SaveData:
	var placed := save_data
	if in_active_grid:
		var active_def := save_data.holdings.get_container_def(ContainerIds.ACTIVE, content)
		var addition := InventoryGrid.add_item_to_grid(
			save_data.active_grid,
			active_def.size,
			content.get_item_shapes_by_item_id(),
			item_id,
			instance_id,
			active_def.frames_as_outline
		)
		assert(addition.is_ok, addition.message)
		placed = save_data.with_active_grid((addition as GridAddition).entries)
	else:
		var storage_addition := save_data.holdings.add_equipment_to_storage(
			item_id, instance_id, ErrorCodes.GRID_NO_SPACE, "", content
		)
		assert(storage_addition.is_ok, storage_addition.message)
		placed = save_data.with_holdings((storage_addition as HoldingsAddition).holdings)
	return with_affixes(placed, instance_id, item_affixes)


## Der Spielstand mit einer verderbten Rune (Einzelstück, PRD Barriere/Schwarzglut/Verderben 6.6)
## unter der nächsten Instanz-ID (die erste ist "corrupted-rune-0") an der ersten freien Stelle im
## Lager.
static func with_corrupted_piece(
	save_data: SaveData,
	rune_id: StringName,
	level: int,
	content: GameContent,
	bonus_id: StringName = &""
) -> SaveData:
	var store := save_data.meta_progression.corrupted_runes
	var addition := save_data.holdings.add_equipment_to_storage(
		CorruptedRuneItemDef.item_id_for(rune_id, level),
		store.next_instance_id(),
		ErrorCodes.GRID_NO_SPACE,
		"",
		content
	)
	assert(addition.is_ok, addition.message)
	return save_data.with_holdings((addition as HoldingsAddition).holdings).with_meta_progression(
		save_data.meta_progression.with_corrupted_runes(
			store.with_new_rune(rune_id, level, bonus_id)
		)
	)


## Der Bestand mit diesen Materialien als Stapel (Menge je Item-ID), abgelegt wie Beute: erst in
## passende Taschen, dann im Lager. Ersetzt das alte Mengen-Inventar der Tests.
static func holdings_with(
	materials: Dictionary[String, int], content: GameContent, base: ItemHoldings = null
) -> ItemHoldings:
	var holdings := base if base != null else ItemHoldings.create_empty()
	for item_id in materials:
		if materials[item_id] > 0:
			holdings = holdings.with_material_added(item_id, materials[item_id], content).holdings
	return holdings


## Der Spielstand mit diesen Materialien zusätzlich im Besitz.
static func with_materials(
	save_data: SaveData, materials: Dictionary[String, int], content: GameContent
) -> SaveData:
	return save_data.with_holdings(holdings_with(materials, content, save_data.holdings))


## Der Spielstand mit genau diesen Materialien: alle vorhandenen Stapel (Lager und Taschen) werden
## entfernt, die neuen als Stapel abgelegt. Ersetzt `with_inventory` der alten Tests.
static func with_only_materials(
	save_data: SaveData, materials: Dictionary[String, int], content: GameContent
) -> SaveData:
	var holdings := save_data.holdings.with_storage_grid(
		_without_stacks(save_data.holdings.storage_grid, content)
	)
	for bag_id in save_data.holdings.bag_contents:
		holdings = holdings.with_bag_entries(
			bag_id, _without_stacks(save_data.holdings.get_bag_entries(bag_id), content)
		)
	return save_data.with_holdings(holdings_with(materials, content, holdings))


static func _without_stacks(
	entries: Array[GridItemEntry], content: GameContent
) -> Array[GridItemEntry]:
	var remaining: Array[GridItemEntry] = []
	for grid_entry in entries:
		if not content.get_item(grid_entry.item_id) is StackableItemDef:
			remaining.append(grid_entry)
	return remaining


## Der Spielstand mit einem Lager, das bis zum Rand mit Ringen (eine Zelle) gefüllt ist: Es passt
## kein weiteres Stück hinein. Die Zellen in `free_cells` bleiben frei (Spalte, Zeile); der Ring
## "filler-<Spalte>-<Zeile>" liegt auf jeder anderen Zelle. Das Material liegt in einem Erzbeutel
## ("full-bag", 2 x 2) in der unteren rechten Ecke des Lagers: So verbraucht das Herstellen
## Material, ohne ein Feld im Lager freizugeben.
static func with_full_storage(
	save_data: SaveData,
	materials: Dictionary[String, int],
	content: GameContent,
	free_cells: Array[Vector2i] = []
) -> SaveData:
	var storage_size := content.inventory_grid_config.storage_grid_size
	var bag_corner := storage_size - Vector2i(2, 2)
	var storage: Array[GridItemEntry] = []
	for row in storage_size.y:
		for column in storage_size.x:
			var is_bag_cell := column >= bag_corner.x and row >= bag_corner.y
			if is_bag_cell or free_cells.has(Vector2i(column, row)):
				continue
			storage.append(
				GridItemEntry.create("filler-%d-%d" % [column, row], "warlock_ring", column, row, 0)
			)
	storage.append(GridItemEntry.create("full-bag", "bag_ore", bag_corner.x, bag_corner.y, 0))
	var holdings := save_data.holdings.with_storage_grid(storage)
	return save_data.with_holdings(holdings_with(materials, content, holdings))


## Wie `with_full_storage`, aber ohne den Erzbeutel: Auch seine vier Zellen tragen Ringe, damit
## kein Stapel (z. B. eine Rune) mehr Platz findet. Die Zellen in `free_cells` bleiben frei.
static func with_no_room(
	save_data: SaveData, content: GameContent, free_cells: Array[Vector2i] = []
) -> SaveData:
	var storage_size := content.inventory_grid_config.storage_grid_size
	var storage: Array[GridItemEntry] = []
	for row in storage_size.y:
		for column in storage_size.x:
			if free_cells.has(Vector2i(column, row)):
				continue
			storage.append(
				GridItemEntry.create("filler-%d-%d" % [column, row], "warlock_ring", column, row, 0)
			)
	return save_data.with_holdings(save_data.holdings.with_storage_grid(storage))


## Item-ID -> Stückzahl nur der Materialien (Stapel) im ganzen Besitz; Ausrüstung und Taschen
## zählen nicht mit.
static func material_quantities(
	holdings: ItemHoldings, content: GameContent
) -> Dictionary[String, int]:
	var quantities: Dictionary[String, int] = {}
	var all_quantities := holdings.get_quantities()
	for item_id in all_quantities:
		if content.get_item(item_id) is StackableItemDef:
			quantities[item_id] = all_quantities[item_id]
	return quantities


static func entry(
	instance_id: String,
	item_id: String,
	column: int,
	row: int,
	quarter_turns: int = 0,
	is_mirrored: bool = false
) -> GridItemEntry:
	return GridItemEntry.create(instance_id, item_id, column, row, quarter_turns, is_mirrored)


static func stack(
	instance_id: String, item_id: String, column: int, row: int, count: int
) -> GridItemEntry:
	return GridItemEntry.create(instance_id, item_id, column, row, 0, false, count)


static func rich_save() -> SaveData:
	var skills := SkillSet.create(SkillProgress.create(3, 150), SkillProgress.create(2, 70))
	var active_grid: Array[GridItemEntry] = [entry("crafted-0", "gear_head", 0, 0)]
	var storage_grid: Array[GridItemEntry] = [
		entry("starter-0-gear_head", "gear_head", 0, 0),
		entry("crafted-1", "gear_hands", 2, 0),
		entry("boss-loot-0", "warlock_ring", 4, 0),
		entry("starter-bag-0-bag_ore", "bag_ore", 5, 0),
		stack("stack-0", "ingot_copper", 0, 2, 4),
	]
	var bag_entries: Array[GridItemEntry] = [stack("stack-1", "raw_ore_copper", 0, 0, 12)]
	var bag_contents: Dictionary[String, BagContents] = {
		"starter-bag-0-bag_ore": BagContents.create("starter-bag-0-bag_ore", bag_entries)
	}
	var item_upgrades: Dictionary[String, int] = {"boss-loot-0": 1}
	var boss_records: Dictionary[String, BossRecord] = {
		"warlock": BossRecord.create(5, 2, 90000, 1, "0.1.0")
	}
	var save_data := SaveData.create(
		skills,
		ItemHoldings.create(active_grid, storage_grid, bag_contents, 2),
		AccountStats.create(2, 480.5, 17, 125000, 40, 3600000),
		item_upgrades,
		boss_records,
		1
	)
	return save_data.with_meta_progression(
		save_data.meta_progression.with_found_items(PackedStringArray(["warlock_ring"]))
	)


## `rich_save()` als Dokument; ein Test ändert genau einen Teil, um einen Ablehnungsfall zu bauen.
static func rich_document() -> Dictionary:
	return rich_save().to_dict()


## Das Dokument, wie es nach dem Speichern als JSON-Text und dem Laden zurückkommt: alle Zahlen sind
## `float` (Godots JSON kennt nur diesen Zahlentyp).
static func through_json(document: Dictionary) -> Variant:
	return JSON.parse_string(JSON.stringify(document, "", true, true))
