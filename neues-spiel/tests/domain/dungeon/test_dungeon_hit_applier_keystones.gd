extends GutTest

# Neu (PRD Berufungen und Passivbaum 5.2, Etappe 6): die Schlüsselknoten an den Treffern im Dungeon
# über `DungeonHitApplier.attach_player`. Gleichklang: ein anderes Element trifft einen gezeichneten
# Gegner härter, dasselbe schwächer; Takte zeichnen nicht und bleiben unverändert. Am Abgrund und
# Reine Lehre geben mehr Schaden je Treffer. Werte aus der echten `passive_tree.tres`.
# PRD Zauber, Auslöser, Runenwörter 4.9 (Etappe 7): Herdenführer verdoppelt die Treffer der
# Glutgeister und schwächt alle anderen um 70 %; Takte bleiben unverändert.

const CONTENT_PATH: String = "res://src/config/dungeon/dungeon_content.tres"
const TREE_PATH: String = "res://src/config/meta/passive_tree.tres"
const TOLERANCE: float = 0.0001
const ENEMY_HP: float = 100000.0

var _content: DungeonContent
var _tree: PassiveTreeConfig
var _horde: EnemyHorde
var _applier: DungeonHitApplier
var _run: DungeonRun
var _unlocked: UnlockedAbilities
var _rng: RandomNumberGenerator


func before_all() -> void:
	_content = load(CONTENT_PATH) as DungeonContent
	_tree = load(TREE_PATH) as PassiveTreeConfig


func before_each() -> void:
	_horde = EnemyHorde.new()
	var budget := LifestealBudget.new()
	budget.refill(0.0, 1000000.0, _content.lifesteal_rules)
	_applier = DungeonHitApplier.create(_horde, HitNumberDisplay.new(), budget, _content)
	_run = DungeonRun.create(
		DungeonConfigFixture.build_config(), DungeonConfigFixture.build_dungeon(), 1200.0
	)
	_unlocked = UnlockedAbilities.create(_content.abilities, UpgradeLimits.new())
	_rng = RandomNumberGenerator.new()
	_rng.seed = 7


func _rule_of(keystone_id: StringName) -> PassiveRuleDef:
	for keystone in _tree.keystones:
		if keystone.id == keystone_id:
			return keystone.bonus.rules[0]
	return null


func _attach(keystone_ids: Array[StringName], empty_slots: int = 0) -> void:
	var rules: Array[PassiveRuleDef] = []
	for keystone_id in keystone_ids:
		rules.append(_rule_of(keystone_id))
	_applier.attach_player(
		PlayerVitals.create(100.0, null, CharacterRules.create(rules, empty_slots))
	)


func _spawn() -> DungeonEnemy:
	var enemy_def := EnemyFixture.build_melee()
	enemy_def.hp = ENEMY_HP
	enemy_def.resistances = ElementResistances.create(0.0, 0.0, 0.0)
	var enemy := _horde.spawn(enemy_def, Vector2(500.0, 500.0), _rng)
	enemy.has_entered_world = true
	return enemy


## Schaden eines Treffers mit diesem Element (ohne Zustand: die Zustände würden später mitzählen).
func _damage_of(
	enemy: DungeonEnemy, kind: Element.Kind, is_burn: bool = false, source: StringName = &"firewave"
) -> float:
	var before := enemy.hp
	var hit := AbilityHit.create(str(enemy.id), 100.0)
	hit.element = kind
	hit.is_burn = is_burn
	hit.source_ability_id = source
	_applier.apply(
		[hit] as Array[AbilityHit],
		Vector2(2500.0, 1500.0),
		AbilityCharacterStats.create(1.0, 0.0, 2.0, 0.0, 0.0, 1.0),
		_unlocked,
		_run
	)
	return before - enemy.hp


func test_accord_makes_the_other_elements_hit_harder_and_the_same_softer() -> void:
	_attach([&"gleichklang"])
	var enemy := _spawn()
	var rule := _rule_of(&"gleichklang") as ElementResonanceRule
	var more := 100.0 * (1.0 + rule.other_element_damage_percent / 100.0)
	var less := 100.0 * (1.0 - rule.same_element_resistance_percent / 100.0)

	assert_almost_eq(_damage_of(enemy, Element.Kind.NONE), 100.0, TOLERANCE)
	assert_almost_eq(_damage_of(enemy, Element.Kind.FIRE), 100.0, TOLERANCE, "erstes Zeichen")
	assert_almost_eq(_damage_of(enemy, Element.Kind.FIRE), less, TOLERANCE)
	var shocked := _damage_of(enemy, Element.Kind.LIGHTNING)
	assert_almost_eq(shocked, more, TOLERANCE)


func test_accord_leaves_ticks_alone() -> void:
	_attach([&"gleichklang"])
	var enemy := _spawn()
	_damage_of(enemy, Element.Kind.LIGHTNING)

	assert_almost_eq(_damage_of(enemy, Element.Kind.FIRE, true), 100.0, TOLERANCE)


func test_at_the_abyss_and_pure_teaching_raise_each_hit() -> void:
	_attach([&"am_abgrund", &"reine_lehre"], 2)
	var enemy := _spawn()
	var abyss := _rule_of(&"am_abgrund") as LifeCapRule
	var pure := _rule_of(&"reine_lehre") as EmptySlotDamageRule

	var damage := _damage_of(enemy, Element.Kind.NONE)

	var percent := abyss.damage_percent + 2.0 * pure.damage_percent_per_empty_slot
	assert_almost_eq(damage, 100.0 * (1.0 + percent / 100.0), TOLERANCE)


func test_the_herd_leader_doubles_the_spirits_and_weakens_every_other_hit() -> void:
	_attach([&"herdenfuehrer"])
	var enemy := _spawn()
	var rule := _rule_of(&"herdenfuehrer") as CompanionLeaderRule
	var spirits := AbilityHit.SOURCE_EMBER_SPIRITS

	var spirit_damage := _damage_of(enemy, Element.Kind.NONE, false, spirits)
	assert_almost_eq(spirit_damage, 100.0 * rule.get_damage_factor(true), TOLERANCE)
	assert_almost_eq(spirit_damage, 200.0, TOLERANCE)
	assert_almost_eq(_damage_of(enemy, Element.Kind.NONE), 30.0, TOLERANCE, "Feuerwelle")
	var fireball := _damage_of(enemy, Element.Kind.NONE, false, AbilityHit.SOURCE_FIREBALL)
	assert_almost_eq(fireball, 30.0, TOLERANCE)
	assert_almost_eq(_damage_of(enemy, Element.Kind.FIRE, true), 100.0, TOLERANCE, "Takte bleiben")
