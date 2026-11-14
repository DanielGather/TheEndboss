extends GutTest

# Neu (PRD Balancing-Leiter 7): Eine Boss-Stufe ändert den Kampf über ihre Kurven mal die Schalter
# ihrer Affixe; die Zielstärke wächst mit Kurven und Affix-Gewichten; offen ist jeweils eine Stufe
# über der höchsten geschafften. Echter Inhalt: Warlock Stufe 3 = Gepanzert (Leben x1,4, Gewicht
# 1,18) und Wütend (Schaden x1,25, Gewicht 1,12), Leben-Kurve 1,15, Schaden-Kurve 1,08, Tempo
# +0,03 je Stufe, Zielstärke Stufe 1: 150.

var _content: GameContent
var _warlock: BossTierConfig


func before_all() -> void:
	_content = SaveFixture.load_content()
	_warlock = _content.get_boss_encounter("warlock").tiers


func _affix(hp: float, enrage_after: float, enrage_percent: float) -> BossAffixDef:
	var affix := BossAffixDef.new()
	affix.target_hp_multiplier = hp
	affix.enrage_after_s = enrage_after
	affix.enrage_damage_percent_per_s = enrage_percent
	return affix


func test_tier_one_changes_nothing() -> void:
	var modifiers := BossTierCalc.compute_modifiers(_warlock, 1, _content.boss_affixes)

	assert_eq(modifiers.target_hp_multiplier, 1.0)
	assert_eq(modifiers.damage_multiplier, 1.0)
	assert_eq(modifiers.speed_multiplier, 1.0)
	assert_eq(modifiers.affixes.size(), 0)


func test_a_higher_tier_multiplies_its_curves_with_its_affixes() -> void:
	var modifiers := BossTierCalc.compute_modifiers(_warlock, 3, _content.boss_affixes)

	assert_almost_eq(modifiers.target_hp_multiplier, 1.15 * 1.15 * 1.4, 0.0001)
	assert_almost_eq(modifiers.damage_multiplier, 1.08 * 1.08 * 1.25, 0.0001)
	assert_almost_eq(modifiers.speed_multiplier, 1.06, 0.0001)
	assert_eq(
		modifiers.affixes.map(func(affix: BossAffixDef) -> String: return affix.id),
		["armored", "furious"]
	)


func test_outside_the_tiers_nothing_changes() -> void:
	for tier: int in [0, 5]:
		var modifiers := BossTierCalc.compute_modifiers(_warlock, tier, _content.boss_affixes)
		assert_eq(modifiers.target_hp_multiplier, 1.0, "Stufe %d" % tier)


func test_several_enrage_timers_start_early_and_rise_steeply() -> void:
	var affixes: Array[BossAffixDef] = [_affix(1.0, 90.0, 2.0), _affix(2.0, 60.0, 1.0)]

	var modifiers := BossTierModifiers.create(1.0, 1.5, 1.0, affixes)

	assert_eq(modifiers.target_hp_multiplier, 2.0)
	assert_eq(modifiers.enrage_after_s, 60.0)
	assert_eq(modifiers.enrage_damage_percent_per_s, 2.0)
	assert_eq(modifiers.get_damage_multiplier_at(60.0), 1.5, "bis zum Beginn ohne Wut")
	assert_almost_eq(modifiers.get_damage_multiplier_at(70.0), 1.5 * 1.2, 0.0001)


func test_without_enrage_the_damage_stays_the_same() -> void:
	var modifiers := BossTierModifiers.create(1.0, 1.3, 1.0, [] as Array[BossAffixDef])

	assert_eq(modifiers.get_damage_multiplier_at(1000.0), 1.3)


func test_the_target_power_grows_with_curves_and_affix_weights() -> void:
	assert_eq(BossTierCalc.compute_recommended_power(_warlock, 1, _content.boss_affixes), 150.0)
	assert_almost_eq(
		BossTierCalc.compute_recommended_power(_warlock, 3, _content.boss_affixes),
		150.0 * sqrt(1.15 * 1.15 * 1.08 * 1.08) * 1.18 * 1.12,
		0.001
	)


func test_one_tier_above_the_highest_cleared_is_open() -> void:
	assert_eq(BossTierCalc.get_highest_unlocked_tier(_warlock, 0), 1)
	assert_eq(BossTierCalc.get_highest_unlocked_tier(_warlock, 2), 3)
	assert_eq(BossTierCalc.get_highest_unlocked_tier(_warlock, 4), 4, "höchstens die letzte")
