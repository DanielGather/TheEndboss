extends GutTest

# Neu (Wunsch von Daniel, 30.11.2026): Der Charakter-Screen zeigt, woher der Schaden pro Treffer der
# Fertigkeit des Stabs kommt. Die Aufschlüsselung muss dieselbe Zahl ergeben wie der Kampf:
# `AbilityStats.compute` im Dungeon, `BossFireballBoost` im Boss-Kampf.
#
# Der Aufbau ist der aus Daniels Spielstand: Kupferstab des Lehrmeisters mit Schwere Glut Stufe 1
# (wirkt als Stufe 2: +45 %), Schlüsselknoten Scharfschütze (+16 %), ein kleiner Knoten
# Geschossschaden (+0,5 %), Talent Glutkraft (+10 %) und das Relikt Glutsplitter (Wurf 0,895 von
# 10 bis 20 % in Schritten von 1 %: +19 %). Zusammen +90,5 %; bei Angriffsschaden 1,21 trifft der
# Feuerball mit 1,21 mal 1,905 = 2,31 (gerundet), im Boss-Kampf ohne Talent und Relikt mit
# 1,21 mal 1,615 = 1,95.

const CLOSE_ENOUGH: float = 0.0001
const ATTACK_DAMAGE: float = 1.21
const PASSIVE_NODES: Array[String] = [
	"keystone:scharfschuetze",
	"meisterschuetze:small:3",
	"meisterschuetze:small:4",
	"meisterschuetze:small:5",
]

var _content: GameContent
var _ui: SkillDamageUiConfig


func before_all() -> void:
	_content = SaveFixture.load_content()
	_ui = SkillDamageUiConfig.new()


func _character() -> AbilityCharacterStats:
	return AbilityCharacterStats.create(
		ATTACK_DAMAGE, 0.05, 2.0, 0.0, 0.0, _content.character_config.attack_damage.default_value
	)


func _loadout(staff_id: String, runes: Array) -> StaffLoadout:
	var supports: Dictionary[int, SocketedRune] = {}
	for slot_index in runes.size():
		supports[slot_index] = SocketedRune.create(
			StringName(runes[slot_index][0]), runes[slot_index][1]
		)
	return (
		StaffLoadout.build(
			_content.get_item(staff_id) as StaffItemDef,
			ItemQuality.Tier.NORMAL,
			StaffRuneSet.create(&"fireball", supports),
			_content
		)
		as StaffLoadout
	)


func _fireball_tags() -> int:
	return _content.dungeon.abilities.get_ability_tags()[DungeonAbility.Id.FIREBALL]


func _passive_nodes() -> Array[PassiveNode]:
	return PassiveAllocation.find_nodes(
		PassiveTree.build(_content.passive_tree), PackedStringArray(PASSIVE_NODES)
	)


func _mastery_nodes() -> Array[MasteryNodeDef]:
	var chosen: Array[int] = [0, 0, 0]
	return MasteryCalc.chosen_nodes(
		AbilityMasteryProgress.create(&"fireball", 3402, chosen),
		_content.mastery.get_tree(&"fireball")
	)


func _relics() -> RelicEffectSet:
	var candidates: Array[ActiveRelic] = [
		ActiveRelic.create(
			_content.relics.get_relic("glutsplitter"), PackedFloat32Array([0.895]), "hat", true
		)
	]
	return RelicEffectSet.build(candidates)


func _sources(loadout: StaffLoadout) -> Array[SkillDamageSource]:
	var sources := SkillDamageSources.from_loadout(loadout, _ui)
	sources.append_array(
		SkillDamageSources.from_passive_nodes(_passive_nodes(), _fireball_tags(), _ui)
	)
	sources.append_array(SkillDamageSources.from_mastery_nodes(_mastery_nodes(), _ui))
	sources.append_array(SkillDamageSources.from_relics(_relics(), DungeonAbility.Id.FIREBALL, _ui))
	return sources


