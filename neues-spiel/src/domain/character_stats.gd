class_name CharacterStats
extends RefCounted
## Die Endwerte eines Charakters aus seinem Spielstand (Regel 9): Ausrüstung im AKTIVEN Raster und
## ihre Upgrade-Stufen. In TheIdle liest `characterStore.ts` (React-Selector) beides aus dem Store
## und ruft `computeStats`; hier ist das eine reine Funktion, die `GameState.get_final_stats()` mit
## seinem Spielstand aufruft. Jede Fähigkeit liest ihre Zahlen aus diesen Endwerten (Schaden,
## Krit, Heilung, Tempo, Abklingzeit), nie aus einer eigenen Config-Zahl.


## Die Werte eines Items auf dieser Upgrade-Stufe, für Tooltip und Verbessern-Fenster (in TheIdle
## rechnen `ItemTooltip.tsx`, `InventoryGrids.tsx` und `UpgradePanel.tsx` das je selbst aus). Es
## sind dieselben zwei Schritte wie in `compute_final_stats`:
## `ItemUpgrade.get_upgrade_bonus_percent` summiert die Schritte der `ItemUpgradeConfig`,
## `StatCalculator.scale_item_stats` wendet sie auf alle Werte an. So nennt die Anzeige am Item
## genau den Beitrag, den das Item zu den Endwerten leistet. Eine ID ohne Ausrüstung (unbekannt oder
## Rohstoff) hat keine Werte.
## `frame_bonus`: Bonus der Rahmen je Wert (`FrameBonusResult.get_stat_bonus`); `null` = keiner.
## `quality_factor`: Faktor der Qualität (`QualityConfig.get_stat_factor`); 1.0 = Normal.
static func compute_item_stats(
	item_id: String,
	upgrade_level: int,
	game_content: GameContent,
	frame_bonus: StatBlock = null,
	quality_factor: float = 1.0,
	refine_bonus: StatBlock = null,
	item_affixes: ItemAffixes = null
) -> StatBlock:
	var equipment := game_content.get_item(item_id) as GridEquipmentItemDef
	if equipment == null:
		return StatBlock.new()
	var own_stats := equipment.stats
	if item_affixes != null and game_content.gear_affixes != null:
		own_stats = _sum_blocks(
			own_stats, GearAffixValues.to_stat_block(item_affixes, game_content.gear_affixes)
		)
	if own_stats == null:
		return StatBlock.new()

	var upgrade_bonus_percent := ItemUpgrade.get_upgrade_bonus_percent(
		item_id, upgrade_level, game_content.item_upgrade_config
	)
	return StatCalculator.scale_item_stats(
		own_stats, upgrade_bonus_percent, frame_bonus, quality_factor, refine_bonus
	)


## Beide Blöcke zusammen; `fixed` darf fehlen.
static func _sum_blocks(fixed: StatBlock, rolled: StatBlock) -> StatBlock:
	if fixed == null:
		return rolled
	var values: Dictionary[Stats.StatKey, float] = {}
	for definition in Stats.get_definitions():
		values[definition.key] = fixed.get_value(definition.key) + rolled.get_value(definition.key)
	return StatBlock.with_values(values)


