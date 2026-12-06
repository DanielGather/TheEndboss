extends GutTest
## `GearAffixEffects`: was die Affixe der Ausrüstung im aktiven Raster außerhalb der Charakterwerte
## tun (PRD Item-Affixe 4.9). Gleiche Affixe zählen zusammen, Tier-Werte mal Qualität, Stückzahlen
## nie; ein Effekt verstärkt nur Zauber, zu denen er passt (Daniel, 06.12.2026).
##
## Erwartete Werte aus der Config: Schadens-Affixe T5 = 4 bis 7 %, T6 = 2 bis 5 %; Gut = +5 %;
## „+1 Geschoss“ mit 50 % Schaden und 15° Versatz.

const GAME_CONTENT_PATH: String = "res://src/config/game_content.tres"
const CLOSE_ENOUGH: float = 0.0001
const TAG = AbilityTag.Tag

var content: GameContent


func before_all() -> void:
	content = load(GAME_CONTENT_PATH) as GameContent


## Ein Stück mit Grundwert Leben und diesen zwei Affixen (Tier 0 = Stückzahl-Affix).
func _piece(first: RolledAffix, second: RolledAffix) -> ItemAffixes:
	var affixes: Array[RolledAffix] = [first, second]
	return ItemAffixes.create(RolledAffix.create(&"life", 6, 0.5), affixes, 0, "crypt")


func _count(affix_id: StringName) -> RolledAffix:
	return RolledAffix.create(affix_id, RolledAffix.NO_TIER, 0.0)


## Zwei Helme im aktiven Raster (`loot-0`, `loot-1`) mit diesen Werten.
func _collect(
	first: ItemAffixes, second: ItemAffixes, qualities: Dictionary[String, int] = {}
) -> GearAffixEffects:
	var gear := GearAffixStore.create_empty().with_piece("loot-0", first)
	var grid: Array[GridItemEntry] = [GridItemEntry.create("loot-0", "gear_head", 0, 0, 0)]
	if second != null:
		gear = gear.with_piece("loot-1", second)
		grid.append(GridItemEntry.create("loot-1", "gear_head", 2, 0, 0))
	return GearAffixEffects.collect(grid, gear, qualities, content)


func _frost_and_projectile() -> ItemAffixes:
	return _piece(
		RolledAffix.create(&"frost_damage", 5, 1.0),
		RolledAffix.create(&"projectile_damage", 6, 0.0)
	)


func _of_type(effects: Array[AbilityUpgradeEffect], script: Script) -> Array:
	return effects.filter(
		func(effect: AbilityUpgradeEffect) -> bool: return is_instance_of(effect, script)
	)


func test_a_damage_affix_becomes_a_damage_bonus_with_its_tags() -> void:
	var collected := _collect(_frost_and_projectile(), null)

	assert_eq(collected.effects.size(), 2)
	var frost := collected.effects[0] as DamageBonusEffect
	var projectile := collected.effects[1] as DamageBonusEffect
	assert_almost_eq(frost.percent, 7.0, CLOSE_ENOUGH)
	assert_eq(frost.affected_tags, TAG.FROST)
	assert_almost_eq(projectile.percent, 2.0, CLOSE_ENOUGH)
	assert_eq(projectile.affected_tags, TAG.PROJECTILE)
	assert_eq(collected.rules.size(), 0)


func test_the_same_affix_on_two_pieces_adds_up_and_quality_scales_each_piece() -> void:
	var second := _piece(
		RolledAffix.create(&"frost_damage", 6, 0.0), RolledAffix.create(&"barrier", 6, 0.0)
	)
	var good: Dictionary[String, int] = {"loot-0": ItemQuality.Tier.GOOD}

	var collected := _collect(_frost_and_projectile(), second, good)

	var frost := collected.effects[0] as DamageBonusEffect
	assert_eq(_of_type(collected.effects, DamageBonusEffect).size(), 2, "Frost einmal, Geschoss")
	assert_almost_eq(frost.percent, 7.0 * 1.05 + 2.0, CLOSE_ENOUGH)


func test_frost_damage_does_not_reach_a_fire_spell() -> void:
	var collected := _collect(_frost_and_projectile(), null)

	var for_fireball := collected.get_effects_for(TAG.PROJECTILE | TAG.FIRE | TAG.AREA)
	var for_frost_wave := collected.get_effects_for(TAG.FROST | TAG.AREA)

	assert_eq(for_fireball.size(), 1)
	assert_eq((for_fireball[0] as DamageBonusEffect).affected_tags, TAG.PROJECTILE)
	assert_eq(for_frost_wave.size(), 1)
	assert_eq((for_frost_wave[0] as DamageBonusEffect).affected_tags, TAG.FROST)


func test_gear_damage_adds_to_the_bonus_of_the_tree_instead_of_multiplying() -> void:
	var tree_bonus := DamageBonusEffect.new()
	tree_bonus.percent = 10.0
	var tally := AbilityEffectTally.new()

	tree_bonus.accumulate_into(tally)
	for effect in _collect(_frost_and_projectile(), null).get_effects_for(TAG.FROST):
		effect.accumulate_into(tally)

	assert_almost_eq(tally.get_damage_factor(), 1.17, CLOSE_ENOUGH)


