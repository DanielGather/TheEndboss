extends GutTest

# Item-Umbau Teil 3, Etappe 4 (PRD Boss-Ressourcen und Unikate 5.1): das Fundament der Unikate.
# Echter Inhalt, feste Seeds. Erwartet von Hand aus dem PRD und den Configs:
# - Grundwert im Fenster des Bosses auf Stufe 4: Warlock T4–T3, Deathknight T2–T1; keine Affixe.
# - Qualität mindestens die der Boss-Beute auf Stufe 4 (Gut); nie ein Kunstwerk-Effekt.
# - Sockel wie jedes Stück: Hände nie.
# - Effekte je Unikat einmal, zwei verschiedene beide; vor den Affixen.
# Sperren, Verlust, Fund-Liste und Stärke: test_unique_item_locks.

const GLOVES: String = "unique_splinter_gloves"
const BEARER: String = "unique_ember_bearer"
const PIECE: String = "piece-1"
const TIER := ItemQuality.Tier
const TAG = AbilityTag.Tag

var content: GameContent


func before_all() -> void:
	content = SaveFixture.load_content()


func _rng(seed_value: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng


## Die Werte eines Unikats ohne Würfeln: Grundwert Leben (Tier, Wurf 0,5), keine Affixe.
func _unique_values(origin_id: String, tier: int, socket_count: int = 0) -> ItemAffixes:
	return SaveFixture.rolled_piece(&"life", tier, 0.5, [], socket_count, origin_id)


## Ein Unikat im Lager (oder im aktiven Raster) mit reichlich Material für jeden Schritt.
func _save(item_id: String = GLOVES, in_active_grid: bool = false) -> SaveData:
	var materials: Dictionary[String, int] = {
		"hell_spark": 2,
		"frost_seal": 2,
		"bound_soul": 2,
		"forbidden_page": 2,
		"black_ember": 5,
		"essence_glorious": 2,
		"spirit_essence": 20,
		"bone_dust": 20,
		"ingot_iron": 20,
		"ingot_mithril": 20,
		"ingot_copper": 20,
	}
	var save := SaveFixture.with_materials(SaveData.create_new(content), materials, content)
	var origin := (content.get_item(item_id) as GridEquipmentItemDef).unique.boss_id
	return SaveFixture.with_gear_piece(
		save, PIECE, item_id, _unique_values(origin, 2), in_active_grid, content
	)


func _grid(item_ids: Array[String]) -> Array[GridItemEntry]:
	var grid: Array[GridItemEntry] = []
	for index in item_ids.size():
		grid.append(GridItemEntry.create("u-%d" % index, item_ids[index], index * 3, 0, 0))
	return grid


func _collect(item_ids: Array[String]) -> GearAffixEffects:
	return GearAffixEffects.collect(
		_grid(item_ids), GearAffixStore.create_empty(), {} as Dictionary[String, int], content
	)


# --- Daten ---


func test_both_uniques_validate_and_carry_their_boss() -> void:
	var gloves := content.get_item(GLOVES) as GridEquipmentItemDef
	var bearer := content.get_item(BEARER) as GridEquipmentItemDef

	assert_true(gloves.is_unique())
	assert_true(bearer.is_unique())
	assert_eq(gloves.validate(), [] as Array[String])
	assert_eq(bearer.validate(), [] as Array[String])
	assert_eq(gloves.unique.boss_id, "deathknight")
	assert_eq(bearer.unique.boss_id, "warlock")
	assert_eq(gloves.equipment_slot, GridEquipmentItemDef.EquipmentSlot.HANDS)
	assert_eq(bearer.equipment_slot, GridEquipmentItemDef.EquipmentSlot.SHOULDERS)
	assert_false((content.get_item("deathknight_gauntlets") as GridEquipmentItemDef).is_unique())


func test_the_unique_config_validates_and_its_colour_is_none_of_the_quality_colours() -> void:
	var config := content.gear_affixes.unique

	assert_eq(config.validate(), [] as Array[String])
	for tier_def in content.quality_config.tiers:
		assert_ne(config.rarity_color, tier_def.color, tier_def.display_name)


func test_a_unique_without_effect_or_text_is_refused() -> void:
	var unique := UniqueItemDef.new()

	var problems := unique.validate()

	assert_true(problems.has("boss_id fehlt."))
	assert_true(problems.has("Ein Unikat braucht mindestens einen Effekt oder eine Regel."))
	assert_true(problems.has("drawback_text fehlt."))


func test_the_unique_config_needs_its_placeholders() -> void:
	var config := UniqueConfig.new()
	config.run_warning_format = "Unikat"

	assert_eq(config.validate(), ["run_warning_format braucht {warning}."] as Array[String])


func test_no_boss_loot_table_drops_a_unique() -> void:
	assert_eq(GearContentCheck.find_problems(content), [] as Array[String])
	for table in content.boss_loot_tables:
		assert_false(table.has_drop(GLOVES), table.boss_id)
		assert_false(table.has_drop(BEARER), table.boss_id)


# --- Fund ---


func test_the_gloves_roll_a_base_in_the_deathknight_window_without_affixes_or_sockets() -> void:
	var pool := content.gear_affixes.get_pool(GridEquipmentItemDef.EquipmentSlot.HANDS)
	var base_ids: Array[StringName] = []
	for entry in pool.base_values:
		base_ids.append(entry.affix_id)
	for seed_value in 40:
		var drop := UniqueRoll.roll_piece(GLOVES, content, _rng(seed_value))

		assert_not_null(drop)
		assert_eq(drop.item_id, GLOVES)
		assert_true(base_ids.has(drop.affixes.base_value.affix_id))
		assert_between(drop.affixes.base_value.tier, 1, 2, "Seed %d" % seed_value)
		assert_eq(drop.affixes.affixes.size(), 0)
		assert_eq(drop.affixes.socket_count, 0, "Hände tragen keine Sockel")
		assert_eq(drop.affixes.origin_id, "deathknight")
		assert_true(drop.quality >= TIER.GOOD, "Seed %d" % seed_value)
		assert_eq(drop.artwork_effect_id, "")


func test_the_ember_bearer_rolls_a_base_in_the_warlock_window() -> void:
	for seed_value in 40:
		var drop := UniqueRoll.roll_piece(BEARER, content, _rng(seed_value))

		assert_between(drop.affixes.base_value.tier, 3, 4, "Seed %d" % seed_value)
		assert_eq(drop.affixes.origin_id, "warlock")
		assert_true(drop.quality >= TIER.GOOD)


func test_values_added_without_a_roll_are_rolled_like_the_find() -> void:
	var values := GearOrigin.roll_affixes(GLOVES, content, _rng(5))

	assert_eq(values.affixes.size(), 0)
	assert_eq(values.origin_id, "deathknight")
	assert_between(values.base_value.tier, 1, 2)


func test_the_minimum_quality_is_that_of_boss_loot_on_tier_four() -> void:
	var gloves := content.get_item(GLOVES) as GridEquipmentItemDef

	assert_eq(UniqueRoll.get_min_quality(gloves.unique, content), TIER.GOOD)


func test_only_a_unique_is_rolled_as_one() -> void:
	assert_null(UniqueRoll.roll_piece("deathknight_gauntlets", content, _rng(1)))
	assert_null(UniqueRoll.roll_piece("ingot_iron", content, _rng(1)))


func test_a_unique_never_gets_an_artwork_effect() -> void:
	var gloves := content.get_item(GLOVES) as GridEquipmentItemDef

	for seed_value in 10:
		assert_eq(GearFind.roll_artwork_effect(gloves, TIER.ARTWORK, content, _rng(seed_value)), "")


# --- Effekte ---


func test_the_effects_of_a_unique_are_collected_once_even_when_worn_twice() -> void:
	var once := _collect([GLOVES])
	var twice := _collect([GLOVES, GLOVES])

	assert_eq(once.unique_effects.size(), 2)
	assert_eq(twice.unique_effects.size(), 2)
	assert_eq(twice.unique_items.size(), 1)


func test_two_different_uniques_both_work() -> void:
	var both := _collect([GLOVES, BEARER])

	assert_eq(both.unique_items.size(), 2)
	assert_eq(both.unique_effects.size(), 4)


func test_unique_effects_are_filtered_by_tags_and_come_before_the_affixes() -> void:
	var gear := GearAffixStore.create_empty().with_piece(
		"helm",
		SaveFixture.rolled_piece(
			&"life",
			6,
			0.0,
			[SaveFixture.rolled(&"projectile_damage", 6, 0.0), SaveFixture.rolled(&"barrier", 6, 0)]
		)
	)
	var grid := _grid([GLOVES])
	grid.append(GridItemEntry.create("helm", "gear_head", 0, 4, 0))
	var collected := GearAffixEffects.collect(grid, gear, {} as Dictionary[String, int], content)

	var for_fireball := collected.get_effects_for(TAG.PROJECTILE | TAG.FIRE)
	var for_pulse := collected.get_effects_for(TAG.AREA | TAG.FIRE)

	assert_true(for_fireball[0] is TaggedNoCritEffect)
	assert_true(for_fireball[1] is AdditionalProjectilesEffect)
	assert_true(for_fireball[2] is DamageBonusEffect)
	assert_eq(for_pulse.size(), 0, "Weder Splitter noch Geschoss-Schaden für den Pulsschlag")


func test_the_ember_bearer_strengthens_areas_and_auras_only() -> void:
	var collected := _collect([BEARER])

	assert_eq(collected.get_effects_for(TAG.AREA | TAG.FIRE).size(), 2)
	assert_eq(collected.get_effects_for(TAG.AURA).size(), 2)
	assert_eq(collected.get_effects_for(TAG.PROJECTILE | TAG.FIRE).size(), 0)
	var tally := AbilityEffectTally.from_effects(collected.get_effects_for(TAG.AREA))
	assert_almost_eq(tally.area_bonus_percent, 40.0, 0.0001)
	assert_almost_eq(tally.get_damage_factor(), 1.25, 0.0001)


func test_the_rules_of_a_unique_reach_the_rules_of_the_figure_once() -> void:
	# Der Haken für den Selbstbrand des Glutträgers (Etappe 6): Eine Regel im Unikat landet bei den
	# Regeln der Figur. Hier eine Ersatz-Regel an einer Kopie des Glutträgers.
	var bearer := (
		(content.get_item(BEARER) as GridEquipmentItemDef).duplicate() as GridEquipmentItemDef
	)
	bearer.unique = bearer.unique.duplicate() as UniqueItemDef
	var stand_in := TargetKindDamageRule.new()
	bearer.unique.rules = [stand_in] as Array[PassiveRuleDef]
	var patched := content.duplicate() as GameContent
	patched.items = content.items.duplicate()
	patched.items[patched.items.find(content.get_item(BEARER))] = bearer

	var collected := GearAffixEffects.collect(
		_grid([BEARER, BEARER]),
		GearAffixStore.create_empty(),
		{} as Dictionary[String, int],
		patched
	)

	assert_eq(collected.rules, [stand_in] as Array[PassiveRuleDef])
