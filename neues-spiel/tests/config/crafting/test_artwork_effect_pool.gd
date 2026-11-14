extends GutTest

# Neu, ohne TS-Vorlage (PRD Crafting-Qualität, Abschnitt 5.1, Etappe 1): der Effekt-Pool. Jeder der
# sechs Effekte steht einmal drin, Gewicht je Effekt 1 (gleichverteilt).

const CONFIG_DIRECTORY: String = "res://src/config/crafting"
const POOL_PATH: String = "res://src/config/crafting/artwork_effect_pool.tres"
const EXPECTED_IDS: Array[String] = [
	"crit_ember", "ember_core", "melting_point", "phoenix_feather", "spark_shield", "twin_fire"
]


func _valid_pool() -> ArtworkEffectPool:
	return (load(POOL_PATH) as ArtworkEffectPool).duplicate(true) as ArtworkEffectPool


func test_all_effect_pool_files_are_valid() -> void:
	var pools := ResourceScan.load_all_of_class(CONFIG_DIRECTORY, ArtworkEffectPool)

	# Juwelier und Schmiede (PRD Schmiede-Kunstwerke 2).
	assert_eq(pools.size(), 2)
	for pool in pools:
		assert_eq((pool as ArtworkEffectPool).validate(), [] as Array[String], pool.resource_path)


func test_the_pool_has_the_six_effects_with_weight_1() -> void:
	var pool := load(POOL_PATH) as ArtworkEffectPool

	var ids: Array[String] = []
	for entry in pool.entries:
		ids.append(entry.effect.id)
		assert_eq(entry.weight, 1, entry.effect.id)
	ids.sort()
	assert_eq(ids, EXPECTED_IDS)


func test_an_effect_is_found_by_its_id() -> void:
	var pool := load(POOL_PATH) as ArtworkEffectPool

	assert_eq(pool.get_effect("twin_fire").display_name, "Zwillingsfeuer")
	assert_null(pool.get_effect("unbekannt"))


func test_the_total_weight_is_the_sum_of_all_weights() -> void:
	var pool := _valid_pool()
	pool.entries[0].weight = 4

	assert_eq(pool.get_total_weight(), 9)


func test_an_empty_pool_is_rejected() -> void:
	var pool := ArtworkEffectPool.new()

	assert_string_contains(" ".join(pool.validate()), "entries")


func test_a_weight_of_zero_is_rejected() -> void:
	var pool := _valid_pool()
	pool.entries[2].weight = 0

	assert_string_contains(" ".join(pool.validate()), "weight")


func test_a_double_effect_is_rejected() -> void:
	var pool := _valid_pool()
	pool.entries.append(pool.entries[0])

	assert_string_contains(" ".join(pool.validate()), "doppelt")


func test_an_entry_without_an_effect_is_rejected() -> void:
	var pool := _valid_pool()
	pool.entries[1].effect = null

	assert_string_contains(" ".join(pool.validate()), "effect")


func test_the_problems_of_an_effect_are_named_with_its_id() -> void:
	var pool := _valid_pool()
	var broken_effect := pool.entries[0].effect.duplicate() as ArtworkEffectDef
	broken_effect.display_name = ""
	pool.entries[0].effect = broken_effect

	var problems := " ".join(pool.validate())

	assert_string_contains(problems, broken_effect.id)
	assert_string_contains(problems, "display_name")
