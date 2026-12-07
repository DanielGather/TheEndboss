extends GutTest

# Item-Umbau Teil 3, Etappe 2 (PRD Boss-Ressourcen und Unikate 4.1): Nachglühen (Höllenfunke) und
# Festhalten (Frostsiegel). Echter Inhalt, feste Seeds. Erwartet von Hand aus dem PRD: Nachglühen
# kostet 1 Höllenfunken und würfelt nur die Würfe aller Plätze neu, Affixe und Tiers bleiben;
# Festhalten kostet 1 Frostsiegel, 1 Essenz und 2 Barren der Herkunft (Krypta Kupfer), der
# festgehaltene Affix bleibt samt Tier und Wurf, der andere ist neu, im Fenster der Essenz,
# höchstens so gut wie die Herkunfts-Grenze (Krypta T4).

const PIECE: String = "piece-1"

var content: GameContent


func before_all() -> void:
	content = SaveFixture.load_content()


## Ein Krypta-Helm im Lager: Grundwert Leben T6 (Wurf 0,3), Lebensregeneration T5 (Wurf 0,1),
## Feuerschaden T6 (Wurf 0,9), ein Sockel.
func _piece(origin_id: String = "crypt", corrupted: bool = false) -> ItemAffixes:
	var piece := SaveFixture.rolled_piece(
		&"life",
		6,
		0.3,
		[SaveFixture.rolled(&"life_regen", 5, 0.1), SaveFixture.rolled(&"fire_damage", 6, 0.9)],
		1,
		origin_id
	)
	return piece.with_corruption() if corrupted else piece


func _save(
	piece: ItemAffixes = _piece(), materials: Dictionary[String, int] = _plenty()
) -> SaveData:
	var save := SaveFixture.with_materials(SaveData.create_new(content), materials, content)
	return SaveFixture.with_gear_piece(save, PIECE, "gear_head", piece, false, content)


static func _plenty() -> Dictionary[String, int]:
	return {
		"hell_spark": 2,
		"frost_seal": 2,
		"essence_large": 2,
		"ingot_copper": 5,
	}


