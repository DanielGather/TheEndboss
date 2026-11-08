extends GutTest

# Neu, ohne TS-Vorlage (PRD Crafting-Qualität 7.4, Etappe 6): Die Leiste zeigt je aktivem
# Kunstwerk-Effekt einen Chip mit dem Namen; die Erklärung steht im Tooltip. Ohne Effekt ist sie
# unsichtbar. Sie fängt keine Klicks (Tooltips brauchen sie, deshalb nur die Chips).

const BarScene = preload("res://src/ui/artwork_effect_bar.tscn")

var _pool: ArtworkEffectPool


func before_all() -> void:
	_pool = load("res://src/config/crafting/artwork_effect_pool.tres") as ArtworkEffectPool


func _bar() -> ArtworkEffectBar:
	return add_child_autofree(BarScene.instantiate()) as ArtworkEffectBar


func _set_of(effect_ids: Array[String]) -> ArtworkEffectSet:
	var grid: Array[GridItemEntry] = []
	var effects: Dictionary[String, String] = {}
	for index in effect_ids.size():
		var instance_id := "crafted-%d" % index
		grid.append(GridItemEntry.create(instance_id, "copper_ring", 0, 0, 0))
		effects[instance_id] = effect_ids[index]
	return ArtworkEffectSet.from_grid(grid, effects, _pool)


func test_without_effects_the_bar_is_hidden() -> void:
	var bar := _bar()

	bar.show_effects(ArtworkEffectSet.new())

	assert_false(bar.visible)
	assert_eq(bar.get_chip_names().size(), 0)


func test_each_effect_gets_a_chip_with_its_name() -> void:
	var bar := _bar()

	bar.show_effects(_set_of(["twin_fire", "spark_shield"] as Array[String]))

	assert_true(bar.visible)
	assert_eq(bar.get_chip_names().size(), 2)
	assert_has(bar.get_chip_names(), "Zwillingsfeuer")
	assert_has(bar.get_chip_names(), "Funkenschild")


func test_the_tooltip_of_a_chip_is_the_description() -> void:
	var bar := _bar()

	bar.show_effects(_set_of(["twin_fire"] as Array[String]))

	var expected := _pool.get_effect("twin_fire").describe()
	assert_eq(bar.get_chip_tooltip("Zwillingsfeuer"), expected)


func test_showing_again_replaces_the_chips() -> void:
	var bar := _bar()
	bar.show_effects(_set_of(["twin_fire"] as Array[String]))

	bar.show_effects(_set_of(["ember_core"] as Array[String]))
	await get_tree().process_frame

	assert_eq(bar.get_chip_names(), ["Glutkern"] as Array[String])


func _quality_config() -> QualityConfig:
	return load("res://src/config/crafting/quality_config.tres") as QualityConfig


func _defense_of(effect_ids: Array[String]) -> ArtworkDefense:
	return ArtworkDefense.create(_set_of(effect_ids))


func test_the_shield_chip_shows_the_charges() -> void:
	var bar := _bar()
	var config := _quality_config()
	var defense := _defense_of(["spark_shield"] as Array[String])
	bar.show_effects(_set_of(["spark_shield"] as Array[String]))

	bar.show_defense(defense, config)
	assert_eq(bar.get_chip_names(), ["Funkenschild 5/5"] as Array[String])
	defense.absorb_hit()
	bar.show_defense(defense, config)

	assert_eq(bar.get_chip_names(), ["Funkenschild 4/5"] as Array[String])
	assert_eq(bar.get_chip_tooltip("Funkenschild"), _pool.get_effect("spark_shield").describe())


func test_a_used_feather_is_dimmed_and_marked() -> void:
	var bar := _bar()
	var config := _quality_config()
	var defense := _defense_of(["phoenix_feather"] as Array[String])
	bar.show_effects(_set_of(["phoenix_feather"] as Array[String]))
	var vitals := PlayerVitals.create(100.0)
	vitals.take_damage(100.0)
	defense.try_revive(vitals, 10.0)

	bar.show_defense(defense, config)

	assert_eq(bar.get_chip_names(), ["Phönixfeder (verbraucht)"] as Array[String])
	assert_eq(bar.get_child(0).modulate.a, config.bar_used_alpha)
