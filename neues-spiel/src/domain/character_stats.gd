class_name CharacterStats
extends RefCounted
## Die Endwerte eines Charakters aus seinem Spielstand (Regel 9): Ausrüstung im AKTIVEN Raster und
## ihre Upgrade-Stufen. In TheIdle liest `characterStore.ts` (React-Selector) beides aus dem Store
## und ruft `computeStats`; hier ist das eine reine Funktion, die `GameState.get_final_stats()` mit
## seinem Spielstand aufruft. Jede Fähigkeit liest ihre Zahlen aus diesen Endwerten (Schaden,
## Krit, Heilung, Tempo, Abklingzeit), nie aus einer eigenen Config-Zahl.


## Die Endwerte aus dem aktiven Raster. Nur Items im aktiven Raster zählen, das Lager nicht (es
## wird gar nicht übergeben). Jede Instanz zählt einzeln mit ihrer Upgrade-Stufe aus
## `item_upgrades` (Instanz-ID -> Stufe, fehlend = 0): `ItemUpgrade.get_upgrade_bonus_percent`
## summiert die Schritte der `ItemUpgradeConfig`, `StatCalculator.scale_item_stats` wendet sie auf
## alle Werte an.
static func compute_final_stats(
	active_grid: Array[GridItemEntry],
	item_upgrades: Dictionary[String, int],
	game_content: GameContent
) -> FinalStats:
	var active_items: Array[ActiveItem] = []
	for grid_entry in active_grid:
		var upgrade_level := ItemUpgrade.get_item_upgrade_level(
			item_upgrades, grid_entry.instance_id
		)
		var upgrade_bonus_percent := ItemUpgrade.get_upgrade_bonus_percent(
			grid_entry.item_id, upgrade_level, game_content.item_upgrade_config
		)
		active_items.append(ActiveItem.create(grid_entry.item_id, upgrade_bonus_percent))

	return StatCalculator.compute_stats(
		StatCalculator.create_base_stats(game_content.character_config),
		active_items,
		game_content.get_equipment_stats_by_item_id(),
		game_content.character_config
	)
