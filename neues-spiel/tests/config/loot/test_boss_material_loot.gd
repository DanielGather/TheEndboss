extends GutTest

# PRD_Beute_Fortschrittskette 4.5: Jeder Boss gibt bei einem Sieg zusätzlich Material
# (`BossEncounterConfig.material_loot`). Startwerte aus der Tabelle des PRD: garantiert Kupferbarren
# und ein Zusatzmaterial, unabhängig Eisenerz (seit 20.11.2026 × 10, weil ein Eisenbarren wie
# Kupfer 10 Erz kostet; Entscheidung von Daniel).

const ENCOUNTER_PATHS: Dictionary[String, String] = {
	"warlock": "res://src/config/boss_encounter_config.tres",
	"deathknight": "res://src/config/deathknight_encounter_config.tres",
	"soul_shepherd": "res://src/config/soul_shepherd_encounter_config.tres",
}


func _material_of(boss_id: String) -> LootTableDef:
	return (load(ENCOUNTER_PATHS[boss_id]) as BossEncounterConfig).material_loot


func _assert_entry(entry: LootEntryDef, item_id: String, low: int, high: int) -> void:
	assert_eq(entry.item_id, item_id)
	assert_eq([entry.quantity_min, entry.quantity_max], [low, high], item_id)


func _assert_material(
	boss_id: String, extra_id: String, ingots: Array[int], extra: Array[int], iron: Array[int]
) -> LootTableDef:
	var table := _material_of(boss_id)
	assert_eq(table.guaranteed.size(), 2, boss_id)
	_assert_entry(table.guaranteed[0], "ingot_copper", ingots[0], ingots[1])
	_assert_entry(table.guaranteed[1], extra_id, extra[0], extra[1])
	assert_eq(table.independent.size(), 1, boss_id)
	_assert_entry(table.independent[0], "raw_ore_iron", iron[0], iron[1])
	assert_eq(table.weighted.size(), 0, boss_id)
	return table


func test_the_warlock_gives_copper_ingots_ember_and_sometimes_iron() -> void:
	var table := _assert_material("warlock", "glow_coal", [10, 15], [3, 5], [20, 30])
	assert_eq(table.independent[0].drop_chance_percent, 30.0)


func test_the_deathknight_gives_copper_ingots_bones_and_sometimes_iron() -> void:
	var table := _assert_material("deathknight", "bone_dust", [12, 18], [4, 6], [30, 50])
	assert_eq(table.independent[0].drop_chance_percent, 40.0)


func test_the_soul_shepherd_gives_copper_ingots_essence_and_sometimes_iron() -> void:
	var table := _assert_material("soul_shepherd", "spirit_essence", [15, 20], [4, 6], [40, 60])
	assert_eq(table.independent[0].drop_chance_percent, 50.0)


func test_problems_of_the_material_carry_its_name() -> void:
	var encounter := BossEncounterConfig.new()
	encounter.material_loot = LootFixture.table([LootFixture.entry("")])

	assert_has(encounter.validate(), "material_loot: guaranteed[0]: item_id fehlt.")
