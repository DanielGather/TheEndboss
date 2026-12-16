class_name ShopInfoBuilder
extends RefCounted
## Die Seite „Gold und Shop“ im Regeln-Fenster (Regel 12, PRD Gold 4): woher Gold kommt, was ein
## Stück wert ist, die Waren und die Ausbauten. Texte aus der `ShopInfoConfig`, Zahlen aus den
## Configs.


static func build(game_content: GameContent) -> Array[InfoSection]:
	var sections: Array[InfoSection] = []
	var shop := game_content.shop_config
	if shop == null or shop.info == null or game_content.gold_config == null:
		return sections
	var rules := _create(shop.info.gold_heading)
	for gold_line in shop.info.gold_lines:
		rules.add(InfoLine.create(gold_line))
	sections.append(rules)
	sections.append(_build_values(game_content, shop.info))
	sections.append(_build_offers(game_content, shop))
	if shop.space != null:
		sections.append(_build_space(game_content, shop))
	return sections


static func _build_values(game_content: GameContent, texts: ShopInfoConfig) -> InfoSection:
	var gold_config := game_content.gold_config
	var section := _create(texts.value_heading)
	for item_id in gold_config.material_values:
		section.add(
			InfoLine.create(
				texts.material_format.format(
					{
						"name": game_content.get_display_name(item_id),
						"gold": _gold(gold_config.material_values[item_id], game_content)
					}
				)
			)
		)
	# Beute mit demselben Wert steht zusammen in einer Zeile.
	var names_by_value: Dictionary[int, PackedStringArray] = {}
	for item_id in gold_config.loot_values:
		var loot_value := gold_config.loot_values[item_id]
		var names: PackedStringArray = names_by_value.get(loot_value, PackedStringArray())
		names.append(game_content.get_display_name(item_id))
		names_by_value[loot_value] = names
	for loot_value in names_by_value:
		section.add(
			InfoLine.create(
				texts.loot_format.format(
					{
						"names": texts.name_separator.join(names_by_value[loot_value]),
						"gold": _gold(loot_value, game_content)
					}
				)
			)
		)
	for tier: ItemQuality.Tier in ItemQuality.Tier.values():
		var tier_def := game_content.quality_config.get_tier_def(tier)
		section.add(
			InfoLine.create(
				texts.factor_format.format(
					{
						"quality":
						(
							ItemQuality.get_key_name(tier)
							if tier_def == null
							else tier_def.display_name
						),
						"factor":
						UpgradeStrengthTexts.format_number(gold_config.get_quality_factor(tier))
					}
				)
			)
		)
	return section


static func _build_offers(game_content: GameContent, shop: ShopConfig) -> InfoSection:
	var section := _create(shop.info.offers_heading)
	for offer in shop.offers:
		var offer_name := game_content.get_display_name(offer.item_id)
		if offer.is_consumable():
			offer_name = game_content.consumables.get_consumable(offer.consumable_id).display_name
		var template := (
			shop.info.offer_format if offer.owned_limit == 0 else shop.info.offer_limit_format
		)
		section.add(
			InfoLine.create(
				template.format(
					{
						"count": offer.quantity,
						"name": offer_name,
						"gold": _gold(offer.price, game_content),
						"limit": offer.owned_limit
					}
				)
			)
		)
	return section


static func _build_space(game_content: GameContent, shop: ShopConfig) -> InfoSection:
	var texts := shop.info
	var space := shop.space
	var section := _create(texts.space_heading)
	var levels := PackedStringArray()
	for index in space.storage_sizes.size():
		levels.append(
			texts.storage_level_format.format(
				{
					"width": space.storage_sizes[index].x,
					"height": space.storage_sizes[index].y,
					"gold": _gold(space.storage_prices[index], game_content)
				}
			)
		)
	section.add(
		InfoLine.create(texts.storage_format.format({"levels": texts.price_separator.join(levels)}))
	)
	section.add(
		InfoLine.create(
			texts.bag_format.format(
				{"rows": space.bag_rows_per_level, "prices": _join_prices(space.bag_prices, texts)}
			)
		)
	)
	for item_id in space.bag_price_factors:
		section.add(
			InfoLine.create(
				texts.bag_factor_format.format(
					{
						"name": game_content.get_display_name(item_id),
						"percent": roundi(space.bag_price_factors[item_id] * 100.0)
					}
				)
			)
		)
	var growth := game_content.inventory_grid_config.active_grid_growth
	if growth == null:
		return section
	var boss_names := PackedStringArray()
	for boss_id in growth.boss_ids:
		var encounter := game_content.get_boss_encounter(boss_id)
		boss_names.append(boss_id if encounter == null else encounter.display_name)
	for tier in growth.required_tiers:
		section.add(
			InfoLine.create(
				texts.active_grid_format.format(
					{
						"rows": growth.rows_per_goal,
						"bosses": texts.name_separator.join(boss_names),
						"conditions":
						game_content.dungeon.info_ui.boss_conditions.describe_from_tier(tier)
					}
				)
			)
		)
	return section


static func _create(heading: String) -> InfoSection:
	return InfoSection.create(heading, InfoSection.Category.SHOP)


static func _join_prices(prices: Array[int], texts: ShopInfoConfig) -> String:
	var shown := PackedStringArray()
	for price in prices:
		shown.append(GermanNumberFormat.format_whole_number(price))
	return texts.price_separator.join(shown)


## Ein Betrag mit Einheit.
static func _gold(gold_amount: int, game_content: GameContent) -> String:
	return game_content.shop_config.info.gold_format.format(
		{"gold": GermanNumberFormat.format_whole_number(gold_amount)}
	)
