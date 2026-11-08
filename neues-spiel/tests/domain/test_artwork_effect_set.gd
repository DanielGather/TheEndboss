extends GutTest

# Neu, ohne TS-Vorlage (PRD Crafting-Qualität 5.1, Etappe 6): Das `ArtworkEffectSet` sind die
# Kunstwerk-Effekte, die in einem Lauf gelten: nur Items im übergebenen (aktiven) Raster, jeder
# Effekt höchstens einmal ("Gleicher Effekt stapelt nicht"), in der Reihenfolge des Pools.

var _pool: ArtworkEffectPool


func before_all() -> void:
	_pool = load("res://src/config/crafting/artwork_effect_pool.tres") as ArtworkEffectPool


func _ring(instance_id: String) -> GridItemEntry:
	return GridItemEntry.create(instance_id, "copper_ring", 0, 0, 0)


func test_an_empty_grid_has_no_effects() -> void:
	var effect_set := ArtworkEffectSet.from_grid([] as Array[GridItemEntry], {}, _pool)

	assert_true(effect_set.is_empty())
	assert_eq(effect_set.get_effects().size(), 0)


func test_a_ring_without_an_effect_adds_nothing() -> void:
	var grid: Array[GridItemEntry] = [_ring("crafted-0")]

	var effect_set := ArtworkEffectSet.from_grid(grid, {}, _pool)

	assert_true(effect_set.is_empty())


func test_an_artwork_adds_its_effect() -> void:
	var grid: Array[GridItemEntry] = [_ring("crafted-0")]

	var effect_set := ArtworkEffectSet.from_grid(grid, {"crafted-0": "twin_fire"}, _pool)

	assert_true(effect_set.has_effect("twin_fire"))
	assert_false(effect_set.has_effect("ember_core"))
	assert_eq(effect_set.get_effect_ids(), ["twin_fire"] as Array[String])


func test_the_same_effect_twice_counts_once() -> void:
	var grid: Array[GridItemEntry] = [_ring("crafted-0"), _ring("crafted-1")]
	var effects: Dictionary[String, String] = {"crafted-0": "ember_core", "crafted-1": "ember_core"}

	var effect_set := ArtworkEffectSet.from_grid(grid, effects, _pool)

	assert_eq(effect_set.get_effect_ids(), ["ember_core"] as Array[String])


func test_different_effects_come_in_the_order_of_the_pool() -> void:
	var grid: Array[GridItemEntry] = [_ring("crafted-5"), _ring("crafted-2")]
	var effects: Dictionary[String, String] = {
		"crafted-5": "melting_point", "crafted-2": "twin_fire"
	}

	var effect_set := ArtworkEffectSet.from_grid(grid, effects, _pool)

	var pool_order: Array[String] = []
	for entry in _pool.entries:
		pool_order.append(entry.effect.id)
	var expected: Array[String] = []
	for effect_id in pool_order:
		if effect_id in ["melting_point", "twin_fire"]:
			expected.append(effect_id)
	assert_eq(effect_set.get_effect_ids(), expected)
	assert_eq(effect_set.get_effects().size(), 2)


func test_an_effect_of_an_item_outside_the_grid_does_not_count() -> void:
	var grid: Array[GridItemEntry] = [_ring("crafted-0")]

	var effect_set := ArtworkEffectSet.from_grid(grid, {"crafted-9": "twin_fire"}, _pool)

	assert_true(effect_set.is_empty())


func test_an_unknown_effect_id_is_ignored() -> void:
	var grid: Array[GridItemEntry] = [_ring("crafted-0")]

	var effect_set := ArtworkEffectSet.from_grid(grid, {"crafted-0": "no_such_effect"}, _pool)

	assert_true(effect_set.is_empty())