func _breakdown(loadout: StaffLoadout) -> SkillDamageBreakdown:
	return SkillDamageBreakdown.build(
		loadout.skill_rune.display_name,
		_content.dungeon.abilities.fireball,
		_character(),
		_sources(loadout),
		_content.dungeon.dungeon_config.upgrade_limits
	)


## Was im Boss-Kampf auf die Fertigkeit wirkt: Runen, dann die passenden Knoten des Passivbaums.
func _boss_effects(loadout: StaffLoadout) -> Array[AbilityUpgradeEffect]:
	var effects: Array[AbilityUpgradeEffect] = loadout.effects.duplicate()
	for node in _passive_nodes():
		effects.append_array(AbilityStats.filter_by_tags(node.effects, _fireball_tags()))
	return effects


## Der Treffer, wie ihn der Dungeon rechnet: Runen, Passivbaum und Talente vor dem Relikt.
func _dungeon_hit_of_the_fight(loadout: StaffLoadout) -> float:
	var mastery_effects := _boss_effects(loadout)
	for node in _mastery_nodes():
		mastery_effects.append_array(node.effects)
	var modifiers := RunModifiersBuilder.build({}, _content.consumables, _relics())
	var relic_effects: Array[AbilityUpgradeEffect] = [
		modifiers.get_damage_effects()[DungeonAbility.Id.FIREBALL]
	]
	return (
		AbilityStats
		. compute(
			_content.dungeon.abilities.fireball,
			_character(),
			relic_effects,
			_content.dungeon.dungeon_config.upgrade_limits,
			mastery_effects
		)
		. damage_per_hit
	)


func test_every_source_of_the_build_is_listed_with_its_bonus() -> void:
	var breakdown := _breakdown(_loadout("copper_staff", [["heavy_ember", 1]]))

	var listed: Dictionary[String, float] = {}
	for source in breakdown.sources:
		listed[source.label] = source.damage_percent
	assert_eq(
		listed.keys(),
		[
			"Rune Schwere Glut (Stufe 1, wirkt als Stufe 2)",
			"Passivbaum: Scharfschütze",
			"Passivbaum: Geschossschaden",
			"Talent: Glutkraft",
			"Relikt: Glutsplitter",
		]
	)
	assert_almost_eq(listed["Rune Schwere Glut (Stufe 1, wirkt als Stufe 2)"], 45.0, CLOSE_ENOUGH)
	assert_almost_eq(listed["Passivbaum: Scharfschütze"], 16.0, CLOSE_ENOUGH)
	assert_almost_eq(listed["Passivbaum: Geschossschaden"], 0.5, CLOSE_ENOUGH)
	assert_almost_eq(listed["Talent: Glutkraft"], 10.0, CLOSE_ENOUGH)
	assert_almost_eq(listed["Relikt: Glutsplitter"], 19.0, CLOSE_ENOUGH)
	assert_almost_eq(breakdown.get_damage_percent(true), 90.5, CLOSE_ENOUGH)


func test_the_dungeon_hit_is_the_hit_of_the_fight() -> void:
	var loadout := _loadout("copper_staff", [["heavy_ember", 1]])

	var breakdown := _breakdown(loadout)

	assert_almost_eq(breakdown.get_dungeon_hit(), ATTACK_DAMAGE * 1.905, CLOSE_ENOUGH)
	assert_almost_eq(breakdown.get_dungeon_hit(), _dungeon_hit_of_the_fight(loadout), CLOSE_ENOUGH)


func test_the_boss_hit_leaves_out_talents_and_relics() -> void:
	var loadout := _loadout("copper_staff", [["heavy_ember", 1]])

	var breakdown := _breakdown(loadout)

	var boost := BossFireballBoost.from_effects(
		_boss_effects(loadout), _content.dungeon.dungeon_config.upgrade_limits
	)
	assert_almost_eq(breakdown.get_boss_hit(), ATTACK_DAMAGE * 1.615, CLOSE_ENOUGH)
	assert_almost_eq(breakdown.get_boss_hit(), ATTACK_DAMAGE * boost.damage_factor, CLOSE_ENOUGH)
	assert_almost_eq(breakdown.get_damage_percent(false), 61.5, CLOSE_ENOUGH)


