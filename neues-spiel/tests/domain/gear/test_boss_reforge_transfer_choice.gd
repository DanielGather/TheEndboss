extends GutTest

# Item-Umbau Teil 3, Etappe 3 (PRD Boss-Ressourcen und Unikate 4.1): Übertragen (Gebundene
# Seele) und Auswählen (Verbotene Seite). Echter Inhalt, feste Seeds. Erwartet von Hand aus dem
# PRD und der Config: Herkunfts-Grenze Krypta T4, Warlock T3, Friedhof und Deathknight T1; der
# Pool des Helms hat die Affixe Flächenwirkung, Zustandsstärke, Feuer-, Frost-, Blitz-,
# Flächenschaden, Abklingzeit und Lebensregeneration; Stückzahl-Affixe gibt nur der Pool der
# Handschuhe, der Warlock lässt Durchschlag und Kettensprung fallen, der Deathknight dazu +1
# Geschoss, die Krypta keinen.

const TARGET: String = "target-1"
const SOURCE: String = "source-1"

var content: GameContent


func before_all() -> void:
	content = SaveFixture.load_content()


## Der Krypta-Helm: Grundwert Leben T6, Lebensregeneration T5 (0,1), Feuerschaden T6 (0,9).
static func _crypt_helm(origin_id: String = "crypt") -> ItemAffixes:
	return SaveFixture.rolled_piece(
		&"life",
		6,
		0.3,
		[SaveFixture.rolled(&"life_regen", 5, 0.1), SaveFixture.rolled(&"fire_damage", 6, 0.9)],
		1,
		origin_id
	)


## Der Deathknight-Helm: Grundwert Barriere T1, Frostschaden T1 (0,7), Flächenschaden T2 (0,4).
static func _knight_helm() -> ItemAffixes:
	return SaveFixture.rolled_piece(
		&"barrier",
		1,
		0.5,
		[SaveFixture.rolled(&"frost_damage", 1, 0.7), SaveFixture.rolled(&"area_damage", 2, 0.4)],
		1,
		"deathknight"
	)


func _save(
	target: ItemAffixes,
	source: ItemAffixes,
	source_item: String = "gear_head",
	target_item: String = "gear_head",
	materials: Dictionary[String, int] = {"bound_soul": 1, "forbidden_page": 1}
) -> SaveData:
	var save := SaveFixture.with_materials(SaveData.create_new(content), materials, content)
	save = SaveFixture.with_gear_piece(save, TARGET, target_item, target, false, content)
	if source != null:
		save = SaveFixture.with_gear_piece(save, SOURCE, source_item, source, false, content)
	return save


func _transfer(save: SaveData, source_index: int, target_index: int) -> Outcome:
	return BossReforge.plan_transfer(
		save.holdings,
		save.meta_progression.gear,
		save.meta_progression.relics,
		TARGET,
		SOURCE,
		source_index,
		target_index,
		content
	)


