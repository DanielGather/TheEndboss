extends GutTest

# Item-Umbau Teil 2, Etappe 2 (PRD Item-Umschmieden 4): Neu würfeln mit Essenz und Barren. Echter
# Inhalt, feste Seeds. Erwartet von Hand aus dem PRD: Fenster Klein T6, Mittel T6–T5, Groß T5–T4,
# Prächtig T4–T3, Überragend T3–T2, Glorreich T2–T1, das bessere Tier halb so oft (2 : 1);
# Herkunfts-Grenze Krypta T4, Warlock T3, Friedhof und Deathknight T1; Kosten 1 Essenz und
# 2 Kupferbarren (Krypta, Warlock) oder 2 Eisenbarren (Friedhof, Deathknight). Grundwert, Sockel und
# Herkunft bleiben.

const PIECE: String = "piece-1"
const ESSENCES: Array[String] = [
	"essence_small",
	"essence_medium",
	"essence_large",
	"essence_splendid",
	"essence_superior",
	"essence_glorious",
]

var content: GameContent


func before_all() -> void:
	content = SaveFixture.load_content()


## Ein Stück dieser Herkunft im Lager: Grundwert Leben T6 (Wurf 0,3), ein Affix Lebensregeneration
## T6, zwei Sockel; dazu je Essenz 5 und je 10 Kupfer- und Eisenbarren.
func _save(
	origin_id: String, item_id: String = "gear_head", materials: Dictionary[String, int] = _plenty()
) -> SaveData:
	var piece := SaveFixture.rolled_piece(
		&"life", 6, 0.3, [SaveFixture.rolled(&"life_regen", 6, 0.0)], 2, origin_id
	)
	var save := SaveFixture.with_materials(SaveData.create_new(content), materials, content)
	return SaveFixture.with_gear_piece(save, PIECE, item_id, piece, false, content)


static func _plenty() -> Dictionary[String, int]:
	var materials: Dictionary[String, int] = {"ingot_copper": 10, "ingot_iron": 10}
	for essence_id in ESSENCES:
		materials[essence_id] = 5
	return materials