func test_the_price_of_a_rune_multiplies_and_matches_the_fight() -> void:
	# Mehrfachprojektile nimmt jedem Geschoss einen Anteil vom Schaden (der Preis aus der Config).
	var loadout := _loadout("iron_staff_volley", [["multi_projectile", 1], ["heavy_ember", 1]])
	var price_percent := (
		_content.runes.get_support_rune(&"multi_projectile").get_damage_cost_percent(1)
	)

	var breakdown := _breakdown(loadout)

	assert_gt(price_percent, 0.0, "die Rune hat einen Schadens-Preis")
	assert_almost_eq(breakdown.sources[0].price_factor, 1.0 - price_percent / 100.0, CLOSE_ENOUGH)
	assert_almost_eq(breakdown.get_dungeon_hit(), _dungeon_hit_of_the_fight(loadout), CLOSE_ENOUGH)


func test_a_rune_in_a_staff_without_level_bonus_keeps_its_level() -> void:
	var breakdown := _breakdown(_loadout("iron_staff_volley", [["heavy_ember", 1]]))

	assert_eq(breakdown.sources[0].label, "Rune Schwere Glut (Stufe 1)")
	assert_almost_eq(breakdown.sources[0].damage_percent, 30.0, CLOSE_ENOUGH)


func test_the_trait_of_the_staff_is_a_source_of_its_own() -> void:
	# Die Salve gibt ihren Schüssen mehr Schaden (der Wert aus der Config der Eigenschaft).
	var loadout := _loadout("iron_staff_volley", [["heavy_ember", 1]])
	var volley := loadout.staff.staff_trait as StaffTraitVolley

	var breakdown := _breakdown(loadout)

	assert_eq(breakdown.sources[1].label, "Stabeigenschaft: Salve")
	assert_almost_eq(breakdown.sources[1].damage_percent, volley.damage_bonus_percent, CLOSE_ENOUGH)
	assert_almost_eq(breakdown.get_dungeon_hit(), _dungeon_hit_of_the_fight(loadout), CLOSE_ENOUGH)


func test_cards_of_the_run_add_flat_damage_before_the_scaling() -> void:
	# (1 + 0,5 Grundschaden) mal Angriffsschaden 1,21, ohne weitere Quellen.
	var cards: Array[SkillDamageSource] = [SkillDamageSource.create("Karten", 0.0, 0.5, 1.0, true)]

	var breakdown := SkillDamageBreakdown.build(
		"Feuerball", _content.dungeon.abilities.fireball, _character(), cards
	)

	assert_almost_eq(breakdown.get_dungeon_hit(), 1.5 * ATTACK_DAMAGE, CLOSE_ENOUGH)
	assert_almost_eq(breakdown.get_boss_hit(), ATTACK_DAMAGE, CLOSE_ENOUGH)


func test_sources_without_damage_are_left_out() -> void:
	# Die Talente Versengen und Zunder ändern den Treffer selbst nicht: Sie stehen nicht in der Liste.
	var breakdown := _breakdown(_loadout("novice_staff", []))

	for source in breakdown.sources:
		assert_true(source.has_damage(), source.label)
		assert_ne(source.label, "Talent: Versengen")


## Neu (Fehler 05.12., Daniel): Im Boss-Kampf multipliziert jeder Zauber den Schaden mit seinem
## `base_damage_factor` (Frostlanze 2,2, Kettenblitz 0,8, Pulsschlag 1,3, Runenmine 2,5,
## Glutgeister 0,6, Glutstrahl 0,22, Feuerball 1). Das Panel rechnete nur Angriffsschaden mal
## Zuschläge; das stimmte nur für den Feuerball.
func _plain_breakdown(ability_id: DungeonAbility.Id) -> SkillDamageBreakdown:
	return SkillDamageBreakdown.build(
		"Zauber",
		_content.dungeon.abilities.get_start_spell_def(ability_id),
		_character(),
		[] as Array[SkillDamageSource]
	)


