extends UiStateTestCase
## `GameState` hängt die Effekt- und Regel-Affixe der Ausrüstung im aktiven Raster an dieselben
## Stellen wie die Boni des Passivbaums (PRD Item-Affixe 4.9): an die Fertigkeit des Stabs
## (`get_boss_ability_effects`, Dungeon und Boss-Kampf), an die übrigen Zauber des Laufs
## (`get_passive_effects_for`) und an die Regeln der Figur. Jeder Effekt ist nach den Tags des
## Zaubers gefiltert: Frostschaden verstärkt den Feuerball nicht (Daniel, 06.12.2026).

const ID = DungeonAbility.Id
const CLOSE_ENOUGH: float = 0.0001


## Ein neuer Charakter (Feuerball im Stab) mit einem gefundenen Helm; `in_active_grid` false = im
## Lager.
func _start_with_helm(first: RolledAffix, second: RolledAffix, in_active_grid: bool = true) -> void:
	var save_data := SaveData.create_new(game_content)
	var affixes: Array[RolledAffix] = [first, second]
	var piece := ItemAffixes.create(RolledAffix.create(&"life", 6, 0.5), affixes, 0, "crypt")
	var gear := save_data.meta_progression.gear.with_piece("loot-0", piece)
	save_data = save_data.with_meta_progression(save_data.meta_progression.with_gear(gear))
	var helm := GridItemEntry.create("loot-0", "gear_head", 0, 0, 0)
	if in_active_grid:
		var grid := save_data.active_grid.duplicate()
		grid.append(helm)
		save_data = save_data.with_active_grid(grid)
	else:
		var storage := save_data.storage_grid.duplicate()
		storage.append(helm)
		save_data = save_data.with_storage_grid(storage)
	start_game_with(save_data)


func _damage_bonuses(effects: Array[AbilityUpgradeEffect], tags: int) -> Array[float]:
	var percents: Array[float] = []
	for effect in effects:
		var bonus := effect as DamageBonusEffect
		if bonus != null and bonus.affected_tags == tags:
			percents.append(bonus.percent)
	return percents


func _fire_and_frost() -> void:
	_start_with_helm(
		RolledAffix.create(&"fire_damage", 5, 1.0), RolledAffix.create(&"frost_damage", 6, 0.0)
	)


func test_fire_damage_reaches_the_fireball_of_the_staff_and_frost_damage_does_not() -> void:
	_fire_and_frost()

	var effects := GameState.get_boss_ability_effects()

	assert_eq(_damage_bonuses(effects, AbilityTag.Tag.FIRE), [7.0] as Array[float])
	assert_eq(_damage_bonuses(effects, AbilityTag.Tag.FROST), [] as Array[float])


func test_frost_damage_reaches_a_frost_spell_of_the_run_and_fire_damage_does_not() -> void:
	_fire_and_frost()

	var effects := GameState.get_passive_effects_for(ID.FROST_LANCE)

	assert_eq(_damage_bonuses(effects, AbilityTag.Tag.FROST), [2.0] as Array[float])
	assert_eq(_damage_bonuses(effects, AbilityTag.Tag.FIRE), [] as Array[float])


func test_an_extra_projectile_reaches_the_fireball_but_not_the_pulse() -> void:
	_start_with_helm(
		RolledAffix.create(&"extra_projectile", RolledAffix.NO_TIER, 0.0),
		RolledAffix.create(&"barrier", 6, 0.0)
	)

	var for_staff := GameState.get_boss_ability_effects().filter(
		func(effect: AbilityUpgradeEffect) -> bool: return effect is AdditionalProjectilesEffect
	)
	var for_pulse := GameState.get_passive_effects_for(ID.PULSE).filter(
		func(effect: AbilityUpgradeEffect) -> bool: return effect is AdditionalProjectilesEffect
	)

	assert_eq(for_staff.size(), 1)
	assert_eq(for_pulse.size(), 0)


func test_damage_against_elites_and_bosses_is_a_rule_of_the_figure() -> void:
	_start_with_helm(
		RolledAffix.create(&"elite_boss_damage", 5, 1.0), RolledAffix.create(&"barrier", 6, 0.0)
	)

	var rules := GameState.get_character_rules()

	var kind := TargetKindDamageRule.TargetKind
	assert_almost_eq(rules.get_hit_damage_factor(1.0, false, kind.ELITE), 1.07, CLOSE_ENOUGH)
	assert_almost_eq(rules.get_hit_damage_factor(1.0, false, kind.BOSS), 1.07, CLOSE_ENOUGH)
	assert_almost_eq(rules.get_hit_damage_factor(1.0, false, kind.NORMAL), 1.0, CLOSE_ENOUGH)


func test_a_piece_in_the_storage_does_nothing() -> void:
	_start_with_helm(
		RolledAffix.create(&"fire_damage", 5, 1.0),
		RolledAffix.create(&"elite_boss_damage", 5, 1.0),
		false
	)

	var effects := GameState.get_boss_ability_effects()

	assert_eq(_damage_bonuses(effects, AbilityTag.Tag.FIRE), [] as Array[float])
	assert_true(GameState.get_character_rules().is_empty())
