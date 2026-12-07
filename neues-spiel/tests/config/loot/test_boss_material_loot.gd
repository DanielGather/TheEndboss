extends GutTest

# PRD_Beute_Fortschrittskette 4.5: Jeder Boss gibt bei einem Sieg zusätzlich Material
# (`BossEncounterConfig.material_loot`). Startwerte aus der Tabelle des PRD: garantiert Kupferbarren
# und ein Zusatzmaterial, unabhängig Eisenerz (seit 20.11.2026 × 10, weil ein Eisenbarren wie
# Kupfer 10 Erz kostet; Entscheidung von Daniel).

const ENCOUNTER_PATHS: Dictionary[String, String] = {
	"warlock": "res://src/config/boss_encounter_config.tres",
	"deathknight": "res://src/config/deathknight_encounter_config.tres",
	"soul_shepherd": "res://src/config/soul_shepherd_encounter_config.tres",
	"archivist": "res://src/config/archivist/archivist_encounter_config.tres",
}
## Die Ressource je Boss (PRD Boss-Ressourcen und Unikate 4, Item-Umbau Teil 3, Etappe 1).
const BOSS_RESOURCES: Dictionary[String, String] = {
	"warlock": "hell_spark",
	"deathknight": "frost_seal",
	"soul_shepherd": "bound_soul",
	"archivist": "forbidden_page",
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
	# Dazu die Boss-Ressource: Stufe 2 bis 4 sicher, Stufe 1 als unabhängiger Eintrag dahinter.
	assert_eq(table.guaranteed.size(), 5, boss_id)
	_assert_entry(table.guaranteed[0], "ingot_copper", ingots[0], ingots[1])
	_assert_entry(table.guaranteed[1], extra_id, extra[0], extra[1])
	assert_eq(table.independent.size(), 2, boss_id)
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


## Die Einträge der Boss-Ressource, die auf dieser Stufe gelten: [Chance, Menge min, Menge max].
func _resource_entries(boss_id: String, tier: int) -> Array:
	var table := _material_of(boss_id)
	var found: Array = []
	for entry in table.guaranteed:
		if entry.item_id == BOSS_RESOURCES[boss_id] and entry.is_active_on_tier(tier):
			found.append([100.0, entry.quantity_min, entry.quantity_max])
	for entry in table.independent:
		if entry.item_id == BOSS_RESOURCES[boss_id] and entry.is_active_on_tier(tier):
			found.append([entry.drop_chance_percent, entry.quantity_min, entry.quantity_max])
	return found


func test_the_three_bosses_with_tiers_give_their_resource_by_tier() -> void:
	# PRD 4.2: Stufe 1 50 % auf 1, Stufe 2 sicher 1, Stufe 3 sicher 2, Stufe 4 sicher 3.
	for boss_id: String in ["warlock", "deathknight", "soul_shepherd"]:
		assert_eq(_resource_entries(boss_id, 1), [[50.0, 1, 1]], boss_id)
		assert_eq(_resource_entries(boss_id, 2), [[100.0, 1, 1]], boss_id)
		assert_eq(_resource_entries(boss_id, 3), [[100.0, 2, 2]], boss_id)
		assert_eq(_resource_entries(boss_id, 4), [[100.0, 3, 3]], boss_id)


func test_the_archivist_gives_two_forbidden_pages_and_nothing_else() -> void:
	# PRD 4.2: Der Archivar hat keine Stufen und gibt 2; seine erste Material-Tabelle.
	var table := _material_of("archivist")

	assert_not_null(table)
	assert_eq(_resource_entries("archivist", 1), [[100.0, 2, 2]])
	assert_eq(table.get_all_entries().size(), 1)
	assert_eq(table.validate(), [] as Array[String])


func test_problems_of_the_material_carry_its_name() -> void:
	var encounter := BossEncounterConfig.new()
	encounter.material_loot = LootFixture.table([LootFixture.entry("")])

	assert_has(encounter.validate(), "material_loot: guaranteed[0]: item_id fehlt.")
