extends GutTest

# Item-Umbau Teil 2, Etappe 5 (PRD Item-Umschmieden 6): Verderben von Ausrüstung. Echter Inhalt,
# feste Seeds. Erwartet von Hand aus dem PRD: Kosten 1 Schwarzglut; Ausgänge Dritter Affix 25,
# Überladen 20, Umbruch 15, Nichts 30, Zerfall 10 (Summe 100). Dritter Affix aus dem besten Fenster
# der Herkunft (Krypta T5–T4, Friedhof T2–T1); Überladen hebt jeden Platz um ein Tier, auch über die
# Herkunfts-Grenze, ein Platz auf T1 bekommt den besten Wurf (1,0); Umbruch würfelt einen Affix neu
# (Tier wie bisher); Zerfall nimmt einen Affix weg. Das Stück geht nie verloren; danach ist es
# verderbt und lässt sich nur noch sockeln, nicht mehr neu würfeln und nicht erneut verderben.

const PIECE: String = "piece-1"
const RESULT := ItemCorruption.Result

var content: GameContent


func before_all() -> void:
	content = SaveFixture.load_content()


## Ein Helm dieser Herkunft im Lager: Grundwert Leben (Tier, Wurf 0,3), Lebensregeneration auf
## demselben Tier (Wurf 0), Feuerschaden ein Tier besser (Wurf 0,5), ein Sockel; dazu Materialien.
func _save(
	origin_id: String = "crypt",
	tier: int = 6,
	materials: Dictionary[String, int] = {"black_ember": 1},
	corrupted: bool = false
) -> SaveData:
	var piece := ItemAffixes.create(
		SaveFixture.rolled(&"life", tier, 0.3),
		[
			SaveFixture.rolled(&"life_regen", tier, 0.0),
			SaveFixture.rolled(&"fire_damage", tier - 1, 0.5)
		],
		1,
		origin_id,
		corrupted
	)
	var save := SaveFixture.with_materials(SaveData.create_new(content), materials, content)
	return SaveFixture.with_gear_piece(save, PIECE, "gear_head", piece, false, content)


