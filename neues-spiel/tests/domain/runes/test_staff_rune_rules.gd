extends GutTest

# Neu (PRD Zauber, Auslöser, Runenwörter 4.8, Etappe 6): der Runenmeister am Stab
# (`StaffRuneRules` aus `StaffRuneRule`). Verschmelzen ohne Material, +5 % Schaden je wirkender
# Rune, Preise um ein Fünftel kleiner, Fünfter Platz (über die Höchstzahl hinaus, ohne die Regel
# kommt die Rune darin zurück), Verderben ohne „Zerbricht“ und Gebändigte Glut: je Zusatzbonus ein
# Test, dass der Nachteil weg ist und der Vorteil bleibt.

const TOLERANCE: float = 0.0001

var _content: GameContent
var _store: CorruptedRunes


func before_all() -> void:
	_content = SaveFixture.load_content()


func before_each() -> void:
	_store = CorruptedRunes.create_empty()


func _rules(configure: Callable) -> StaffRuneRules:
	var rule := StaffRuneRule.new()
	configure.call(rule)
	return StaffRuneRules.create([rule] as Array[PassiveRuleDef])


func _tamed() -> StaffRuneRules:
	return _rules(func(rule: StaffRuneRule) -> void: rule.tames_corruption = true)


func _piece(rune_id: StringName, level: int, bonus_id: StringName) -> SocketedRune:
	var instance_id := _store.next_instance_id()
	_store = _store.with_new_rune(rune_id, level, bonus_id, Element.Kind.NONE)
	return SocketedRune.create(rune_id, level, instance_id)


## Ein Stab ohne Eigenschaft, der schon die Höchstzahl an Plätzen hat.
func _plain_staff() -> StaffItemDef:
	var staff := _content.get_item("deathknight_staff").duplicate() as StaffItemDef
	staff.staff_trait = null
	staff.support_slot_count = _content.staff_config.max_support_slots
	staff.support_slot_count_max = 0
	return staff


func _slots(staff_rules: StaffRuneRules = null) -> int:
	return StaffRules.support_slot_count_for(
		_plain_staff(),
		ItemQuality.Tier.MASTERWORK,
		_content.staff_config,
		"",
		StaffRuneRules.get_extra_slots(staff_rules)
	)


func _loadout(
	supports: Dictionary[int, SocketedRune], staff_rules: StaffRuneRules = null
) -> StaffLoadout:
	var outcome := StaffLoadout.build(
		_plain_staff(),
		ItemQuality.Tier.MASTERWORK,
		StaffRuneSet.create(&"fireball", supports),
		_content,
		"",
		_store,
		staff_rules
	)
	assert_true(outcome.is_ok, outcome.message)
	return outcome as StaffLoadout


func _rune_in(loadout: StaffLoadout, slot_index: int) -> LoadoutRune:
	for loadout_rune in loadout.runes:
		if loadout_rune.slot_index == slot_index:
			return loadout_rune
	return null


func _shape(loadout: StaffLoadout) -> CorruptionShape:
	return AbilityEffectTally.from_effects(loadout.effects).corruption_shape


func _damage_prices(loadout: StaffLoadout) -> Array[float]:
	var prices: Array[float] = []
	for effect in loadout.effects:
		if effect is DamagePriceEffect:
			prices.append((effect as DamagePriceEffect).percent)
	return prices


func test_the_rules_add_up_and_null_means_none() -> void:
	var first := StaffRuneRule.new()
	first.cooldown_price_reduction_percent = 20.0
	first.extra_support_slots = 1
	var second := StaffRuneRule.new()
	second.cooldown_price_reduction_percent = 20.0
	second.free_merge = true
	second.inherited_rune_ids = [&"pierce"] as Array[StringName]

	var rules := StaffRuneRules.create(
		[first, second, ConditionBoostRule.new()] as Array[PassiveRuleDef]
	)

	assert_almost_eq(rules.cooldown_price_factor, 0.64, TOLERANCE, "multiplikativ")
	assert_eq(rules.extra_support_slots, 1)
	assert_true(rules.free_merge)
	assert_eq(rules.inherited_rune_ids, [&"pierce"] as Array[StringName])
	assert_eq(StaffRuneRules.get_extra_slots(null), 0)


func test_the_fifth_slot_goes_beyond_the_maximum() -> void:
	var with_slot := _rules(func(rule: StaffRuneRule) -> void: rule.extra_support_slots = 1)
	var plain_slots := _slots()
	assert_eq(plain_slots, _content.staff_config.max_support_slots, "der Stab hat schon alle")

	assert_eq(_slots(with_slot), plain_slots + 1)
	var loadout := _loadout({plain_slots: SocketedRune.create(&"pierce", 1)}, with_slot)
	assert_true(_rune_in(loadout, plain_slots).is_active, "die Rune im fünften Platz wirkt")
	assert_eq(loadout.support_slot_count, plain_slots + 1)