func _rng(seed_value: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng


func _plan(save: SaveData, essence_id: String, seed_value: int) -> Outcome:
	return ItemReforge.plan_reroll(
		save.holdings, save.meta_progression.gear, PIECE, essence_id, content, _rng(seed_value)
	)


func _check(save: SaveData, essence_id: String) -> Outcome:
	return ItemReforge.check_reroll(
		save.holdings, save.meta_progression.gear, PIECE, essence_id, content
	)


## Die Tiers der neuen Affixe über viele Seeds: Tier → Anzahl.
func _tier_counts(save: SaveData, essence_id: String, rolls: int) -> Dictionary:
	var counts := {}
	for seed_value in rolls:
		var plan := _plan(save, essence_id, seed_value) as ReforgePlan
		for rolled in plan.affixes_after.affixes:
			if rolled.tier != RolledAffix.NO_TIER:
				counts[rolled.tier] = counts.get(rolled.tier, 0) + 1
	return counts


func test_a_reroll_draws_two_new_affixes_and_keeps_base_sockets_and_origin() -> void:
	var save := _save("crypt")
	var pool := content.gear_affixes.get_pool(GridEquipmentItemDef.EquipmentSlot.HEAD)
	var pool_ids: Array[StringName] = []
	for entry in pool.affixes:
		pool_ids.append(entry.affix_id)

	for seed_value in 200:
		var outcome := _plan(save, "essence_large", seed_value)

		assert_true(outcome.is_ok, outcome.message)
		var after := (outcome as ReforgePlan).affixes_after
		assert_eq(after.base_value.to_dict(), {"affix": "life", "tier": 6, "t": 0.3})
		assert_eq(after.socket_count, 2)
		assert_eq(after.origin_id, "crypt")
		assert_eq(after.affixes.size(), 2)
		assert_ne(after.affixes[0].affix_id, after.affixes[1].affix_id, "nie doppelt")
		for rolled in after.affixes:
			assert_ne(rolled.affix_id, &"life", "nie der Grundwert")
			assert_has(pool_ids, rolled.affix_id)


func test_the_plan_keeps_the_old_affixes_for_the_window() -> void:
	var save := _save("crypt")

	var plan := _plan(save, "essence_small", 1) as ReforgePlan

	assert_eq(plan.instance_id, PIECE)
	assert_eq(
		plan.affixes_before.to_dict(), save.meta_progression.gear.get_affixes(PIECE).to_dict()
	)
	assert_false(plan.changes_quality)


func test_the_same_seed_gives_the_same_reroll() -> void:
	var save := _save("graveyard")

	var first := (_plan(save, "essence_glorious", 5) as ReforgePlan).affixes_after
	var second := (_plan(save, "essence_glorious", 5) as ReforgePlan).affixes_after

	assert_eq(first.to_dict(), second.to_dict())


func test_each_essence_rolls_in_its_window_on_a_graveyard_piece() -> void:
	# Friedhof: Grenze T1, das Fenster der Essenz gilt ganz.
	var expected := {
		"essence_small": [6, 6],
		"essence_medium": [5, 6],
		"essence_large": [4, 5],
		"essence_splendid": [3, 4],
		"essence_superior": [2, 3],
		"essence_glorious": [1, 2],
	}
	var save := _save("graveyard")
	for essence_id: String in expected:
		for tier: int in _tier_counts(save, essence_id, 150):
			assert_between(tier, expected[essence_id][0], expected[essence_id][1], essence_id)


func test_the_better_tier_comes_half_as_often() -> void:
	var counts := _tier_counts(_save("graveyard"), "essence_glorious", 4000)
	var total := float(counts.get(1, 0) + counts.get(2, 0))

	assert_between(counts.get(1, 0) / total, 0.30, 0.37, "T1 ein Drittel (2 : 1)")


func test_a_crypt_piece_never_rolls_better_than_tier_4() -> void:
	var save := _save("crypt")
	for essence_id: String in ["essence_splendid", "essence_superior", "essence_glorious"]:
		assert_eq(_tier_counts(save, essence_id, 200).keys(), [4], essence_id + ": immer T4")
	var large := _tier_counts(save, "essence_large", 300)
	assert_eq(large.keys().size(), 2, "Groß bleibt T5–T4")
	assert_true(large.has(4) and large.has(5))


func test_a_warlock_piece_never_rolls_better_than_tier_3() -> void:
	var save := _save("warlock", "warlock_gloves")

	assert_eq(_tier_counts(save, "essence_glorious", 200).keys(), [3])
	assert_eq(_tier_counts(save, "essence_superior", 200).keys(), [3])


func test_the_options_show_the_window_after_the_origin_cap() -> void:
	var save := _save("crypt")

	var options := ItemReforge.list_essence_options(
		save.holdings, save.meta_progression.gear, PIECE, content
	)

	var windows: Array[Vector2i] = []
	var capped: Array[bool] = []
	for option in options:
		windows.append(
			Vector2i(option.effective_window.best_tier, option.effective_window.worst_tier)
		)
		capped.append(option.is_capped())
		assert_eq(option.owned_count, 5, option.essence_item_id)
	assert_eq(
		windows,
		(
			[
				Vector2i(6, 6),
				Vector2i(5, 6),
				Vector2i(4, 5),
				Vector2i(4, 4),
				Vector2i(4, 4),
				Vector2i(4, 4),
			]
			as Array[Vector2i]
		)
	)
	assert_eq(capped, [false, false, false, true, true, true] as Array[bool])


func test_the_tier_chances_of_an_option_follow_the_weights_and_the_cap() -> void:
	# Etappe 4: Die Werkbank zeigt die Chancen je Tier vor dem Wurf. Mittel T6–T5 im Verhältnis
	# 2 : 1; Prächtig T4–T3 auf einem Krypta-Stück landet ganz auf T4 (Grenze), Groß T5–T4 bleibt.
	var options := ItemReforge.list_essence_options(
		_save("crypt").holdings, _save("crypt").meta_progression.gear, PIECE, content
	)
	var factor := content.reforge_config.better_tier_weight_factor

	var medium := options[1].get_tier_chances(factor)
	var large := options[2].get_tier_chances(factor)
	var splendid := options[3].get_tier_chances(factor)

	assert_eq(medium.keys(), [6, 5])
	assert_almost_eq(medium[6], 2.0 / 3.0, 0.0001)
	assert_almost_eq(medium[5], 1.0 / 3.0, 0.0001)
	assert_eq(large.keys(), [5, 4])
	assert_eq(splendid.keys(), [4])
	assert_almost_eq(splendid[4], 1.0, 0.0001)


func test_the_origin_cap_comes_from_the_source_of_the_origin() -> void:
	var caps := {"crypt": 4, "warlock": 3, "graveyard": 1, "deathknight": 1}
	for origin_id: String in caps:
		var piece := SaveFixture.rolled_piece(&"life", 6, 0.0, [], 0, origin_id)
		assert_eq(ItemReforge.get_origin_cap(piece, content), caps[origin_id], origin_id)


# Stückzahl-Affixe (PRD 4.2): nur, wenn die Herkunft sie fallen lässt, +1 Geschoss nur mit einer
# Überragenden oder Glorreichen Essenz. Die Krypta lässt keine fallen, der Warlock kein Geschoss.
# Stückzahl-Affixe trägt nur der Pool der Handschuhe.


func _count_affix_ids(save: SaveData, essence_id: String, rolls: int) -> Dictionary:
	var seen := {}
	for seed_value in rolls:
		var plan := _plan(save, essence_id, seed_value) as ReforgePlan
		for rolled in plan.affixes_after.affixes:
			if content.gear_affixes.get_affix(rolled.affix_id) is CountGearAffixDef:
				seen[rolled.affix_id] = true
	return seen


func test_count_affixes_follow_origin_and_essence() -> void:
	var graveyard := _save("graveyard", "gear_hands")
	assert_true(_count_affix_ids(graveyard, "essence_glorious", 600).has(&"extra_projectile"))
	assert_true(_count_affix_ids(graveyard, "essence_superior", 600).has(&"extra_projectile"))
	var splendid := _count_affix_ids(graveyard, "essence_splendid", 600)
	assert_false(splendid.has(&"extra_projectile"), "Prächtig: kein Geschoss")
	assert_true(splendid.has(&"extra_pierce") or splendid.has(&"extra_chain_jump"))
	assert_eq(
		_count_affix_ids(_save("crypt", "gear_hands"), "essence_glorious", 600).size(),
		0,
		"Krypta: keiner"
	)
	var warlock := _count_affix_ids(_save("warlock", "warlock_gloves"), "essence_glorious", 600)
	assert_false(warlock.has(&"extra_projectile"), "Warlock: kein Geschoss")
	assert_true(warlock.has(&"extra_pierce") or warlock.has(&"extra_chain_jump"))


# Kosten (PRD 4.3)


func test_a_reroll_costs_one_essence_and_two_ingots_of_the_origin() -> void:
	var ingots := {
		"crypt": "ingot_copper",
		"warlock": "ingot_copper",
		"graveyard": "ingot_iron",
		"deathknight": "ingot_iron",
	}
	for origin_id: String in ingots:
		var save := _save(origin_id)
		var cost := ItemReforge.get_reroll_cost(
			save.meta_progression.gear, PIECE, "essence_medium", content
		)
		assert_eq(
			cost, {"essence_medium": 1, ingots[origin_id]: 2} as Dictionary[String, int], origin_id
		)

		var plan := _plan(save, "essence_medium", 1) as ReforgePlan

		assert_eq(plan.holdings_after.count_of("essence_medium"), 4, origin_id)
		assert_eq(plan.holdings_after.count_of(ingots[origin_id]), 8, origin_id)
		assert_eq(plan.holdings_after.count_of("essence_small"), 5, "andere Essenzen bleiben")
		assert_true(plan.holdings_after.has_instance(PIECE), "das Stück bleibt im Lager")


func test_apply_puts_the_new_affixes_and_the_paid_holdings_into_the_save() -> void:
	var save := _save("crypt")
	var plan := _plan(save, "essence_large", 3) as ReforgePlan

	var applied := ItemReforge.apply(save, plan)

	assert_eq(
		applied.meta_progression.gear.get_affixes(PIECE).to_dict(), plan.affixes_after.to_dict()
	)
	assert_same(applied.holdings, plan.holdings_after)
	assert_eq(applied.item_qualities, save.item_qualities, "die Qualität bleibt")
	assert_eq(save.meta_progression.gear.get_affixes(PIECE).affixes.size(), 1, "alter Stand bleibt")


# Fehlercodes (PRD 7)


func test_a_staff_or_an_unknown_piece_is_not_reforgeable() -> void:
	var save := SaveFixture.with_materials(SaveData.create_new(content), _plenty(), content)
	var staff_save := SaveFixture.with_staff(save, content)
	var staff_id := ""
	for grid_entry in staff_save.get_all_grid_entries():
		if content.get_item(grid_entry.item_id) is StaffItemDef:
			staff_id = grid_entry.instance_id
	assert_ne(staff_id, "")

	for instance_id: String in [staff_id, "nope"]:
		var outcome := ItemReforge.check_reroll(
			staff_save.holdings,
			staff_save.meta_progression.gear,
			instance_id,
			"essence_small",
			content
		)
		assert_eq(outcome.code, ErrorCodes.REFORGE_NOT_REFORGEABLE, instance_id)


func test_a_piece_of_an_unknown_origin_is_not_reforgeable() -> void:
	assert_eq(_check(_save("test"), "essence_small").code, ErrorCodes.REFORGE_NOT_REFORGEABLE)


func test_no_essence_owned_or_no_essence_at_all_is_refused() -> void:
	var materials: Dictionary[String, int] = {"ingot_copper": 10}
	var save := _save("crypt", "gear_head", materials)

	assert_eq(_check(save, "essence_small").code, ErrorCodes.REFORGE_NO_ESSENCE)
	assert_eq(_check(_save("crypt"), "ingot_copper").code, ErrorCodes.REFORGE_NO_ESSENCE)


func test_too_few_ingots_are_refused_and_nothing_is_rolled() -> void:
	var materials: Dictionary[String, int] = {"essence_small": 1, "ingot_copper": 1}
	var save := _save("crypt", "gear_head", materials)
	var rng := _rng(9)
	var twin := _rng(9)

	var outcome := ItemReforge.plan_reroll(
		save.holdings, save.meta_progression.gear, PIECE, "essence_small", content, rng
	)

	assert_eq(outcome.code, ErrorCodes.REFORGE_NO_MATERIAL)
	assert_string_contains(outcome.message, "Kupferbarren")
	assert_eq(rng.randf(), twin.randf(), "kein Wurf verbraucht")


func test_iron_is_missing_for_a_graveyard_piece_with_only_copper() -> void:
	var materials: Dictionary[String, int] = {"essence_small": 1, "ingot_copper": 10}

	assert_eq(
		_check(_save("graveyard", "gear_head", materials), "essence_small").code,
		ErrorCodes.REFORGE_NO_MATERIAL
	)
