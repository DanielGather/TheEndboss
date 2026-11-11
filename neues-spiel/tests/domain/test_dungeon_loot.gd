extends GutTest

# Portiert aus dungeonLoot.test.ts (TheIdle), 7 von 8 Tests: "applyDungeonLoot" (5 von 6) und
# "hasDungeonLoot" (2). Der Test "counts the collected resources in the all-time totals" entfällt
# mit `accountResourceTotals` (Umplanung "kein Idle-Spiel"), im Test "skips an unknown item id"
# fällt die Prüfung der Summen weg.
#
# Unterschiede zur Referenz:
# - Der Zustand ist der Besitz (`ItemHoldings`): Die Beute liegt als Stapel in passenden Taschen
#   und im Lager (PRD Inventar 4.5), nicht mehr in einem Mengen-Inventar. `accountResourceTotals`
#   entfällt. Die Zahlen prüfen die Tests über `count_of`.
# - Die Referenz ruft `console.error` über `adjustInventoryQuantity`; die Domain loggt nicht,
#   deshalb meldet `apply_dungeon_loot` die unbekannte ID selbst per push_error.
# Zusätze ohne TS-Vorlage stehen darunter (Taschen, volles Lager, Reihenfolge).
# Die Würfe der Drops (rollEnemyDrops) gehören zu Phase 8; dungeonLoot bucht nur das Ergebnis.

const GAME_CONTENT_PATH: String = "res://src/config/game_content.tres"

var _game_content: GameContent


func before_all() -> void:
	_game_content = load(GAME_CONTENT_PATH) as GameContent


func _holdings(materials: Dictionary[String, int]) -> ItemHoldings:
	return SaveFixture.holdings_with(materials, _game_content)


func _apply(holdings: ItemHoldings, loot: Dictionary[String, int]) -> DungeonLootBooking:
	return DungeonLoot.apply_dungeon_loot(holdings, loot, _game_content)


## Ein Inhalt, dessen Lager nur ein Feld hat (für den Fall "voll").
func _content_with_one_cell_storage() -> GameContent:
	var content := ContentFixture.build_content()
	content.inventory_grid_config.storage_grid_size = Vector2i(1, 1)
	return content


# applyDungeonLoot


func test_it_adds_the_collected_items_to_the_inventory_new_and_already_held_ones() -> void:
	var booking := _apply(_holdings({"ingot_copper": 2}), {"raw_ore_copper": 3, "ingot_copper": 1})

	assert_eq(booking.holdings.count_of("ingot_copper"), 3)
	assert_eq(booking.holdings.count_of("raw_ore_copper"), 3)
	assert_eq(booking.lost_quantities, {})


func test_it_ignores_zero_or_negative_quantities() -> void:
	var booking := _apply(_holdings({"ingot_copper": 2}), {"raw_ore_copper": 0, "ingot_iron": -2})

	assert_eq(booking.holdings.get_quantities(), {"ingot_copper": 2})


func test_it_skips_an_unknown_item_id_without_touching_anything_else() -> void:
	var booking := _apply(
		_holdings({"ingot_copper": 2}), {"does_not_exist": 4, "raw_ore_copper": 1}
	)

	assert_eq(booking.holdings.get_quantities(), {"ingot_copper": 2, "raw_ore_copper": 1})
	assert_push_error('"does_not_exist"')


func test_it_returns_an_empty_loot_unchanged() -> void:
	var booking := _apply(_holdings({"ingot_copper": 2}), {})

	assert_eq(booking.holdings.get_quantities(), {"ingot_copper": 2})


func test_it_does_not_mutate_the_holdings_it_was_given() -> void:
	var holdings := _holdings({"ingot_copper": 2})

	_apply(holdings, {"raw_ore_copper": 3})

	assert_eq(holdings.get_quantities(), {"ingot_copper": 2})


# hasDungeonLoot


func test_it_has_no_loot_for_an_empty_loot_or_only_zero_quantities() -> void:
	assert_false(DungeonLoot.has_dungeon_loot({}))
	assert_false(DungeonLoot.has_dungeon_loot({"raw_ore_copper": 0}))


func test_it_has_loot_as_soon_as_one_item_has_a_quantity() -> void:
	assert_true(DungeonLoot.has_dungeon_loot({"raw_ore_copper": 0, "ingot_copper": 1}))


# Zusätze: Fälle ohne TS-Vorlage


func test_ore_goes_into_the_ore_bag_before_the_storage() -> void:
	var storage: Array[GridItemEntry] = [GridItemEntry.create("bag-1", "bag_ore", 0, 0, 0)]
	var holdings := ItemHoldings.create([], storage)

	var booking := _apply(holdings, {"raw_ore_copper": 30})

	assert_eq(booking.holdings.get_bag_entries("bag-1").size(), 1)
	assert_eq(booking.holdings.get_bag_entries("bag-1")[0].count, 30)
	assert_eq(booking.holdings.storage_grid.size(), 1, "im Lager liegt nur die Tasche")


func test_what_does_not_fit_anywhere_is_reported_as_lost() -> void:
	var content := _content_with_one_cell_storage()

	var booking := DungeonLoot.apply_dungeon_loot(
		ItemHoldings.create_empty(), {"raw_ore_copper": 60}, content
	)

	assert_eq(booking.holdings.count_of("raw_ore_copper"), 50, "ein Stapel passt auf ein Feld")
	assert_eq(booking.lost_quantities, {"raw_ore_copper": 10})


func test_the_loot_is_booked_in_the_order_it_was_collected_until_the_storage_is_full() -> void:
	# Ein Feld: das erste Item belegt es, das zweite hat keinen Platz mehr.
	var content := _content_with_one_cell_storage()

	var booking := DungeonLoot.apply_dungeon_loot(
		ItemHoldings.create_empty(), {"raw_ore_copper": 1, "ingot_copper": 1}, content
	)

	assert_eq(booking.holdings.get_quantities(), {"raw_ore_copper": 1})
	assert_eq(booking.lost_quantities, {"ingot_copper": 1})
