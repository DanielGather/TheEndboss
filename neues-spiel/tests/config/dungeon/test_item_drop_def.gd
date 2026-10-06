extends GutTest

# Portiert aus dungeon-enemies.config.test.ts (TheIdle, features/dungeon/config/), die Prüfungen
# eines einzelnen Drops (`validateEnemyDrops`): 4 der 9 Tests (Chance 0 bis 100, Grenzen 0 und
# 100, Mindestmenge, Höchstmenge). Die Prüfungen gegen die Items ("unknown item", Ausrüstung) und
# gegen die echte Config stehen in `test_dungeon_content_references.gd` und
# `test_dungeon_enemies_config.gd`. "Not a whole number" (1.5 als Menge) entfällt: Die Mengen sind
# `int`, ein Bruch ist nicht darstellbar.


func _build_drop() -> ItemDropDef:
	var drop := ItemDropDef.new()
	drop.item_id = "raw_ore_copper"
	drop.drop_chance_percent = 50.0
	drop.quantity_min = 1
	drop.quantity_max = 2
	return drop


func _problems_of(drop: ItemDropDef) -> String:
	return " ".join(drop.validate())


func test_a_complete_drop_is_valid() -> void:
	assert_eq(_build_drop().validate(), [] as Array[String])


func test_a_fresh_drop_is_invalid_because_it_names_no_item() -> void:
	assert_string_contains(_problems_of(ItemDropDef.new()), "item_id")


func test_rejects_a_drop_chance_percent_outside_0_to_100() -> void:
	for invalid_chance: float in [-1.0, 101.0, NAN, INF]:
		var drop := _build_drop()
		drop.drop_chance_percent = invalid_chance

		assert_string_contains(_problems_of(drop), "drop_chance_percent", "%s" % invalid_chance)


func test_accepts_the_boundaries_0_and_100_percent() -> void:
	for valid_chance: float in [0.0, 100.0, 12.5]:
		var drop := _build_drop()
		drop.drop_chance_percent = valid_chance

		assert_eq(drop.validate(), [] as Array[String], "%s" % valid_chance)


func test_rejects_a_quantity_min_below_1() -> void:
	for invalid_minimum: int in [0, -1]:
		var drop := _build_drop()
		drop.quantity_min = invalid_minimum

		assert_string_contains(_problems_of(drop), "quantity_min", "%d" % invalid_minimum)


func test_rejects_a_quantity_max_below_quantity_min() -> void:
	var drop := _build_drop()
	drop.quantity_min = 3
	drop.quantity_max = 2

	assert_string_contains(_problems_of(drop), "quantity_max")


# --- Zusätze (nicht in der Referenz) ---


func test_a_fixed_quantity_is_valid() -> void:
	var drop := _build_drop()
	drop.quantity_min = 2
	drop.quantity_max = 2

	assert_eq(drop.validate(), [] as Array[String])