func test_without_the_fifth_slot_its_rune_returns_to_the_storage() -> void:
	var node_ids: Array[String] = [
		"schmelztiegel", "runenchor", "leichte_last", "fairer_handel", "fuenfter_platz"
	]
	var with_core := VocationFixture.save_with_vocation(_content, &"runenmeister", node_ids)
	var storage: Array[GridItemEntry] = [
		GridItemEntry.create("staff-1", "deathknight_staff", 0, 0, 0)
	]
	var supports: Dictionary[int, SocketedRune] = {}
	var slot_count := StaffRules.support_slot_count_for(
		_content.get_item("deathknight_staff") as StaffItemDef,
		ItemQuality.Tier.NORMAL,
		_content.staff_config,
		"staff-1"
	)
	for slot_index in slot_count + 1:
		supports[slot_index] = SocketedRune.create(&"pierce", 1)
	with_core = (with_core.with_holdings(ItemHoldings.create([], storage)).with_meta_progression(
		with_core.meta_progression.with_staff_runes(
			StaffRunes.create({"staff-1": StaffRuneSet.create(&"fireball", supports)})
		)
	))

	assert_same(StaffRuneCleanup.clean(with_core, _content), with_core, "mit Kern bleibt alles")
	node_ids.pop_back()
	var without_core := with_core.with_meta_progression(
		with_core.meta_progression.with_vocation(
			VocationState.create(&"runenmeister", PackedStringArray(node_ids))
		)
	)
	var cleaned := StaffRuneCleanup.clean(without_core, _content)
	var rune_set := cleaned.meta_progression.staff_runes.get_set("staff-1")
	assert_eq(rune_set.get_occupied_slots().size(), slot_count)
	assert_null(rune_set.get_support(slot_count))
	assert_eq(cleaned.holdings.count_of("rune_pierce_1"), 1, "zurück ins Lager")


func test_rune_prices_are_a_fifth_smaller() -> void:
	var cheaper := _rules(
		func(rule: StaffRuneRule) -> void:
			rule.cooldown_price_reduction_percent = 20.0
			rule.damage_price_reduction_percent = 20.0
	)
	var supports: Dictionary[int, SocketedRune] = {
		0: SocketedRune.create(&"multi_projectile", 2), 1: SocketedRune.create(&"heavy_ember", 2)
	}
	var plain := _loadout(supports)
	var reduced := _loadout(supports, cheaper)

	assert_gt(plain.get_cooldown_cost_percent(), 0.0, "Testvoraussetzung: Abklingzeit-Preis")
	assert_almost_eq(
		reduced.get_cooldown_cost_percent(), plain.get_cooldown_cost_percent() * 0.8, TOLERANCE
	)
	var plain_prices := _damage_prices(plain)
	assert_false(plain_prices.is_empty(), "Testvoraussetzung: Schadens-Preis")
	var reduced_prices := _damage_prices(reduced)
	assert_eq(reduced_prices.size(), plain_prices.size())
	for index in plain_prices.size():
		assert_almost_eq(reduced_prices[index], plain_prices[index] * 0.8, TOLERANCE)


func test_rune_choir_gives_five_percent_per_active_rune() -> void:
	var choir := StaffRuneRule.new()
	choir.damage_percent_per_active_rune = 5.0
	var rules := CharacterRules.create([choir] as Array[PassiveRuleDef], 0, 3)

	assert_almost_eq(rules.get_hit_damage_factor(1.0, false), 1.15, TOLERANCE)
	assert_almost_eq(
		CharacterRules.create([choir] as Array[PassiveRuleDef]).get_hit_damage_factor(1.0, false),
		1.0,
		TOLERANCE,
		"ohne wirkende Rune nichts"
	)


func test_merging_costs_no_material_for_the_rune_master() -> void:
	var holdings := SaveFixture.holdings_with({"rune_pierce_1": 3}, _content)

	assert_eq(
		RuneMerge.plan_merge(holdings, "rune_pierce_1", _content).code,
		ErrorCodes.RUNE_MERGE_MISSING_MATERIALS
	)
	var plan := RuneMerge.plan_merge(holdings, "rune_pierce_1", _content, true) as RuneMergePlan
	assert_not_null(plan)
	assert_eq(plan.holdings_after.count_of("rune_pierce_2"), 1)
	assert_eq(plan.xp_reward, _content.runes.config.merge_xp_reward, "die EP gibt es weiter")


func test_corrupting_never_shatters_a_rune_for_the_rune_master() -> void:
	var holdings := SaveFixture.holdings_with({"rune_pierce_2": 1, "black_ember": 1}, _content)
	var shattering_seed := -1
	for seed_value in 500:
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_value
		var plain := RuneCorruption.plan_corrupt(
			holdings, CorruptedRunes.create_empty(), "rune_pierce_2", _content, rng
		)
		if (plain as RuneCorruptionPlan).roll.result == RuneCorruption.Result.SHATTER:
			shattering_seed = seed_value
			break
	assert_gte(shattering_seed, 0, "Testvoraussetzung: ein Seed, der zerbricht")

	var rng := RandomNumberGenerator.new()
	rng.seed = shattering_seed
	var plan := (
		RuneCorruption.plan_corrupt(
			holdings, CorruptedRunes.create_empty(), "rune_pierce_2", _content, rng, true
		)
		as RuneCorruptionPlan
	)
	assert_eq(plan.roll.result, RuneCorruption.Result.NOTHING)
	var piece := plan.corrupted_runes_after.get_rune(plan.instance_id)
	assert_not_null(piece, "die Rune bleibt als Stück erhalten")


