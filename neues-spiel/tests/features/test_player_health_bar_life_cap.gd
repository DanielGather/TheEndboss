extends GutTest
## Neu (PRD Berufungen und Passivbaum F4, Etappe 6): Mit dem Schlüsselknoten Am Abgrund zeigt die
## Lebensleiste über der Figur die Grenze des Lebens als eigene Marke (der Rest dahinter ist
## abgedunkelt); ohne den Knoten gibt es keine Marke.

const BAR_SCENE: PackedScene = preload("res://src/features/boss_arena/player_health_bar.tscn")
const PLAYER_SCENE: PackedScene = preload("res://src/features/player/player_character.tscn")
const COMBAT_CONFIG_PATH: String = "res://src/config/player_combat_config.tres"
const TREE_PATH: String = "res://src/config/meta/passive_tree.tres"
const TOLERANCE: float = 0.0001

var _bar: PlayerHealthBar = null
var _player: PlayerCharacter = null
var _combat: PlayerCombatConfig = null


func before_each() -> void:
	_combat = load(COMBAT_CONFIG_PATH) as PlayerCombatConfig
	_player = PLAYER_SCENE.instantiate() as PlayerCharacter
	add_child_autofree(_player)
	_bar = BAR_SCENE.instantiate() as PlayerHealthBar
	add_child_autofree(_bar)
	_bar.setup(_combat.boss_fight_health_bar)


func _abyss() -> LifeCapRule:
	for keystone in (load(TREE_PATH) as PassiveTreeConfig).keystones:
		if keystone.id == &"am_abgrund":
			return keystone.bonus.rules[0] as LifeCapRule
	return null


func test_at_the_abyss_the_bar_marks_the_cap() -> void:
	var rule := _abyss()
	var rules := CharacterRules.create([rule] as Array[PassiveRuleDef])
	var vitals := PlayerVitals.create(100.0, _combat.barrier, rules)

	_bar.follow(_player, vitals)

	var bar_rect := _bar.get_bar_rect()
	var blocked := _bar.get_life_cap_rect()
	assert_almost_eq(
		blocked.position.x, bar_rect.position.x + bar_rect.size.x * rule.get_cap_ratio(), TOLERANCE
	)
	assert_almost_eq(blocked.end.x, bar_rect.end.x, TOLERANCE)
	assert_almost_eq(
		_bar.get_fraction(), rule.get_cap_ratio(), TOLERANCE, "die Füllung reicht bis dort"
	)


func test_without_the_keystone_there_is_no_mark() -> void:
	_bar.follow(_player, PlayerVitals.create(100.0, _combat.barrier))

	assert_false(_bar.get_life_cap_rect().has_area())
