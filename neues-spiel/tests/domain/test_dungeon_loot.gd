extends GutTest

# Portiert aus dungeonLoot.test.ts (TheIdle), 7 von 8 Tests: "applyDungeonLoot" (5 von 6) und
# "hasDungeonLoot" (2). Der Test "counts the collected resources in the all-time totals" entfällt
# mit `accountResourceTotals` (Umplanung "kein Idle-Spiel"), im Test "skips an unknown item id"
# fällt die Prüfung der Summen weg.
#
# Unterschiede zur Referenz:
# - Der Zustand ist nur das Mengen-Inventar (`Dictionary[String, int]`): `accountResourceTotals`
#   entfällt, `Pick<CharacterSaveData, ...>` wird zu dem einen Feld.
# - Die Referenz ruft `console.error` über `adjustInventoryQuantity`; die Domain loggt nicht,
#   deshalb meldet `apply_dungeon_loot` die unbekannte ID selbst per push_error.
# Zusätze ohne TS-Vorlage stehen darunter (16-Slot-Regel, Reihenfolge).
# Die Würfe der Drops (rollEnemyDrops) gehören zu Phase 8; dungeonLoot bucht nur das Ergebnis.

const GAME_CONTENT_PATH: String = "res://src/config/game_content.tres"

var _game_content: GameContent


func before_all() -> void:
	_game_content = load(GAME_CONTENT_PATH) as GameContent


func _apply(inventory: Dictionary[String, int], loot: Dictionary[String, int]) -> Dictionary:
	return DungeonLoot.apply_dungeon_loot(inventory, loot, _game_content)


# applyDungeonLoot


func test_it_adds_the_collected_items_to_the_inventory_new_and_already_held_ones() -> void:
	var inventory: Dictionary[String, int] = {"ingot_copper": 2}

	var booked := _apply(inventory, {"raw_ore_copper": 3, "ingot_copper": 1})

	assert_eq(booked, {"ingot_copper": 3, "raw_ore_copper": 3})


func test_it_ignores_zero_or_negative_quantities() -> void:
	var inventory: Dictionary[String, int] = {"ingot_copper": 2}

	var booked := _apply(inventory, {"raw_ore_copper": 0, "ingot_iron": -2})

	assert_eq(booked, {"ingot_copper": 2})


func test_it_skips_an_unknown_item_id_without_touching_anything_else() -> void:
	var inventory: Dictionary[String, int] = {"ingot_copper": 2}

	var booked := _apply(inventory, {"does_not_exist": 4, "raw_ore_copper": 1})

	assert_eq(booked, {"ingot_copper": 2, "raw_ore_copper": 1})
	assert_push_error('"does_not_exist"')


func test_it_returns_an_empty_loot_unchanged() -> void:
	var inventory: Dictionary[String, int] = {"ingot_copper": 2}

	assert_eq(_apply(inventory, {}), {"ingot_copper": 2})


func test_it_does_not_mutate_the_state_it_was_given() -> void:
	var inventory: Dictionary[String, int] = {"ingot_copper": 2}

	_apply(inventory, {"raw_ore_copper": 3})

	assert_eq(inventory, {"ingot_copper": 2})


# hasDungeonLoot


func test_it_has_no_loot_for_an_empty_loot_or_only_zero_quantities() -> void:
	assert_false(DungeonLoot.has_dungeon_loot({}))
	assert_false(DungeonLoot.has_dungeon_loot({"raw_ore_copper": 0}))


func test_it_has_loot_as_soon_as_one_item_has_a_quantity() -> void:
	assert_true(DungeonLoot.has_dungeon_loot({"raw_ore_copper": 0, "ingot_copper": 1}))


# Zusätze: Fälle ohne TS-Vorlage


func test_a_new_item_is_discarded_when_its_category_already_holds_16_different_items() -> void:
	# Gebucht wird über die 16-Slot-Regel (InventoryStock): das Neue verfällt, der Rest bleibt.
	var content := SmeltingFixture.content_with_fillers(16)
	var inventory: Dictionary[String, int] = SmeltingFixture.inventory_with_fillers(16, 0)
	inventory.erase("raw_ore_copper")

	var booked := DungeonLoot.apply_dungeon_loot(inventory, {"raw_ore_copper": 5}, content)

	assert_false(booked.has("raw_ore_copper"))
	assert_eq(booked.size(), 16)


func test_an_item_already_held_still_grows_when_the_category_is_full() -> void:
	var content := SmeltingFixture.content_with_fillers(16)
	var inventory: Dictionary[String, int] = SmeltingFixture.inventory_with_fillers(16, 0)
	inventory.erase("raw_ore_copper")

	var booked := DungeonLoot.apply_dungeon_loot(inventory, {"filler_3": 4}, content)

	assert_eq(booked["filler_3"], 5)


func test_the_loot_is_booked_in_the_order_it_was_collected_until_the_category_is_full() -> void:
	# 15 Füller, dann zwei neue Items: das erste passt in den 16. Slot, das zweite verfällt.
	var content := SmeltingFixture.content_with_fillers(15)
	var inventory: Dictionary[String, int] = SmeltingFixture.inventory_with_fillers(15, 0)
	inventory.erase("raw_ore_copper")

	var booked := DungeonLoot.apply_dungeon_loot(
		inventory, {"raw_ore_copper": 1, "ingot_copper": 1}, content
	)

	assert_true(booked.has("raw_ore_copper"))
	assert_false(booked.has("ingot_copper"))
