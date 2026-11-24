class_name SpaceUpgrade
extends RefCounted
## Taschen und Lager für Gold vergrößern (PRD Gold 3.4, neu, nicht in TheIdle). Zwei reine Schritte
## (Regel 5): `plan_upgrade` entscheidet, `apply_upgrade` zieht das Gold ab und merkt die Stufe. Es
## wächst nur das Innere, und es schrumpft nie. `container_id` ist `ContainerIds.STORAGE` oder die
## Instanz-ID einer Tasche.


## Die Preise und Stufen; `null`, wenn es im Inhalt keine gibt.
static func get_config(game_content: GameContent) -> SpaceUpgradeConfig:
	return null if game_content.shop_config == null else game_content.shop_config.space


## Die Ausbaustufe dieses Containers.
static func get_level(economy: EconomyState, container_id: String) -> int:
	if container_id == ContainerIds.STORAGE:
		return economy.storage_upgrade_level
	return economy.bag_upgrades.get(container_id, 0)


## Die letzte Ausbaustufe dieses Containers.
static func get_max_level(container_id: String, config: SpaceUpgradeConfig) -> int:
	if container_id == ContainerIds.STORAGE:
		return config.storage_prices.size()
	return config.bag_prices.size()


## Was sich ausbauen lässt: das Lager, dann jede Tasche des Spielers.
static func list_container_ids(save_data: SaveData, game_content: GameContent) -> Array[String]:
	var container_ids: Array[String] = [ContainerIds.STORAGE]
	for grid_entry in save_data.holdings.get_all_entries():
		if game_content.get_item(grid_entry.item_id) is BagItemDef:
			container_ids.append(grid_entry.instance_id)
	return container_ids


## Entscheidet über die nächste Stufe. Erfolg ist ein `SpaceUpgradePlan`. Fehlschlag, in dieser
## Reihenfolge: SPACE_UPGRADE_UNKNOWN, SPACE_UPGRADE_MAX_LEVEL oder SHOP_NOT_ENOUGH_GOLD.
static func plan_upgrade(
	save_data: SaveData, container_id: String, game_content: GameContent
) -> Outcome:
	var config := get_config(game_content)
	if config == null or not list_container_ids(save_data, game_content).has(container_id):
		return Outcome.failure(ErrorCodes.SPACE_UPGRADE_UNKNOWN, "Das lässt sich nicht vergrößern.")
	var economy := save_data.meta_progression.economy
	var level := get_level(economy, container_id)
	if level >= get_max_level(container_id, config):
		return Outcome.failure(ErrorCodes.SPACE_UPGRADE_MAX_LEVEL, "Voll ausgebaut.")
	var price := get_price(save_data, container_id, level, config)
	var missing_gold := price - economy.gold_amount
	if missing_gold > 0:
		return Outcome.failure(ErrorCodes.SHOP_NOT_ENOUGH_GOLD, "Es fehlen %d Gold." % missing_gold)
	return SpaceUpgradePlan.create(container_id, level + 1, price)


## Der Preis der Stufe nach `level` (nur unter der letzten Stufe).
static func get_price(
	save_data: SaveData, container_id: String, level: int, config: SpaceUpgradeConfig
) -> int:
	if container_id == ContainerIds.STORAGE:
		return config.storage_prices[level]
	return config.get_bag_price(save_data.holdings.find_entry(container_id).item_id, level)


## Die Größe dieses Containers nach der Stufe nach `level` (nur unter der letzten Stufe).
static func get_next_size(
	save_data: SaveData, container_id: String, level: int, game_content: GameContent
) -> Vector2i:
	var config := get_config(game_content)
	if container_id == ContainerIds.STORAGE:
		return config.storage_sizes[level]
	var inner := save_data.holdings.get_container_def(container_id, game_content).size
	return inner + Vector2i(0, config.bag_rows_per_level)


## Führt einen gültigen Plan aus.
static func apply_upgrade(
	save_data: SaveData, plan: SpaceUpgradePlan, game_content: GameContent
) -> SaveData:
	var economy := save_data.meta_progression.economy
	economy = economy.with_gold(economy.gold_amount - plan.price).with_upgrade_level(
		plan.container_id, plan.level_after
	)
	return (
		save_data
		. with_meta_progression(save_data.meta_progression.with_economy(economy))
		. with_growth(game_content)
	)