## Die Endwerte aus dem aktiven Raster. Nur Items im aktiven Raster zählen, das Lager nicht (es
## wird gar nicht übergeben). Jede Instanz zählt einzeln mit ihrer Upgrade-Stufe aus
## `item_upgrades` (Instanz-ID -> Stufe, fehlend = 0): `ItemUpgrade.get_upgrade_bonus_percent`
## summiert die Schritte der `ItemUpgradeConfig`, `StatCalculator.scale_item_stats` wendet sie auf
## alle Werte an. `item_qualities` (Instanz-ID -> Stufe, fehlend = Normal) ist der dritte Faktor je
## Instanz (PRD Crafting-Qualität 4). `passive_bonus` sind die flachen Boni der
## vergebenen Knoten des Passivbaums (`PassiveAllocation.compute_bonus`); sie zählen wie
## Ausrüstung, `null` = keine. `passive_percent` sind seine Prozent-Boni
## (`PassiveAllocation.compute_percent_bonus`). `frame_types` sind die gewürfelten Typen der
## Rahmen (`MetaProgressionState.frame_types`, PRD_Rahmen_Umrandung), `item_refinements` die
## Veredelung durch Essenzen je Instanz (PRD Essenzen 5), `extra_active_rows` die zusätzlichen
## Zeilen des aktiven Rasters (`ContainerGrowth`). Der Grundwert des Angriffsschadens kommt vom
## Stab im aktiven Raster (`StaffItemDef.attack_damage`); `staff` nennt ihn für eine Figur ohne
## Raster-Eintrag (Referenzfigur). Ohne Stab gilt der Bezugswert der `CharacterConfig` (so rechnen
## Spielerstärke und Dungeon-Gewichtung ihre Vergleichsfigur). `gear` sind die gewürfelten Werte der
## gefundenen Stücke (`MetaProgressionState.gear`, PRD Item-Affixe 4.9); `null` = keine.
static func compute_final_stats(
	active_grid: Array[GridItemEntry],
	item_upgrades: Dictionary[String, int],
	game_content: GameContent,
	item_qualities: Dictionary[String, int] = {},
	passive_bonus: StatBlock = null,
	passive_percent: StatBlock = null,
	frame_types: Dictionary[String, String] = {},
	item_refinements: Dictionary[String, ItemRefinement] = {},
	extra_active_rows: int = 0,
	staff: StaffItemDef = null,
	gear: GearAffixStore = null
) -> FinalStats:
	var frame_bonus := compute_frame_bonus(
		active_grid, game_content, frame_types, extra_active_rows
	)
	var active_items: Array[ActiveItem] = []
	for grid_entry in active_grid:
		var upgrade_level := ItemUpgrade.get_item_upgrade_level(
			item_upgrades, grid_entry.instance_id
		)
		var upgrade_bonus_percent := ItemUpgrade.get_upgrade_bonus_percent(
			grid_entry.item_id, upgrade_level, game_content.item_upgrade_config
		)
		active_items.append(
			ActiveItem.create(
				grid_entry.item_id,
				upgrade_bonus_percent,
				frame_bonus.get_stat_bonus(grid_entry.instance_id),
				game_content.quality_config.get_stat_factor(
					ItemQuality.get_tier(item_qualities, grid_entry.instance_id)
				),
				_refine_bonus_of(item_refinements, grid_entry.instance_id),
				_rolled_stats_of(gear, grid_entry.instance_id, game_content)
			)
		)

	var base_stats := StatCalculator.create_base_stats(game_content.character_config)
	var active_staff := staff if staff != null else _find_staff(active_grid, game_content)
	if active_staff != null:
		base_stats.set_value(Stats.StatKey.ATTACK_DAMAGE, active_staff.attack_damage)
	return StatCalculator.compute_stats(
		base_stats,
		active_items,
		game_content.get_equipment_stats_by_item_id(),
		game_content.character_config,
		passive_bonus,
		passive_percent,
		frame_bonus.flat_bonus
	)


## Der Stab in diesem Raster, oder null.
static func _find_staff(
	active_grid: Array[GridItemEntry], game_content: GameContent
) -> StaffItemDef:
	for grid_entry in active_grid:
		var staff := game_content.get_item(grid_entry.item_id) as StaffItemDef
		if staff != null:
			return staff
	return null


## Die gewürfelten Charakterwerte dieser Instanz (PRD Item-Affixe 4.9), oder null.
static func _rolled_stats_of(
	gear: GearAffixStore, instance_id: String, game_content: GameContent
) -> StatBlock:
	if gear == null or game_content.gear_affixes == null:
		return null
	var item_affixes := gear.get_affixes(instance_id)
	if item_affixes == null:
		return null
	return GearAffixValues.to_stat_block(item_affixes, game_content.gear_affixes)


## Die Veredelung dieser Instanz als Werteblock, oder null.
static func _refine_bonus_of(
	item_refinements: Dictionary[String, ItemRefinement], instance_id: String
) -> StatBlock:
	var refinement: ItemRefinement = item_refinements.get(instance_id, null)
	return null if refinement == null else refinement.get_stat_bonus()


## Die Rahmenboni des aktiven Rasters mit den Typen der Rahmen (fehlend: der feste aus der
## Instanz-ID). Ohne das Feature Juwelier wirken Rahmen nicht (PRD Juwelier 8): Das Ergebnis ist
## dann leer.
static func compute_frame_bonus(
	active_grid: Array[GridItemEntry],
	game_content: GameContent,
	frame_types: Dictionary[String, String] = {},
	extra_active_rows: int = 0
) -> FrameBonusResult:
	if not is_jewelcrafting_enabled(game_content):
		return FrameBonusResult.new()
	return FrameBonusCalc.compute(
		active_grid,
		game_content.get_equipment_shapes_by_item_id(),
		game_content.get_frames_by_item_id(),
		frame_types,
		game_content.frame_types,
		game_content.inventory_grid_config.active_grid_size + Vector2i(0, extra_active_rows)
	)


## Ist das Feature Juwelier an (und damit Rahmenbonus und Rahmen-Anzeige)?
static func is_jewelcrafting_enabled(game_content: GameContent) -> bool:
	return (
		game_content.feature_flags == null
		or game_content.feature_flags.is_enabled(FeatureFlags.Feature.JEWELCRAFTING)
	)
