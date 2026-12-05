extends GutTest

# Neu (PRD Barriere/Schwarzglut/Verderben 6.3, Etappe 4): die wirkende Stufe einer
# Unterstützungs-Rune mit ihrer Herleitung (Stufe des Items plus Zuschläge, Deckel bei
# `RuneConfig.max_effective_level` = 6). Zuschlag heute: Stabeigenschaft Lehrmeister (+1), ohne den
# alten Deckel bei Stufe 3. Die Grenze der Abklingzeit bleibt.

const CLOSE_ENOUGH: float = 0.000001

var _content: GameContent


func before_all() -> void:
	_content = SaveFixture.load_content()


## Der Kupferstab des Lehrmeisters; mit `level_bonus` über 0 ein Lehrmeister, der stärker hebt.
func _mentor_staff(level_bonus: int = 0) -> StaffItemDef:
	var staff := _content.get_item("copper_staff") as StaffItemDef
	if level_bonus == 0:
		return staff
	var stronger := staff.duplicate() as StaffItemDef
	var mentor := staff.staff_trait.duplicate() as StaffTraitRuneLevelBonus
	mentor.level_bonus = level_bonus
	stronger.staff_trait = mentor
	return stronger


func _loadout(staff: StaffItemDef, rune_id: StringName, level: int) -> StaffLoadout:
	var supports: Dictionary[int, SocketedRune] = {0: SocketedRune.create(rune_id, level)}
	var outcome := StaffLoadout.build(
		staff, ItemQuality.Tier.NORMAL, StaffRuneSet.create(&"fireball", supports), _content
	)
	assert_true(outcome.is_ok, outcome.message)
	return outcome as StaffLoadout


func test_a_level_three_rune_in_the_mentor_staff_works_as_level_four() -> void:
	var loadout := _loadout(_mentor_staff(), &"pierce", 3)

	var loadout_rune := loadout.runes[0]
	assert_eq(loadout_rune.socketed_level, 3)
	assert_eq(loadout_rune.level, 4)
	var derivation := loadout_rune.level_derivation
	assert_eq(derivation.item_level, 3)
	assert_eq(derivation.bonuses.size(), 1)
	assert_eq(derivation.bonuses[0].source, RuneLevelBonus.Source.STAFF_TRAIT)
	assert_eq(derivation.bonuses[0].amount, 1)
	assert_eq(derivation.uncapped_level, 4)
	assert_eq(derivation.effective_level, 4)
	assert_false(derivation.is_capped())
	assert_eq(AbilityEffectTally.from_effects(loadout.effects).pierce_hit_limit, 4)


func test_the_bonuses_stack_up_to_level_six() -> void:
	var config := _content.runes.config
	var mentor := _mentor_staff(5)

	var derivation := StaffLoadout.derive_level(mentor, 3, config)

	assert_eq(derivation.uncapped_level, 8)
	assert_eq(derivation.effective_level, 6)
	assert_true(derivation.is_capped())
	var loadout := _loadout(mentor, &"pierce", 3)
	assert_eq(loadout.runes[0].level, 6)
	assert_eq(AbilityEffectTally.from_effects(loadout.effects).pierce_hit_limit, 6)
	assert_eq(StaffLoadout.get_effective_level(_mentor_staff(2), 3, config), 5)
	assert_eq(StaffLoadout.get_effective_level(_mentor_staff(3), 3, config), 6)


func test_without_a_bonus_a_rune_works_at_its_own_level() -> void:
	var staff := _content.get_item("deathknight_staff") as StaffItemDef

	var derivation := StaffLoadout.derive_level(staff, 2, _content.runes.config)

	assert_true(derivation.bonuses.is_empty())
	assert_eq(derivation.uncapped_level, 2)
	assert_eq(derivation.effective_level, 2)
	assert_false(derivation.is_capped())


func test_the_mentor_text_has_no_cap_anymore() -> void:
	var mentor := _mentor_staff().staff_trait
	assert_false(mentor.description.contains("höchstens"), mentor.description)


func test_the_mentor_staff_measures_level_three_as_before() -> void:
	# Stufe 4 bis 6 tragen den Faktor von Stufe 3 (PRD 6.3): Eine Rune der Stufe 3 im
	# Lehrmeister-Stab misst nach dem Wegfall des Deckels dasselbe wie vorher (Etappe 9 der Stäbe:
	# Schwere Glut 1,24, Durchbohren 1,3).
	var staff := _mentor_staff()
	var trait_factor := staff.staff_trait.power_dps_factor

	assert_almost_eq(
		_loadout(staff, &"heavy_ember", 3).power_dps_factor, trait_factor * 1.24, CLOSE_ENOUGH
	)
	assert_almost_eq(
		_loadout(staff, &"pierce", 3).power_dps_factor, trait_factor * 1.3, CLOSE_ENOUGH
	)


func test_the_limit_of_the_cooldown_still_holds() -> void:
	# Schnellfeuer 6 senkt die Abklingzeit auf 30 %; mit weiteren −20 % wären es 24 %, die Grenze
	# der Upgrades hält sie bei 25 % (PRD 6.3).
	var limits := _content.dungeon.dungeon_config.upgrade_limits
	var rapid_six: Array[AbilityUpgradeEffect] = [
		_content.runes.get_support_rune(&"rapid_fire").get_effect(6)
	]
	var extra := CooldownReductionEffect.new()
	extra.percent = 20.0
	var none: Array[AbilityUpgradeEffect] = []

	var base := _cooldown_ms(none, none, limits)

	assert_almost_eq(limits.min_cooldown_multiplier, 0.25, CLOSE_ENOUGH)
	assert_almost_eq(_cooldown_ms(none, rapid_six, limits) / base, 0.3, CLOSE_ENOUGH)
	assert_almost_eq(
		_cooldown_ms([extra] as Array[AbilityUpgradeEffect], rapid_six, limits) / base,
		0.25,
		CLOSE_ENOUGH
	)


func _cooldown_ms(
	upgrades: Array[AbilityUpgradeEffect],
	rune_effects: Array[AbilityUpgradeEffect],
	limits: UpgradeLimits
) -> float:
	return (
		AbilityStats
		. compute(
			AbilityStatsFixture.build_fireball(),
			AbilityStatsFixture.build_baseline_stats(),
			upgrades,
			limits,
			rune_effects
		)
		. cooldown_ms
	)