func test_the_boss_hit_of_every_spell_carries_its_own_factor() -> void:
	var abilities := _content.dungeon.abilities
	for ability_id: DungeonAbility.Id in [
		DungeonAbility.Id.FIREBALL,
		DungeonAbility.Id.CHAIN_LIGHTNING,
		DungeonAbility.Id.PULSE,
		DungeonAbility.Id.FROST_LANCE,
		DungeonAbility.Id.EMBER_BEAM,
		DungeonAbility.Id.EMBER_SPIRITS,
		DungeonAbility.Id.RUNE_MINE,
	]:
		var factor := abilities.get_start_spell_def(ability_id).base_damage_factor
		assert_almost_eq(
			_plain_breakdown(ability_id).get_boss_hit(),
			ATTACK_DAMAGE * factor,
			CLOSE_ENOUGH,
			str(ability_id)
		)


func test_the_boss_hit_of_the_lance_is_the_hit_of_the_fight() -> void:
	var lance := _content.dungeon.abilities.frost_lance
	var boost := BossFireballBoost.from_effects([], null, 0.0, Element.Kind.FROST)
	FrostLanceArenaSpell.apply_lance(boost, lance)
	var stats := SpellCombatStats.create(ATTACK_DAMAGE, 0.0, 2.0, 0.0)

	assert_almost_eq(
		_plain_breakdown(DungeonAbility.Id.FROST_LANCE).get_boss_hit(),
		boost.apply_to_stats(stats).damage,
		CLOSE_ENOUGH
	)
	assert_almost_eq(
		_plain_breakdown(DungeonAbility.Id.FROST_LANCE).get_boss_hit(), ATTACK_DAMAGE * 2.2, 0.001
	)


func test_the_boss_hit_of_the_pulse_is_the_hit_of_the_fight() -> void:
	var pulse := _content.dungeon.abilities.pulse
	var spell := PulseArenaSpell.create(
		pulse, BossFireballBoost.from_effects([], null, 0.0, Element.Kind.FIRE)
	)
	var boss := CombatTarget.create(
		0, CircleHitbox.create(Vector2.ZERO, 40.0), CombatTarget.Kind.BOSS
	)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5

	var impacts := spell.strike(
		Vector2.ZERO,
		Vector2(900.0, 0.0),
		[boss] as Array[CombatTarget],
		SpellCombatStats.create(ATTACK_DAMAGE, 0.0, 2.0, 0.0),
		rng
	)

	assert_eq(impacts.size(), 1)
	assert_almost_eq(
		_plain_breakdown(DungeonAbility.Id.PULSE).get_boss_hit(),
		impacts[0].damage_roll.damage,
		CLOSE_ENOUGH
	)


func test_the_dungeon_hit_of_every_spell_is_the_hit_of_the_fight() -> void:
	var abilities := _content.dungeon.abilities
	for ability_id: DungeonAbility.Id in [
		DungeonAbility.Id.FIREBALL,
		DungeonAbility.Id.CHAIN_LIGHTNING,
		DungeonAbility.Id.PULSE,
		DungeonAbility.Id.FROST_LANCE,
		DungeonAbility.Id.EMBER_BEAM,
		DungeonAbility.Id.EMBER_SPIRITS,
		DungeonAbility.Id.RUNE_MINE,
	]:
		var fight := AbilityStats.compute(
			abilities.get_start_spell_def(ability_id),
			_character(),
			[] as Array[AbilityUpgradeEffect],
			_content.dungeon.dungeon_config.upgrade_limits,
			[] as Array[AbilityUpgradeEffect]
		)
		assert_almost_eq(
			_plain_breakdown(ability_id).get_dungeon_hit(),
			fight.damage_per_hit,
			CLOSE_ENOUGH,
			str(ability_id)
		)
