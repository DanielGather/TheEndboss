extends GameStateTestCase

# Item-Umbau Teil 3, Etappen 4 und 5 (PRD Boss-Ressourcen und Unikate 5.1, 5.2): Die Unikate wirken
# über dieselben Stellen wie die Affixe der Ausrüstung, im Dungeon (`get_mastery_effects`,
# `get_passive_effects_for`) und im Boss-Kampf (`get_boss_ability_effects`). Erwartet von Hand aus
# der Config der Splitterhandschuhe: +2 Geschosse mit vollem Schaden, Zauber mit Geschossen treffen
# nie kritisch; ihre Krit-Regel geht „Alles auf Krit“ vor. Andere Zauber kritten weiter.

const ID = DungeonAbility.Id
const STAFF: String = "staff-1"
const GLOVES_ID: String = "gloves-1"
const ALL_ON_CRIT: String = "rune_all_on_crit_1"
const CLOSE_ENOUGH: float = 0.0001
## Krit-Chance 50 %, Krit-Schaden 2 der Rechnungen.
const CRIT_CHANCE: float = 0.5


## Ein Charakter mit Stab (diese Fertigkeits-Rune) im aktiven Raster, optional den
## Splitterhandschuhen daneben und „Alles auf Krit“ im Lager.
func _character(with_gloves: bool = true, skill_rune_id: StringName = &"fireball") -> SaveData:
	var active: Array[GridItemEntry] = [GridItemEntry.create(STAFF, "iron_staff_volley", 0, 0, 0)]
	var holdings := SaveFixture.holdings_with(
		{ALL_ON_CRIT: 1}, game_content, ItemHoldings.create(active, [] as Array[GridItemEntry])
	)
	var save_data := SaveData.create_new(game_content).with_holdings(holdings)
	var rune_sets: Dictionary[String, StaffRuneSet] = {STAFF: StaffRuneSet.create(skill_rune_id)}
	save_data = save_data.with_meta_progression(
		save_data.meta_progression.with_staff_runes(StaffRunes.create(rune_sets))
	)
	if not with_gloves:
		return save_data
	var values := SaveFixture.rolled_piece(&"life", 2, 0.5, [], 0, "deathknight")
	return SaveFixture.with_gear_piece(
		save_data, GLOVES_ID, "unique_splinter_gloves", values, true, game_content
	)


func _dungeon_fireball() -> EffectiveAbilityStats:
	return AbilityStats.compute(
		game_content.dungeon.abilities.fireball,
		AbilityStatsFixture.build_stats(10.0, CRIT_CHANCE, 2.0, 0.0, 0.0),
		[] as Array[AbilityUpgradeEffect],
		null,
		game_state.get_mastery_effects(AbilityHit.SOURCE_FIREBALL)
	)


func _run_spell(ability_id: DungeonAbility.Id) -> EffectiveAbilityStats:
	return AbilityStats.compute(
		game_content.dungeon.abilities.fireball,
		AbilityStatsFixture.build_stats(10.0, CRIT_CHANCE, 2.0, 0.0, 0.0),
		game_state.get_passive_effects_for(ability_id)
	)


func _arena() -> BossFireballBoost:
	return BossFireballBoost.from_effects(game_state.get_boss_ability_effects())


func _multipliers(plans: Array[AbilityProjectilePlan]) -> Array[float]:
	var multipliers: Array[float] = []
	for plan in plans:
		multipliers.append(plan.damage_multiplier)
	return multipliers


func test_the_gloves_give_the_fireball_two_more_projectiles_at_full_damage_in_the_dungeon() -> void:
	start_with(_character())

	var stats := _dungeon_fireball()

	assert_eq(_multipliers(stats.projectiles), [1.0, 1.0, 1.0] as Array[float])


func test_the_gloves_give_the_fireball_two_more_projectiles_at_full_damage_in_the_arena() -> void:
	start_with(_character())

	assert_eq(_multipliers(_arena().projectile_plans), [1.0, 1.0, 1.0] as Array[float])


func test_without_the_gloves_the_fireball_shoots_once_and_crits() -> void:
	start_with(_character(false))

	assert_eq(_dungeon_fireball().projectiles.size(), 1)
	assert_almost_eq(_dungeon_fireball().crit_chance, CRIT_CHANCE, CLOSE_ENOUGH)
	assert_true(_arena().trade_shape.allows_crit())


