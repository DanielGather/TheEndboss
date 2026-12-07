extends GutTest

# Item-Umbau Teil 3, Etappe 4 (PRD Boss-Ressourcen und Unikate 5.1): Sperren und Verlust der
# Unikate, Fund-Liste, Spielstand und Spielerstärke (F5).
# Echter Inhalt, feste Seeds. Erwartet von Hand aus dem PRD und den Configs:
# - Gesperrt: Neu würfeln, Verderben, die vier Schritte mit Boss-Ressource. Erlaubt: Sockel (nur
#   Schultern) und Qualitäts-Wurf.
# - Einschmelzen gibt eine Glorreiche Essenz; Massen-Einschmelzen lässt Unikate liegen.
# - `found_item_ids` bekommt „unique_<id>“.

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


# --- Sperren ---


func test_reroll_and_corruption_refuse_a_unique() -> void:
	var save := _save()
	var gear := save.meta_progression.gear

	var reroll := ItemReforge.check_reroll(save.holdings, gear, PIECE, "essence_glorious", content)
	var corrupt := ItemCorruption.check_corrupt(save.holdings, gear, PIECE, content)

	assert_eq(reroll.code, ErrorCodes.REFORGE_ITEM_UNIQUE)
	assert_eq(corrupt.code, ErrorCodes.REFORGE_ITEM_UNIQUE)


func test_the_four_boss_resource_steps_refuse_a_unique() -> void:
	var save := _save()
	var gear := save.meta_progression.gear
	var holdings := save.holdings

	assert_eq(
		BossReforge.check_afterglow(holdings, gear, PIECE, content).code,
		ErrorCodes.REFORGE_ITEM_UNIQUE
	)
	assert_eq(
		BossReforge.check_hold(holdings, gear, PIECE, "essence_glorious", 0, content).code,
		ErrorCodes.REFORGE_ITEM_UNIQUE
	)
	assert_eq(
		BossReforge.check_choice(holdings, gear, PIECE, 0, content).code,
		ErrorCodes.REFORGE_ITEM_UNIQUE
	)
	assert_eq(
		(
			BossReforge
			. check_transfer(
				holdings, gear, save.meta_progression.relics, PIECE, "other", 0, 0, content
			)
			. code
		),
		ErrorCodes.REFORGE_ITEM_UNIQUE
	)


func test_a_unique_may_still_get_a_socket_and_a_new_quality() -> void:
	var bearer := _save(BEARER)
	var gloves := _save(GLOVES)

	var socket := ItemReforge.check_add_socket(
		bearer.holdings, bearer.meta_progression.gear, PIECE, content
	)
	var no_socket := ItemReforge.check_add_socket(
		gloves.holdings, gloves.meta_progression.gear, PIECE, content
	)
	var quality := ItemReforge.check_reroll_quality(
		gloves.holdings, gloves.meta_progression.gear, PIECE, content
	)

	assert_true(socket.is_ok, socket.message)
	assert_eq(no_socket.code, ErrorCodes.REFORGE_NO_SOCKETS_ON_TYPE)
	assert_true(quality.is_ok, quality.message)


# --- Verlust ---


func test_salvaging_a_unique_gives_a_glorious_essence() -> void:
	var salvage_yield := ItemSalvage.get_yield(GLOVES, _unique_values("deathknight", 2), content)

	assert_eq(salvage_yield.essences, {"essence_glorious": 1} as Dictionary[String, int])


func test_bulk_salvage_leaves_a_unique_alone() -> void:
	var save := _save()
	var state := CraftingState.create(save.holdings, save.account_stats)
	var kinds: Array[ItemCategory.Kind] = [
		ItemCategory.Kind.GEAR, ItemCategory.Kind.JEWEL, ItemCategory.Kind.FRAME
	]

	var candidates := ItemSalvage.find_bulk_candidates(
		state, save.meta_progression.relics, TIER.ARTWORK, kinds, content
	)

	assert_false(candidates.has(PIECE))


# --- Fund-Liste und Spielstand ---


func test_a_unique_is_recorded_as_found_under_its_own_key() -> void:
	var save := _save()

	var found := FoundItems.record(save, content).meta_progression.found_item_ids

	assert_true(found.has("unique_" + GLOVES))
	assert_eq(FoundItems.unique_key(GLOVES), "unique_unique_splinter_gloves")
	assert_eq(
		FoundItems.get_hidden_unique_names(save, content),
		["Splitterhandschuhe", "Glutträger"] as Array[String]
	)
	assert_eq(
		FoundItems.get_hidden_unique_names(FoundItems.record(save, content), content),
		["Glutträger"] as Array[String]
	)


func test_a_unique_survives_a_save_round_trip() -> void:
	var save := FoundItems.record(_save(GLOVES, true), content)
	var document := save.to_dict()

	var loaded := SaveData.from_dict(SaveFixture.through_json(document), content)

	assert_true(loaded.is_ok, loaded.message)
	if loaded.is_ok:
		assert_eq((loaded as LoadedSave).save_data.to_dict(), document)


# --- Spielerstärke (F5) ---


func test_a_unique_counts_for_strength_only_with_its_base_value() -> void:
	# F5 (bis Daniel antwortet): Der Effekt zählt nicht zur gemessenen Stärke; der Grundwert zählt
	# wie bei jedem Stück. Dieselben Werte auf normalen Handschuhen ergeben dieselbe Stärke.
	var values := _unique_values("deathknight", 2)
	var unique_save := SaveFixture.with_gear_piece(
		SaveData.create_new(content), PIECE, GLOVES, values, true, content
	)
	var plain_save := SaveFixture.with_gear_piece(
		SaveData.create_new(content), PIECE, "deathknight_gauntlets", values, true, content
	)

	var unique_power := _power(unique_save)
	var plain_power := _power(plain_save)

	assert_almost_eq(unique_power.power, plain_power.power, 0.0001)


func _power(save: SaveData) -> PlayerPowerResult:
	var final_stats := CharacterStats.compute_final_stats(
		save.active_grid,
		content,
		save.item_qualities,
		null,
		null,
		{},
		0,
		null,
		save.meta_progression.gear
	)
	return PlayerPower.compute(
		final_stats,
		CharacterStats.compute_final_stats([], content),
		content.dungeon.abilities.fireball,
		content.character_config,
		content.dungeon.power
	)