func _rng(seed_value: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng


func _offer(save: SaveData, place_index: int, seed_value: int = 1) -> Outcome:
	return BossReforge.plan_choice_offer(
		save.holdings, save.meta_progression.gear, TARGET, place_index, content, _rng(seed_value)
	)


# --- Übertragen ---


func test_a_transferred_affix_keeps_tier_and_roll_up_to_the_origin_cap() -> void:
	var save := _save(_crypt_helm(), _knight_helm())

	var plan := _transfer(save, 0, 1) as ReforgePlan

	assert_not_null(plan)
	var after := plan.affixes_after
	assert_eq(after.affixes[0].to_dict(), {"affix": "life_regen", "tier": 5, "t": 0.1})
	# Frostschaden T1 auf einem Krypta-Stück wird T4, der Wurf bleibt.
	assert_eq(after.affixes[1].affix_id, &"frost_damage")
	assert_eq(after.affixes[1].tier, 4)
	assert_almost_eq(after.affixes[1].roll_t, 0.7, 0.0001)
	assert_eq(after.base_value.to_dict(), _crypt_helm().base_value.to_dict())
	assert_not_null(ItemAffixes.from_dict(after.to_dict()))


func test_the_preview_shows_the_capped_affix_before_the_transfer() -> void:
	var save := _save(_crypt_helm(), _knight_helm())

	var preview := BossReforge.get_transferred_affix(
		save.meta_progression.gear, TARGET, SOURCE, 1, content
	)

	assert_eq(preview.to_dict(), {"affix": "area_damage", "tier": 4, "t": 0.4})


func test_without_a_cap_tier_and_roll_stay() -> void:
	var save := _save(_crypt_helm("graveyard"), _knight_helm())

	var plan := _transfer(save, 1, 0) as ReforgePlan

	assert_eq(
		plan.affixes_after.affixes[0].to_dict(), {"affix": "area_damage", "tier": 2, "t": 0.4}
	)


func test_the_source_crumbles_and_the_soul_is_used() -> void:
	var save := _save(_crypt_helm(), _knight_helm())
	var qualities: Dictionary[String, int] = {SOURCE: ItemQuality.Tier.GOOD}
	save = save.with_quality_data(qualities, {} as Dictionary[String, String])

	var plan := _transfer(save, 0, 0) as ReforgePlan
	var applied := ItemReforge.apply(save, plan)

	assert_eq(plan.removed_instance_id, SOURCE)
	assert_null(applied.holdings.find_entry(SOURCE), "die Quelle ist weg")
	assert_null(applied.meta_progression.gear.get_affixes(SOURCE))
	assert_false(applied.item_qualities.has(SOURCE))
	assert_not_null(applied.holdings.find_entry(TARGET))
	assert_eq(applied.holdings.count_of("bound_soul"), 0)
	assert_eq(applied.holdings.count_of("ingot_copper"), 0, "keine Barren zurück")
	assert_eq(applied.holdings.count_of("essence_small"), 0, "keine Essenz zurück")


func test_the_same_affix_may_replace_itself() -> void:
	# Lebensregeneration T2 ersetzt Lebensregeneration T5 auf demselben Platz.
	var source := SaveFixture.rolled_piece(
		&"barrier", 1, 0.5, [SaveFixture.rolled(&"life_regen", 2, 0.6)], 0, "graveyard"
	)
	var save := _save(_crypt_helm("graveyard"), source)

	var plan := _transfer(save, 0, 0) as ReforgePlan

	assert_eq(plan.affixes_after.affixes[0].to_dict(), {"affix": "life_regen", "tier": 2, "t": 0.6})


func test_count_affixes_move_without_tier_where_the_origin_drops_them() -> void:
	var source := SaveFixture.rolled_piece(
		&"attack_damage",
		1,
		0.5,
		[SaveFixture.rolled(&"extra_projectile", 0, 0.0)],
		0,
		"deathknight"
	)
	var target := SaveFixture.rolled_piece(
		&"crit_chance", 1, 0.5, [SaveFixture.rolled(&"crit_damage", 1, 0.2)], 0, "deathknight"
	)
	var save := _save(target, source, "gear_hands", "gear_hands")

	var plan := _transfer(save, 0, 0) as ReforgePlan

	assert_eq(
		plan.affixes_after.affixes[0].to_dict(), {"affix": "extra_projectile", "tier": 0, "t": 0.0}
	)


func test_forbidden_transfers_have_their_codes() -> void:
	var projectile_gloves := SaveFixture.rolled_piece(
		&"attack_damage",
		1,
		0.5,
		[SaveFixture.rolled(&"extra_projectile", 0, 0.0)],
		0,
		"deathknight"
	)
	var warlock_gloves := SaveFixture.rolled_piece(
		&"crit_chance", 3, 0.5, [SaveFixture.rolled(&"crit_damage", 3, 0.2)], 0, "warlock"
	)
	var life_source := SaveFixture.rolled_piece(
		&"barrier", 1, 0.5, [SaveFixture.rolled(&"life", 1, 0.6)], 0, "deathknight"
	)
	var regen_source := SaveFixture.rolled_piece(
		&"barrier", 1, 0.5, [SaveFixture.rolled(&"life_regen", 1, 0.6)], 0, "deathknight"
	)
	var socketed := _save(_crypt_helm(), _knight_helm())
	var minted: Array[MintedRelic] = [MintedRelic.create("glutsplitter", PackedFloat32Array([0.4]))]
	socketed = socketed.with_meta_progression(
		socketed.meta_progression.with_relics(
			socketed.meta_progression.relics.with_sockets(SOURCE, minted)
		)
	)
	var cases := [
		[ErrorCodes.REFORGE_NOT_REFORGEABLE, _save(_crypt_helm("test"), _knight_helm()), 0, 0],
		[
			ErrorCodes.REFORGE_ITEM_CORRUPTED,
			_save(_crypt_helm().with_corruption(), _knight_helm()),
			0,
			0
		],
		[
			ErrorCodes.REFORGE_ITEM_CORRUPTED,
			_save(_crypt_helm(), _knight_helm().with_corruption()),
			0,
			0
		],
		[ErrorCodes.REFORGE_NOT_REFORGEABLE, _save(_crypt_helm(), null), 0, 0],
		[
			ErrorCodes.REFORGE_TRANSFER_WRONG_TYPE,
			_save(_crypt_helm(), _knight_helm(), "gear_hands"),
			0,
			0
		],
		[ErrorCodes.REFORGE_TRANSFER_SOURCE_HAS_RELICS, socketed, 0, 0],
		[ErrorCodes.REFORGE_INVALID_PLACE, _save(_crypt_helm(), _knight_helm()), 2, 0],
		[ErrorCodes.REFORGE_INVALID_PLACE, _save(_crypt_helm(), _knight_helm()), 0, 2],
		[ErrorCodes.REFORGE_TRANSFER_AFFIX_TAKEN, _save(_crypt_helm(), life_source), 0, 0],
		[ErrorCodes.REFORGE_TRANSFER_AFFIX_TAKEN, _save(_crypt_helm(), regen_source), 0, 1],
		[
			ErrorCodes.REFORGE_TRANSFER_COUNT_NOT_ALLOWED,
			_save(warlock_gloves, projectile_gloves, "gear_hands", "gear_hands"),
			0,
			0
		],
		[
			ErrorCodes.REFORGE_NO_MATERIAL,
			_save(_crypt_helm(), _knight_helm(), "gear_head", "gear_head", {}),
			0,
			0
		],
	]
	for case: Array in cases:
		var save: SaveData = case[1]
		var check := BossReforge.check_transfer(
			save.holdings,
			save.meta_progression.gear,
			save.meta_progression.relics,
			TARGET,
			SOURCE,
			case[2],
			case[3],
			content
		)
		assert_eq(check.code, case[0], str(case))
		assert_eq(_transfer(save, case[2], case[3]).code, case[0], str(case))


func test_a_piece_cannot_be_its_own_source() -> void:
	var save := _save(_crypt_helm(), null)

	var check := BossReforge.check_transfer(
		save.holdings,
		save.meta_progression.gear,
		save.meta_progression.relics,
		TARGET,
		TARGET,
		0,
		1,
		content
	)

	assert_eq(check.code, ErrorCodes.REFORGE_TRANSFER_SAME_PIECE)


# --- Auswählen ---


func test_the_offer_shows_three_different_affixes_in_the_old_tier_and_uses_the_page() -> void:
	var save := _save(_crypt_helm(), null)
	var pool_ids: Array[StringName] = []
	for entry in content.gear_affixes.get_pool(GridEquipmentItemDef.EquipmentSlot.HEAD).affixes:
		pool_ids.append(entry.affix_id)

	for seed_value in 50:
		var offer := _offer(save, 1, seed_value) as AffixChoiceOffer
		assert_not_null(offer)
		assert_eq(offer.options.size(), 3)
		var seen: Array[StringName] = []
		for option in offer.options:
			assert_has(pool_ids, option.affix_id)
			assert_false(seen.has(option.affix_id), "verschieden")
			seen.append(option.affix_id)
			for taken: StringName in [&"life", &"life_regen", &"fire_damage"]:
				assert_ne(option.affix_id, taken, "nicht schon am Stück")
			assert_eq(option.tier, 6, "das Tier des alten Affixes")
			assert_between(option.roll_t, 0.0, 1.0)
		assert_eq(offer.holdings_after.count_of("forbidden_page"), 0, "beim Zeigen verbraucht")
		assert_eq(offer.instance_id, TARGET)
		assert_eq(offer.place_index, 1)


func test_picking_an_option_replaces_only_that_place_and_costs_nothing_more() -> void:
	var save := _save(_crypt_helm(), null)
	var offer := _offer(save, 0, 4) as AffixChoiceOffer
	save = save.with_holdings(offer.holdings_after)

	var plan := (
		BossReforge.plan_choice_pick(save.holdings, save.meta_progression.gear, offer, 2, content)
		as ReforgePlan
	)

	assert_not_null(plan)
	assert_eq(plan.affixes_after.affixes[0].to_dict(), offer.options[2].to_dict())
	assert_eq(plan.affixes_after.affixes[1].to_dict(), _crypt_helm().affixes[1].to_dict())
	assert_eq(plan.holdings_after.count_of("forbidden_page"), 0)
	assert_eq(
		SaveFixture.material_quantities(plan.holdings_after, content),
		SaveFixture.material_quantities(save.holdings, content)
	)
	assert_not_null(ItemAffixes.from_dict(plan.affixes_after.to_dict()))


func test_a_changed_piece_or_a_wrong_option_refuses_the_pick() -> void:
	var save := _save(_crypt_helm(), null)
	var offer := _offer(save, 0) as AffixChoiceOffer
	var changed := SaveFixture.with_affixes(save, TARGET, _crypt_helm().with_socket_count(2))

	var expired := BossReforge.plan_choice_pick(
		changed.holdings, changed.meta_progression.gear, offer, 0, content
	)
	var wrong := BossReforge.plan_choice_pick(
		save.holdings, save.meta_progression.gear, offer, 3, content
	)

	assert_eq(expired.code, ErrorCodes.REFORGE_CHOICE_EXPIRED)
	assert_eq(wrong.code, ErrorCodes.REFORGE_INVALID_PLACE)


func test_a_small_pool_shows_fewer_options() -> void:
	# Krypta-Handschuhe: Pool ohne Stückzahl-Affixe (die Krypta lässt keine fallen), ohne
	# Grundwert Krit-Chance und ohne die Affixe des Stücks bleibt nur Geschoss-Tempo.
	var gloves := SaveFixture.rolled_piece(
		&"crit_chance",
		5,
		0.5,
		[
			SaveFixture.rolled(&"projectile_damage", 5, 0.2),
			SaveFixture.rolled(&"crit_damage", 4, 0.3)
		],
		0,
		"crypt"
	)
	var save := _save(gloves, null, "gear_head", "gear_hands")

	var offer := _offer(save, 0) as AffixChoiceOffer

	assert_eq(offer.options.size(), 1)
	assert_eq(offer.options[0].affix_id, &"projectile_speed")
	assert_eq(offer.options[0].tier, 5)


func test_a_count_affix_place_offers_tiers_from_the_third_affix_window() -> void:
	# Ein Stückzahl-Affix hat kein Tier: Die Optionen würfeln im Fenster des dritten Affixes
	# (Warlock T4–T3), wie beim Umbruch des Verderbens.
	var gloves := SaveFixture.rolled_piece(
		&"crit_chance",
		3,
		0.5,
		[SaveFixture.rolled(&"extra_pierce", 0, 0.0), SaveFixture.rolled(&"crit_damage", 3, 0.3)],
		0,
		"warlock"
	)
	var save := _save(gloves, null, "gear_head", "gear_hands")

	for seed_value in 30:
		var offer := _offer(save, 0, seed_value) as AffixChoiceOffer
		for option in offer.options:
			if option.tier != RolledAffix.NO_TIER:
				assert_between(option.tier, 3, 4)


func test_the_offer_refuses_with_error_codes() -> void:
	var cases := [
		[ErrorCodes.REFORGE_NOT_REFORGEABLE, _save(_crypt_helm("test"), null), 0],
		[ErrorCodes.REFORGE_ITEM_CORRUPTED, _save(_crypt_helm().with_corruption(), null), 0],
		[ErrorCodes.REFORGE_INVALID_PLACE, _save(_crypt_helm(), null), 2],
		[
			ErrorCodes.REFORGE_NO_MATERIAL,
			_save(_crypt_helm(), null, "gear_head", "gear_head", {}),
			0
		],
	]
	for case: Array in cases:
		var save: SaveData = case[1]
		var check := BossReforge.check_choice(
			save.holdings, save.meta_progression.gear, TARGET, case[2], content
		)
		assert_eq(check.code, case[0], str(case))
		assert_eq(_offer(save, case[2]).code, case[0], str(case))
