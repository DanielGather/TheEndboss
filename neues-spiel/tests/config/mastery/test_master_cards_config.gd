extends GutTest

# Neu (PRD Feuerball-Talentbaum 4.4 und 5): Die Meisterkarten im Level-up-Pool verlangen Talente,
# die es im Baum gibt, je die passende Wahl auf Rang 4 und den Knoten von Rang 5; sie sind selten
# und haben zwei Stufen.

const POOL_PATH: String = "res://src/config/mastery/mastery_pool_config.tres"


func test_every_master_card_needs_existing_talents_and_its_rank_four_choice() -> void:
	var pool := load(POOL_PATH) as MasteryPoolConfig
	var abilities := (
		load("res://src/config/dungeon/dungeon_abilities.tres") as DungeonAbilitiesConfig
	)
	var rank_four_by_card: Dictionary[String, StringName] = {
		"fireball_korona": &"fireball_sonnenfeuer",
		"fireball_shard_rain": &"fireball_splitterglut",
		"fireball_wildfire": &"fireball_glutsamen",
	}

	for option in abilities.upgrades:
		for node_id in option.required_mastery_nodes:
			assert_not_null(pool.find_node(node_id), "%s: %s" % [option.id, node_id])
	for card_id in rank_four_by_card:
		var card := abilities.get_upgrade(card_id)
		assert_has(card.required_mastery_nodes, rank_four_by_card[card_id], card_id)
		assert_has(card.required_mastery_nodes, &"fireball_meisterkarte", card_id)
		assert_eq(card.rarity, UpgradeRarity.Rarity.RARE, card_id)
		assert_eq(card.max_picks_per_run, 2, card_id)