func _rng(seed_value: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng


func _afterglow(save: SaveData, seed_value: int) -> Outcome:
	return BossReforge.plan_afterglow(
		save.holdings, save.meta_progression.gear, PIECE, content, _rng(seed_value)
	)


func _hold(
	save: SaveData, held_index: int, seed_value: int, essence: String = "essence_large"
) -> Outcome:
	return BossReforge.plan_hold(
		save.holdings,
		save.meta_progression.gear,
		PIECE,
		essence,
		held_index,
		content,
		_rng(seed_value)
	)


func test_afterglow_keeps_affixes_and_tiers_and_rolls_every_place_anew() -> void:
	var save := _save()

	var plan := _afterglow(save, 7) as ReforgePlan

	assert_not_null(plan)
	var after := plan.affixes_after
	# Die Würfe in der Reihenfolge Grundwert, erster, zweiter Affix: drei Würfe mit Seed 7.
	var mirror := _rng(7)
	var expected_t: Array[float] = [mirror.randf(), mirror.randf(), mirror.randf()]
	var expected := [["life", 6], ["life_regen", 5], ["fire_damage", 6]]
	var places := after.get_all()
	for index in places.size():
		assert_eq(String(places[index].affix_id), expected[index][0])
		assert_eq(places[index].tier, expected[index][1])
		assert_almost_eq(places[index].roll_t, expected_t[index], 0.000001)
	assert_eq(after.socket_count, 1)
	assert_eq(after.origin_id, "crypt")
	assert_eq(plan.holdings_after.count_of("hell_spark"), 1, "1 Höllenfunke verbraucht")
	assert_eq(plan.holdings_after.count_of("ingot_copper"), 5, "sonst nichts")


func test_afterglow_leaves_count_affixes_alone() -> void:
	# Stückzahl-Affixe haben keinen Tier und keinen Wurf (PRD 4.1).
	var gloves := SaveFixture.rolled_piece(
		&"attack_damage",
		3,
		0.5,
		[SaveFixture.rolled(&"extra_pierce", 0, 0.0), SaveFixture.rolled(&"crit_damage", 3, 0.2)],
		0,
		"warlock"
	)
	var save := SaveFixture.with_materials(SaveData.create_new(content), _plenty(), content)
	save = SaveFixture.with_gear_piece(save, PIECE, "gear_hands", gloves, false, content)

	var after := (_afterglow(save, 3) as ReforgePlan).affixes_after

	assert_eq(after.affixes[0].to_dict(), {"affix": "extra_pierce", "tier": 0, "t": 0.0})
	assert_eq(after.affixes[1].tier, 3)
	assert_ne(after.affixes[1].roll_t, 0.2)


func test_afterglow_round_trips_through_the_save() -> void:
	var plan := _afterglow(_save(), 9) as ReforgePlan

	assert_not_null(ItemAffixes.from_dict(plan.affixes_after.to_dict()))


func test_afterglow_refuses_with_error_codes() -> void:
	var cases := {
		ErrorCodes.REFORGE_NOT_REFORGEABLE: _save(_piece("test")),
		ErrorCodes.REFORGE_ITEM_CORRUPTED: _save(_piece("crypt", true)),
		ErrorCodes.REFORGE_NO_MATERIAL: _save(_piece(), {"ingot_copper": 5}),
	}
	for code: String in cases:
		var save: SaveData = cases[code]
		var check := BossReforge.check_afterglow(
			save.holdings, save.meta_progression.gear, PIECE, content
		)
		var plan := _afterglow(save, 1)

		assert_eq(check.code, code)
		assert_eq(plan.code, code)
	var missing := _afterglow(_save(_piece(), {"ingot_copper": 5}), 1)
	assert_eq(missing.message, "Es fehlt: 1 × Höllenfunke.")


func test_hold_keeps_the_held_affix_and_draws_the_other_anew() -> void:
	var save := _save()

	for seed_value in 100:
		for held_index in 2:
			var plan := _hold(save, held_index, seed_value) as ReforgePlan
			assert_not_null(plan)
			var before := _piece()
			var after := plan.affixes_after
			assert_eq(after.affixes.size(), 2)
			assert_eq(
				after.affixes[held_index].to_dict(),
				before.affixes[held_index].to_dict(),
				"festgehalten samt Tier und Wurf"
			)
			var new_affix := after.affixes[1 - held_index]
			assert_ne(new_affix.affix_id, &"life", "nie der Grundwert")
			assert_ne(new_affix.affix_id, before.affixes[held_index].affix_id, "nie doppelt")
			# Große Essenz T5–T4, Krypta-Grenze T4.
			assert_between(new_affix.tier, 4, 5)
			assert_eq(after.base_value.to_dict(), before.base_value.to_dict())
			assert_not_null(ItemAffixes.from_dict(after.to_dict()))


func test_hold_pays_seal_essence_and_ingots() -> void:
	var plan := _hold(_save(), 0, 4) as ReforgePlan

	assert_eq(plan.holdings_after.count_of("frost_seal"), 1)
	assert_eq(plan.holdings_after.count_of("essence_large"), 1)
	assert_eq(plan.holdings_after.count_of("ingot_copper"), 3)
	assert_eq(
		BossReforge.get_hold_cost(_save().meta_progression.gear, PIECE, "essence_large", content),
		{"essence_large": 1, "ingot_copper": 2, "frost_seal": 1} as Dictionary[String, int]
	)


func test_hold_caps_the_new_affix_at_the_origin() -> void:
	# Glorreiche Essenz (T2–T1) auf einem Krypta-Stück: T4.
	var save := _save(_piece(), {"frost_seal": 1, "essence_glorious": 1, "ingot_copper": 2})

	var plan := _hold(save, 1, 2, "essence_glorious") as ReforgePlan

	assert_eq(plan.affixes_after.affixes[0].tier, 4)


func test_hold_refuses_with_error_codes() -> void:
	var cases := [
		[ErrorCodes.REFORGE_NOT_REFORGEABLE, _save(_piece("test")), 0, "essence_large"],
		[ErrorCodes.REFORGE_ITEM_CORRUPTED, _save(_piece("crypt", true)), 0, "essence_large"],
		[ErrorCodes.REFORGE_INVALID_PLACE, _save(), 2, "essence_large"],
		[ErrorCodes.REFORGE_INVALID_PLACE, _save(), -1, "essence_large"],
		[ErrorCodes.REFORGE_NO_ESSENCE, _save(), 0, "essence_small"],
		[
			ErrorCodes.REFORGE_NO_MATERIAL,
			_save(_piece(), {"essence_large": 1, "ingot_copper": 2}),
			0,
			"essence_large"
		],
		[
			ErrorCodes.REFORGE_NO_MATERIAL,
			_save(_piece(), {"frost_seal": 1, "essence_large": 1, "ingot_copper": 1}),
			0,
			"essence_large"
		],
	]
	for case: Array in cases:
		var save: SaveData = case[1]
		var check := BossReforge.check_hold(
			save.holdings, save.meta_progression.gear, PIECE, case[3], case[2], content
		)

		assert_eq(check.code, case[0], str(case))
		assert_eq(_hold(save, case[2], 1, case[3]).code, case[0], str(case))
	var no_seal := _save(_piece(), {"essence_large": 1, "ingot_copper": 2})
	assert_eq(_hold(no_seal, 0, 1).message, "Es fehlt: 1 × Frostsiegel.")


func test_apply_takes_the_plan_into_the_save() -> void:
	var save := _save()
	var plan := _afterglow(save, 5) as ReforgePlan

	var applied := ItemReforge.apply(save, plan)

	assert_eq(
		applied.meta_progression.gear.get_affixes(PIECE).to_dict(), plan.affixes_after.to_dict()
	)
	assert_eq(applied.holdings.count_of("hell_spark"), 1)