# Gebändigte Glut: je Zusatzbonus


func test_tamed_bloodletting_costs_no_life_and_keeps_its_level() -> void:
	var supports: Dictionary[int, SocketedRune] = {0: _piece(&"pierce", 2, &"bloodletting")}
	var wild := _loadout(supports)
	var tamed := _loadout(supports, _tamed())

	assert_gt(_shape(wild).cast_life_cost_share, 0.0)
	assert_eq(_shape(tamed).cast_life_cost_share, 0.0, "kein Leben")
	assert_eq(_rune_in(tamed, 0).level, 3, "die Stufe +1 bleibt")


func test_tamed_unstable_never_fizzles_and_still_doubles() -> void:
	var supports: Dictionary[int, SocketedRune] = {0: _piece(&"pierce", 2, &"unstable")}
	var wild := _shape(_loadout(supports))
	var tamed := _shape(_loadout(supports, _tamed()))

	assert_gt(wild.fizzle_chance, 0.0)
	assert_eq(tamed.fizzle_chance, 0.0, "fällt nie aus")
	assert_almost_eq(tamed.double_cast_chance, wild.double_cast_chance, TOLERANCE)


func test_tamed_glass_core_takes_no_more_damage_and_still_counts_twice() -> void:
	var supports: Dictionary[int, SocketedRune] = {0: _piece(&"pierce", 2, &"glass_core")}
	var wild := _loadout(supports)
	var tamed := _loadout(supports, _tamed())

	assert_gt(_shape(wild).damage_taken_factor, 1.0)
	assert_almost_eq(_shape(tamed).damage_taken_factor, 1.0, TOLERANCE, "nicht mehr Schaden")
	assert_eq(_rune_in(tamed, 0).copies, 2)


func test_tamed_loner_never_gets_weaker() -> void:
	var supports: Dictionary[int, SocketedRune] = {
		0: SocketedRune.create(&"heavy_ember", 1), 1: _piece(&"pierce", 2, &"loner")
	}

	assert_eq(_rune_in(_loadout(supports), 1).level, 1, "ungebändigt −1 mit Nachbarn")
	assert_eq(_rune_in(_loadout(supports, _tamed()), 1).level, 2, "gebändigt nie schwächer")
	var alone: Dictionary[int, SocketedRune] = {1: _piece(&"pierce", 2, &"loner")}
	assert_eq(_rune_in(_loadout(alone, _tamed()), 1).level, 4, "allein weiter +2")


func test_a_tamed_guide_rune_works_itself_and_still_lifts_its_neighbour() -> void:
	var supports: Dictionary[int, SocketedRune] = {
		0: _piece(&"swift_projectiles", 2, &"guide_rune"), 1: SocketedRune.create(&"pierce", 1)
	}
	var wild := _loadout(supports)
	var tamed := _loadout(supports, _tamed())

	assert_false(_rune_in(wild, 0).is_active)
	assert_true(_rune_in(tamed, 0).is_active, "wirkt auch selbst")
	assert_false(_rune_in(tamed, 0).is_guide)
	assert_eq(_rune_in(tamed, 1).level, 2, "der Nachbar weiter +1")


func test_tamed_voracious_takes_one_slot_and_still_counts_twice() -> void:
	var piece := _piece(&"heavy_ember", 1, &"voracious")
	var rune_set := StaffRuneSet.create(&"fireball", {0: piece} as Dictionary[int, SocketedRune])

	assert_eq(
		VoraciousSlots.get_blocked_slots(rune_set, _store, _content.runes),
		{1: 0} as Dictionary[int, int]
	)
	assert_true(
		VoraciousSlots.get_blocked_slots(rune_set, _store, _content.runes, _tamed()).is_empty(),
		"belegt nur einen Platz"
	)
	var tamed := _loadout({0: piece, 1: SocketedRune.create(&"pierce", 1)}, _tamed())
	assert_eq(_rune_in(tamed, 0).copies, 2)
	assert_true(_rune_in(tamed, 1).is_active, "der Platz daneben ist frei")


func test_taming_never_changes_the_bonus_of_the_config() -> void:
	var bloodletting := _content.runes.corruption.get_bonus(&"bloodletting") as BloodlettingBonusDef
	var cost := bloodletting.life_cost_percent

	var tamed := StaffRuneRules.shape_bonus(bloodletting, _tamed()) as BloodlettingBonusDef

	assert_eq(tamed.life_cost_percent, 0.0)
	assert_eq(bloodletting.life_cost_percent, cost, "die .tres bleibt")
	assert_same(StaffRuneRules.shape_bonus(bloodletting, null), bloodletting)