func _rng(seed_value: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng


func _plan(save: SaveData, seed_value: int) -> Outcome:
	return ItemCorruption.plan_corrupt(
		save.holdings, save.meta_progression.gear, PIECE, content, _rng(seed_value)
	)


func _forced(save: SaveData, result: ItemCorruption.Result, seed_value: int) -> ItemCorruptionPlan:
	var outcome := ItemCorruption.plan_forced(
		save.holdings, save.meta_progression.gear, PIECE, result, content, _rng(seed_value)
	)
	assert_true(outcome.is_ok, outcome.message)
	return outcome as ItemCorruptionPlan


func _ids(piece: ItemAffixes) -> Array[StringName]:
	var ids: Array[StringName] = []
	for rolled in piece.affixes:
		ids.append(rolled.affix_id)
	return ids


func test_corruption_costs_one_black_ember() -> void:
	assert_eq(ItemCorruption.get_cost(content), {"black_ember": 1} as Dictionary[String, int])

	var plan := _plan(_save(), 1) as ItemCorruptionPlan

	assert_eq(plan.holdings_after.count_of("black_ember"), 0)
	assert_true(plan.holdings_after.has_instance(PIECE), "das Stück bleibt")


func test_every_outcome_leaves_a_corrupted_piece_with_base_sockets_and_origin() -> void:
	for result: ItemCorruption.Result in RESULT.values():
		var plan := _forced(_save(), result, 3)

		assert_eq(plan.result, result)
		assert_true(plan.affixes_after.is_corrupted, str(result))
		assert_false(plan.affixes_before.is_corrupted)
		assert_eq(plan.affixes_after.socket_count, 1)
		assert_eq(plan.affixes_after.origin_id, "crypt")
		assert_eq(plan.affixes_after.base_value.affix_id, &"life")
		assert_false(plan.changes_quality)


func test_a_third_affix_comes_from_the_best_window_of_the_crypt() -> void:
	var tiers := {}
	for seed_value in 200:
		var plan := _forced(_save(), RESULT.THIRD_AFFIX, seed_value)
		var after := plan.affixes_after
		assert_eq(after.affixes.size(), 3)
		assert_eq(after.to_dict()["affixes"].slice(0, 2), plan.affixes_before.to_dict()["affixes"])
		var added := after.affixes[2]
		assert_false([&"life", &"life_regen", &"fire_damage"].has(added.affix_id), added.affix_id)
		assert_eq(plan.changed_index, 2)
		tiers[added.tier] = tiers.get(added.tier, 0) + 1

	assert_eq(tiers.keys().size(), 2, "zwei Tiers: %s" % tiers)
	assert_true(tiers.has(4) and tiers.has(5), "Krypta T5–T4: %s" % tiers)
	assert_gt(tiers[5], tiers[4], "das schlechtere Tier ist häufiger (2 : 1)")


func test_a_third_affix_on_a_graveyard_piece_lands_on_t2_or_t1() -> void:
	var tiers := {}
	for seed_value in 100:
		var added := _forced(_save("graveyard", 4), RESULT.THIRD_AFFIX, seed_value).affixes_after
		tiers[added.affixes[2].tier] = true

	assert_eq(tiers.keys().size(), 2)
	assert_true(tiers.has(1) and tiers.has(2), str(tiers))


func test_the_third_affix_window_follows_the_origin() -> void:
	var expected := {"crypt": [4, 5], "warlock": [3, 4], "graveyard": [1, 2], "deathknight": [1, 2]}
	for origin_id: String in expected:
		var piece := _save(origin_id).meta_progression.gear.get_affixes(PIECE)
		var window := ItemCorruption.get_third_affix_window(piece, content)
		assert_eq([window.best_tier, window.worst_tier], expected[origin_id], origin_id)


func test_overload_lifts_every_place_one_tier_even_over_the_origin_cap() -> void:
	# Krypta-Grenze T4: Ein T4-Platz wird T3, ein T3-Platz T2.
	var plan := _forced(_save("crypt", 4), RESULT.OVERLOAD, 5)
	var after := plan.affixes_after

	assert_eq([after.base_value.tier, after.base_value.roll_t], [3, 0.3], "Grundwert, Wurf bleibt")
	assert_eq([after.affixes[0].tier, after.affixes[0].roll_t], [3, 0.0])
	assert_eq([after.affixes[1].tier, after.affixes[1].roll_t], [2, 0.5])
	assert_eq(_ids(after), [&"life_regen", &"fire_damage"] as Array[StringName])
	assert_eq(plan.changed_index, -1, "alle Plätze")


func test_overload_gives_a_tier_one_place_the_best_roll() -> void:
	var plan := _forced(_save("graveyard", 2), RESULT.OVERLOAD, 5)
	var after := plan.affixes_after

	assert_eq([after.base_value.tier, after.base_value.roll_t], [1, 0.3])
	assert_eq([after.affixes[1].tier, after.affixes[1].roll_t], [1, 1.0], "T1 bleibt, bester Wurf")


func test_overload_leaves_a_count_affix_without_tier() -> void:
	var piece := ItemAffixes.create(
		SaveFixture.rolled(&"attack_damage", 3, 0.5),
		[
			SaveFixture.rolled(&"extra_pierce", RolledAffix.NO_TIER, 0.0),
			SaveFixture.rolled(&"crit_chance", 3, 0.2)
		],
		0,
		"graveyard"
	)
	var save := SaveFixture.with_materials(
		SaveData.create_new(content), {"black_ember": 1} as Dictionary[String, int], content
	)
	save = SaveFixture.with_gear_piece(save, PIECE, "gear_hands", piece, false, content)

	var after := _forced(save, RESULT.OVERLOAD, 1).affixes_after

	assert_eq(after.affixes[0].tier, RolledAffix.NO_TIER)
	assert_eq(after.affixes[1].tier, 2)
	assert_eq(GearAffixCheck.find_problem(after, content.gear_affixes), "")


func test_upheaval_rerolls_exactly_one_affix_on_its_old_tier() -> void:
	var seen_indices := {}
	for seed_value in 60:
		var plan := _forced(_save("crypt", 6), RESULT.UPHEAVAL, seed_value)
		var before := plan.affixes_before
		var after := plan.affixes_after
		var index := plan.changed_index
		assert_true(index == 0 or index == 1, str(index))
		seen_indices[index] = true
		var other := 1 - index
		assert_eq(after.affixes.size(), 2)
		assert_eq(after.affixes[other].to_dict(), before.affixes[other].to_dict(), "der andere")
		assert_eq(after.affixes[index].tier, before.affixes[index].tier, "Tier wie bisher")
		assert_ne(after.affixes[index].affix_id, after.affixes[other].affix_id)
		assert_ne(after.affixes[index].affix_id, &"life", "nie gleich dem Grundwert")
		assert_eq(GearAffixCheck.find_problem(after, content.gear_affixes), "")

	assert_eq(seen_indices.keys().size(), 2, "beide Affixe können es treffen")


func test_nothing_only_corrupts() -> void:
	var plan := _forced(_save(), RESULT.NOTHING, 2)

	assert_eq(plan.affixes_after.to_dict()["affixes"], plan.affixes_before.to_dict()["affixes"])
	assert_eq(plan.affixes_after.to_dict()["base"], plan.affixes_before.to_dict()["base"])
	assert_eq(plan.changed_index, -1)


func test_decay_removes_one_affix_and_keeps_the_other() -> void:
	var seen := {}
	for seed_value in 40:
		var plan := _forced(_save(), RESULT.DECAY, seed_value)
		var after := plan.affixes_after
		assert_eq(after.affixes.size(), 1)
		var lost := plan.affixes_before.affixes[plan.changed_index]
		assert_false(_ids(after).has(lost.affix_id))
		seen[lost.affix_id] = true

	assert_eq(seen.keys().size(), 2, "beide können verschwinden")


func test_the_five_outcomes_follow_their_weights_over_10000_rolls() -> void:
	var save := _save()
	var rng := _rng(99)
	var counts := {}
	for attempt in 10000:
		var plan := (
			ItemCorruption.plan_corrupt(
				save.holdings, save.meta_progression.gear, PIECE, content, rng
			)
			as ItemCorruptionPlan
		)
		counts[plan.result] = counts.get(plan.result, 0) + 1

	var expected := {
		RESULT.THIRD_AFFIX: 0.25,
		RESULT.OVERLOAD: 0.20,
		RESULT.UPHEAVAL: 0.15,
		RESULT.NOTHING: 0.30,
		RESULT.DECAY: 0.10,
	}
	for result: ItemCorruption.Result in expected:
		assert_almost_eq(counts.get(result, 0) / 10000.0, expected[result], 0.015, str(result))


func test_without_black_ember_nothing_is_rolled() -> void:
	var save := _save("crypt", 6, {} as Dictionary[String, int])
	var rng := _rng(4)
	var twin := _rng(4)

	var outcome := ItemCorruption.plan_corrupt(
		save.holdings, save.meta_progression.gear, PIECE, content, rng
	)

	assert_eq(outcome.code, ErrorCodes.ITEM_CORRUPT_NO_CURRENCY)
	assert_eq(outcome.message, "Zum Verderben fehlt: 1 × Schwarzglut.")
	assert_eq(rng.randf(), twin.randf(), "kein Wurf")


func test_a_corrupted_piece_cannot_be_corrupted_again() -> void:
	var save := _save("crypt", 6, {"black_ember": 3} as Dictionary[String, int], true)

	assert_eq(_plan(save, 1).code, ErrorCodes.ITEM_ALREADY_CORRUPTED)


func test_only_pieces_with_rolled_values_can_be_corrupted() -> void:
	var save := _save()

	var outcome := ItemCorruption.check_corrupt(
		save.holdings, save.meta_progression.gear, "nope", content
	)

	assert_eq(outcome.code, ErrorCodes.REFORGE_NOT_REFORGEABLE)


func test_a_corrupted_piece_is_locked_for_reroll_and_quality_but_takes_sockets() -> void:
	var materials: Dictionary[String, int] = {
		"essence_small": 2, "ingot_copper": 4, "bone_dust": 3, "spirit_essence": 2
	}
	var save := _save("crypt", 6, materials, true)
	var gear := save.meta_progression.gear

	var reroll := ItemReforge.check_reroll(save.holdings, gear, PIECE, "essence_small", content)
	var quality := ItemReforge.check_reroll_quality(save.holdings, gear, PIECE, content)
	var socket := ItemReforge.plan_add_socket(save.holdings, gear, PIECE, content) as ReforgePlan

	assert_eq(reroll.code, ErrorCodes.REFORGE_ITEM_CORRUPTED)
	assert_eq(quality.code, ErrorCodes.REFORGE_ITEM_CORRUPTED)
	assert_true(socket.is_ok)
	assert_true(socket.affixes_after.is_corrupted, "der Sockel nimmt die Verderbnis nicht weg")
	assert_eq(socket.affixes_after.socket_count, 2)
	assert_eq(
		socket.affixes_after.to_dict()["affixes"], gear.get_affixes(PIECE).to_dict()["affixes"]
	)


func test_apply_stores_the_corrupted_piece() -> void:
	var save := _save()
	var plan := _forced(save, RESULT.DECAY, 7)

	var applied := ItemReforge.apply(save, plan)

	var stored := applied.meta_progression.gear.get_affixes(PIECE)
	assert_true(stored.is_corrupted)
	assert_eq(stored.affixes.size(), 1)
	assert_eq(applied.holdings.count_of("black_ember"), 0)
	assert_eq(save.holdings.count_of("black_ember"), 1, "der alte Stand bleibt")


func test_a_corrupted_piece_can_still_be_salvaged() -> void:
	var save := ItemReforge.apply(_save(), _forced(_save(), RESULT.NOTHING, 1))

	var salvage := ItemSalvage.plan_salvage(
		CraftingState.create(save.holdings, save.account_stats),
		[PIECE] as Array[String],
		content,
		save.meta_progression.staff_runes,
		save.meta_progression.gear
	)

	assert_true(salvage.is_ok, salvage.message)