func test_speed_affixes_reach_only_projectiles_and_auras() -> void:
	var collected := _collect(
		_piece(
			RolledAffix.create(&"projectile_speed", 6, 0.0),
			RolledAffix.create(&"aura_tick_speed", 6, 1.0)
		),
		null
	)

	var for_projectile := collected.get_effects_for(TAG.PROJECTILE | TAG.FIRE)
	var for_aura := collected.get_effects_for(TAG.AURA | TAG.FIRE)
	var for_pulse := collected.get_effects_for(TAG.AREA | TAG.FIRE)

	assert_eq(for_projectile.size(), 1)
	assert_almost_eq((for_projectile[0] as ProjectileSpeedBonusEffect).percent, 4.0, CLOSE_ENOUGH)
	assert_eq(for_aura.size(), 1)
	assert_almost_eq((for_aura[0] as AuraTickSpeedEffect).percent, 5.0, CLOSE_ENOUGH)
	assert_eq(for_pulse.size(), 0, "ein Pulsschlag hat weder Geschoss noch Aura")


func test_count_affixes_add_whole_pieces_and_ignore_quality() -> void:
	var first := _piece(_count(&"extra_projectile"), _count(&"extra_pierce"))
	var second := _piece(_count(&"extra_projectile"), _count(&"extra_chain_jump"))
	var artwork: Dictionary[String, int] = {
		"loot-0": ItemQuality.Tier.ARTWORK, "loot-1": ItemQuality.Tier.ARTWORK
	}

	var collected := _collect(first, second, artwork)

	var projectiles := _of_type(collected.effects, AdditionalProjectilesEffect)
	assert_eq(projectiles.size(), 1)
	var extra := projectiles[0] as AdditionalProjectilesEffect
	assert_eq(extra.count, 2)
	assert_almost_eq(extra.damage_multiplier, 0.5, CLOSE_ENOUGH)
	assert_almost_eq(extra.angle_offset_deg, 15.0, CLOSE_ENOUGH)
	assert_eq(extra.validate(), [] as Array[String], "auch zur Laufzeit gebaut gültig")
	assert_eq((_of_type(collected.effects, PiercingEffect)[0] as PiercingEffect).additional_hits, 1)
	assert_eq((_of_type(collected.effects, ExtraJumpsEffect)[0] as ExtraJumpsEffect).extra_jumps, 1)


func test_count_affixes_reach_only_spells_that_can_use_them() -> void:
	var collected := _collect(
		_piece(_count(&"extra_projectile"), _count(&"extra_chain_jump")),
		_piece(_count(&"extra_pierce"), RolledAffix.create(&"barrier", 6, 0.0))
	)

	assert_eq(collected.get_effects_for(TAG.AREA | TAG.FIRE).size(), 0, "Pulsschlag")
	assert_eq(
		collected.get_effects_for(TAG.PROJECTILE | TAG.FIRE).size(), 2, "Geschoss, Durchschlag"
	)
	assert_eq(collected.get_effects_for(TAG.CHAIN | TAG.LIGHTNING).size(), 1, "Kettensprung")


func test_damage_against_a_kind_of_target_becomes_a_rule_of_the_figure() -> void:
	var collected := _collect(
		_piece(
			RolledAffix.create(&"elite_boss_damage", 5, 1.0),
			RolledAffix.create(&"normal_damage", 6, 0.0)
		),
		_piece(
			RolledAffix.create(&"elite_boss_damage", 6, 0.0), RolledAffix.create(&"barrier", 6, 0.0)
		)
	)

	assert_eq(collected.effects.size(), 0)
	var rules := CharacterRules.create(collected.rules)
	var kind := TargetKindDamageRule.TargetKind
	assert_almost_eq(rules.get_hit_damage_factor(1.0, false, kind.ELITE), 1.09, CLOSE_ENOUGH)
	assert_almost_eq(rules.get_hit_damage_factor(1.0, false, kind.BOSS), 1.09, CLOSE_ENOUGH)
	assert_almost_eq(rules.get_hit_damage_factor(1.0, false, kind.NORMAL), 1.02, CLOSE_ENOUGH)


func test_stat_affixes_pieces_outside_the_grid_and_a_missing_store_give_nothing() -> void:
	var only_stats := _collect(
		_piece(RolledAffix.create(&"barrier", 6, 0.0), RolledAffix.create(&"crit_chance", 6, 0.0)),
		null
	)
	var gear := GearAffixStore.create_empty().with_piece("loot-9", _frost_and_projectile())
	var no_grid: Array[GridItemEntry] = []
	var grid: Array[GridItemEntry] = [GridItemEntry.create("loot-0", "gear_head", 0, 0, 0)]

	assert_eq(only_stats.effects.size(), 0)
	assert_eq(only_stats.rules.size(), 0)
	assert_eq(GearAffixEffects.collect(no_grid, gear, {}, content).effects.size(), 0)
	assert_eq(GearAffixEffects.collect(grid, null, {}, content).effects.size(), 0)


## Die Summe je Affix, wie sie wirkt (mal Qualität), für die Anzeige „Weitere Boni“. Frostschaden
## T5 Wurf 1 = 7 % auf zwei Stücken, eines Gut (+5 %): 7 + 7,35 = 14,35 %. Ohne Charakterwerte.
func test_the_totals_per_affix_are_what_works() -> void:
	var qualities: Dictionary[String, int] = {"loot-1": ItemQuality.Tier.GOOD}

	var collected := _collect(_frost_and_projectile(), _frost_and_projectile(), qualities)

	assert_eq(collected.totals.keys(), [&"frost_damage", &"projectile_damage"])
	assert_almost_eq(collected.totals[&"frost_damage"], 14.35, CLOSE_ENOUGH)
	assert_false(collected.totals.has(&"life"), "Charakterwerte stehen in den Werten")
