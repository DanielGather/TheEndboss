extends GutTest

# Neu (PRD Karten, Builds und Entwicklungen 9.2, Etappe B2): Die vier Zauberkarten von
# Pulsschlag, Frostlanze, Glutstrahl, Glutgeistern und Runenmine. Jede ist eine Karte des
# Zauberplatzes (Kartenpool SPELL, Seltenheit Normal, höchstens 3 Wahlen), gilt nur für ihren
# Zauber und tut, was der PRD nennt (Zahlen aus der Tabelle 9.2).

const ABILITIES_PATH: String = "res://src/config/dungeon/dungeon_abilities.tres"

## Je Zauber: Geltung und die IDs seiner vier Karten.
const CARDS: Dictionary = {
	AbilityUpgradeOption.Scope.PULSE: ["pulse_force", "pulse_width", "pulse_beat", "pulse_glow"],
	AbilityUpgradeOption.Scope.FROST_LANCE:
	["lance_ice_tip", "lance_twin_lance", "lance_cold_breath", "lance_ice_drill"],
	AbilityUpgradeOption.Scope.EMBER_BEAM:
	["beam_heat", "beam_far_beam", "beam_preglow", "beam_glow"],
	AbilityUpgradeOption.Scope.EMBER_SPIRITS:
	["spirits_ember_bite", "spirits_spirit_call", "spirits_hunting_drive", "spirits_ember_life"],
	AbilityUpgradeOption.Scope.RUNE_MINE:
	["mine_blast_force", "mine_rune_supply", "mine_arming", "mine_blast_radius"],
}

var _abilities: DungeonAbilitiesConfig


func before_all() -> void:
	_abilities = load(ABILITIES_PATH) as DungeonAbilitiesConfig


func _option(option_id: String) -> AbilityUpgradeOption:
	var option := _abilities.get_upgrade(option_id)
	assert_not_null(option, option_id)
	return option


func _tally(option_id: String) -> AbilityEffectTally:
	return AbilityEffectTally.from_effects(
		[_option(option_id).effect] as Array[AbilityUpgradeEffect]
	)


func test_every_spell_has_four_spell_cards() -> void:
	for scope: AbilityUpgradeOption.Scope in CARDS:
		for option_id: String in CARDS[scope]:
			var option := _option(option_id)
			assert_eq(option.scope, scope, option_id)
			assert_eq(option.card_pool, AbilityUpgradeOption.CardPool.SPELL, option_id)
			assert_eq(option.rarity, UpgradeRarity.Rarity.COMMON, option_id)
			assert_eq(option.max_picks_per_run, 3, option_id)
			assert_false(option.description.is_empty(), option_id)


func test_the_first_card_of_each_spell_gives_twelve_percent_increased_damage() -> void:
	for scope: AbilityUpgradeOption.Scope in CARDS:
		var option_id: String = CARDS[scope][0]
		var effect := _option(option_id).effect as DamageBonusEffect
		assert_not_null(effect, option_id)
		assert_eq(effect.percent, 12.0, option_id)


func test_pulse_cards() -> void:
	assert_eq((_option("pulse_width").effect as AreaBonusEffect).percent, 10.0)
	assert_eq((_option("pulse_beat").effect as CooldownReductionEffect).percent, 8.0)
	assert_eq(_tally("pulse_glow").card_status_power_percent, 15.0)


func test_frost_lance_cards() -> void:
	assert_eq((_option("lance_twin_lance").effect as CardProjectilesEffect).count, 1)
	assert_eq(_tally("lance_cold_breath").lance_talents.chill_bonus_percent, 12.0)
	assert_eq((_option("lance_ice_drill").effect as PiercingEffect).additional_hits, 1)


func test_beam_cards() -> void:
	assert_eq(_tally("beam_far_beam").beam_talents.range_bonus_percent, 10.0)
	assert_almost_eq(_tally("beam_preglow").beam_shape.get_heat_rate(), 1.15, 0.0001)
	assert_eq(_tally("beam_glow").card_status_power_percent, 15.0)


func test_spirit_cards() -> void:
	assert_eq((_option("spirits_spirit_call").effect as PackEffect).extra_spirits, 1)
	assert_eq(_tally("spirits_hunting_drive").companion_shape.attack_speed_percent, 10.0)
	assert_eq(_tally("spirits_ember_life").spirit_talents.lifetime_bonus_percent, 15.0)


func test_mine_cards() -> void:
	assert_eq(_tally("mine_rune_supply").mine_talents.extra_mines, 1)
	assert_almost_eq(_tally("mine_arming").trap_shape.get_arm_factor(), 0.85, 0.0001)
	assert_eq((_option("mine_blast_radius").effect as AreaBonusEffect).percent, 10.0)


func test_status_power_cards_reach_the_hits_of_the_pulse() -> void:
	var plain := _pulse_stats([])
	var glowing := _pulse_stats([_option("pulse_glow").effect] as Array[AbilityUpgradeEffect])

	assert_almost_eq(glowing.status_power_bonus - plain.status_power_bonus, 0.15, 0.0001)


func test_status_power_of_the_card_adds_to_the_conversion_rune() -> void:
	var rune := ElementConversionEffect.new()
	rune.element = Element.Kind.FROST
	rune.status_power_bonus_percent = 20.0
	var effects: Array[AbilityUpgradeEffect] = [_option("pulse_glow").effect, rune]

	assert_almost_eq(_pulse_stats(effects).status_power_bonus, 0.35, 0.0001)


func test_arming_never_drops_below_a_tenth() -> void:
	var shape := TrapShape.new()
	shape.arm_time_percent = -200.0

	assert_almost_eq(shape.get_arm_factor(), 0.1, 0.0001)


func test_the_arm_time_card_needs_a_reduction() -> void:
	var card := SpellCardStatEffect.new()
	card.stat = SpellCardStatEffect.Stat.ARM_TIME
	card.percent = 10.0

	assert_false(card.validate().is_empty())


func test_every_card_text_names_its_value() -> void:
	var texts := UpgradeStrengthTexts.new()
	for option_id: String in ["pulse_glow", "beam_preglow", "mine_arming"]:
		var text := _option(option_id).effect.describe_strength(texts)
		assert_string_contains(text, "15", option_id)


func _pulse_stats(effects: Array[AbilityUpgradeEffect]) -> EffectiveAbilityStats:
	return AbilityStats.compute(
		_abilities.pulse, AbilityStatsFixture.build_baseline_stats(), effects, null, []
	)
