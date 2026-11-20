extends GutTest

# PRD_Beute_Fortschrittskette 4.0 und 4.1: Ein Eintrag einer Beute-Tabelle ist ein `ItemDropDef`
# (Item, Chance in Prozent, Mengenbereich) mit Stufen, Gewicht und Schlüssel des Pech-Ausgleichs.


func test_the_defaults() -> void:
	var entry := LootEntryDef.new()

	assert_eq(entry.min_tier, 1, "ab Stufe 1 = immer")
	assert_eq(entry.max_tier, 0, "0 = keine Obergrenze")
	assert_eq(entry.weight, 1.0)
	assert_eq(entry.pity_key, "", "leer = kein Pech-Ausgleich")
	assert_true(entry is ItemDropDef, "dieselben Felder wie ein Gegner-Drop")


func test_a_complete_entry_is_valid() -> void:
	var entry := LootFixture.entry("raw_ore_iron", 3.0, 1, 2)
	entry.min_tier = 3
	entry.max_tier = 5
	entry.weight = 2.5

	assert_eq(entry.validate(), [] as Array[String])


func test_the_checks_of_an_item_drop_still_apply() -> void:
	var entry := LootFixture.entry("", 3.0, 2, 1)

	var problems := entry.validate()

	assert_has(problems, "item_id fehlt.")
	assert_has(problems, "quantity_max (1) muss mindestens quantity_min (2) sein.")


func test_min_tier_below_1_is_a_problem() -> void:
	var entry := LootFixture.entry("ore")
	entry.min_tier = 0

	assert_eq(entry.validate(), ["min_tier muss mindestens 1 sein (ist 0)."] as Array[String])


func test_max_tier_below_min_tier_is_a_problem_unless_it_is_0() -> void:
	var entry := LootFixture.entry("ore")
	entry.min_tier = 3
	entry.max_tier = 2

	assert_eq(
		entry.validate(),
		["max_tier (2) muss 0 (ohne Grenze) oder mindestens min_tier (3) sein."] as Array[String]
	)
	entry.max_tier = 0
	assert_eq(entry.validate(), [] as Array[String])


func test_a_negative_weight_is_a_problem() -> void:
	var entry := LootFixture.entry("ore")
	entry.weight = -1.0

	assert_eq(
		entry.validate(), ["weight muss endlich und mindestens 0 sein (ist -1.0)."] as Array[String]
	)


func test_is_active_on_tier_respects_both_limits() -> void:
	var entry := LootFixture.entry("ore")
	entry.min_tier = 3
	entry.max_tier = 5

	assert_false(entry.is_active_on_tier(2))
	assert_true(entry.is_active_on_tier(3))
	assert_true(entry.is_active_on_tier(5))
	assert_false(entry.is_active_on_tier(6))
	entry.max_tier = 0
	assert_true(entry.is_active_on_tier(100))