func test_projectile_spells_never_crit_with_the_gloves() -> void:
	start_with(_character())

	assert_almost_eq(_dungeon_fireball().crit_chance, 0.0, CLOSE_ENOUGH)
	assert_almost_eq(_run_spell(ID.FROST_LANCE).crit_chance, 0.0, CLOSE_ENOUGH)
	assert_false(_arena().trade_shape.allows_crit())
	assert_almost_eq(_arena().trade_shape.get_crit_chance(CRIT_CHANCE), 0.0, CLOSE_ENOUGH)


func test_the_no_crit_price_has_no_damage_surcharge() -> void:
	start_with(_character(false))
	var without := _dungeon_fireball().damage_per_hit
	start_with(_character())

	assert_almost_eq(_dungeon_fireball().damage_per_hit, without, CLOSE_ENOUGH)


func test_other_spells_still_crit_with_the_gloves() -> void:
	start_with(_character())

	assert_almost_eq(_run_spell(ID.PULSE).crit_chance, CRIT_CHANCE, CLOSE_ENOUGH)
	assert_eq(_run_spell(ID.PULSE).projectiles.size(), 1)


func test_a_staff_skill_without_projectiles_still_crits_in_the_arena() -> void:
	start_with(_character(true, &"chain_lightning"))

	assert_true(_arena().trade_shape.allows_crit())


func test_the_gloves_win_against_all_on_crit_on_projectile_spells() -> void:
	start_with(_character())
	var inserted := game_state.insert_rune(STAFF, ALL_ON_CRIT, 0)
	assert_true(inserted.is_ok, inserted.message)

	var stats := _dungeon_fireball()
	var arena := _arena()

	assert_eq(stats.trade_shape.crit_rule, TradeShape.CritRule.NO_CRIT)
	assert_almost_eq(stats.crit_chance, 0.0, CLOSE_ENOUGH)
	assert_almost_eq(stats.trade_shape.get_non_crit_factor(), 1.0, CLOSE_ENOUGH, "kein Abzug")
	assert_eq(arena.trade_shape.crit_rule, TradeShape.CritRule.NO_CRIT)


func test_all_on_crit_works_again_without_the_gloves() -> void:
	start_with(_character(false))
	game_state.insert_rune(STAFF, ALL_ON_CRIT, 0)

	assert_eq(_dungeon_fireball().trade_shape.crit_rule, TradeShape.CritRule.CRIT_ONLY)
	assert_eq(_arena().trade_shape.crit_rule, TradeShape.CritRule.CRIT_ONLY)


func test_the_unique_effects_stand_before_the_runes_and_count_once() -> void:
	start_with(_character())

	var effects := game_state.get_boss_ability_effects()

	assert_true(effects[0] is TaggedNoCritEffect)
	assert_true(effects[1] is AdditionalProjectilesEffect)
	assert_eq(
		(
			effects
			. filter(func(e: AbilityUpgradeEffect) -> bool: return e is TaggedNoCritEffect)
			. size()
		),
		1
	)


func test_the_run_warning_names_each_unique_once() -> void:
	start_with(_character())

	assert_eq(
		game_state.get_unique_run_warnings(),
		["Unikat: Zauber mit Geschossen treffen nie kritisch"] as Array[String]
	)
	assert_eq(game_state.get_active_unique_items().size(), 1)


func test_no_warning_without_a_unique_in_the_active_grid() -> void:
	start_with(_character(false))

	assert_eq(game_state.get_unique_run_warnings(), [] as Array[String])


func test_the_debug_giver_puts_a_rolled_unique_into_the_storage() -> void:
	start_with(_character(false))

	var outcome := game_state.add_debug_unique("unique_ember_bearer")

	assert_true(outcome.is_ok, outcome.message)
	var stored := game_state.save_data.storage_grid.filter(
		func(entry: GridItemEntry) -> bool: return entry.item_id == "unique_ember_bearer"
	)
	assert_eq(stored.size(), 1)
	var values := game_state.save_data.meta_progression.gear.get_affixes(
		(stored[0] as GridItemEntry).instance_id
	)
	assert_eq(values.origin_id, "warlock")
	assert_between(values.base_value.tier, 3, 4)
	assert_eq(
		game_state.add_debug_unique("deathknight_gauntlets").code,
		ErrorCodes.GEAR_DEBUG_INVALID_PIECE
	)
