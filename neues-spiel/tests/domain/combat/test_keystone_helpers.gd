extends GutTest

# Neu (PRD Berufungen und Passivbaum 5.2, Etappe 6): die kleinen Bausteine der Schlüsselknoten.
# `SpreadDamage` (Kaltes Blut) verteilt Schaden gleichmäßig, `SpellEchoQueue` (Zauberecho) ruft den
# zweiten Wurf nach seiner Wartezeit, `ElementResonance` (Gleichklang) liest und setzt das Zeichen
# eines Ziels. Werte aus der echten `passive_tree.tres`.

const TREE_PATH: String = "res://src/config/meta/passive_tree.tres"
const TOLERANCE: float = 0.0001

var _resonance_rule: ElementResonanceRule


func before_all() -> void:
	var tree := load(TREE_PATH) as PassiveTreeConfig
	for keystone in tree.keystones:
		if keystone.id == &"gleichklang":
			_resonance_rule = keystone.bonus.rules[0] as ElementResonanceRule


func test_spread_damage_comes_evenly_and_ends() -> void:
	var spread := SpreadDamage.new()
	spread.add(40.0, 4000.0)
	spread.add(10.0, 1000.0)

	assert_almost_eq(spread.take_due(500.0), 5.0 + 5.0, TOLERANCE)
	assert_almost_eq(spread.get_pending(), 35.0 + 5.0, TOLERANCE)
	assert_almost_eq(spread.take_due(10000.0), 40.0, TOLERANCE, "nie mehr als der Rest")
	assert_eq(spread.take_due(1000.0), 0.0)


func test_the_echo_comes_after_its_delay() -> void:
	var queue := SpellEchoQueue.new()
	var calls: Array[int] = []
	queue.add(200.0, func() -> void: calls.append(1))

	queue.advance(150.0)
	assert_eq(calls.size(), 0)
	queue.advance(50.0)
	assert_eq(calls.size(), 1)
	queue.advance(1000.0)
	assert_eq(calls.size(), 1, "nur einmal")


func test_a_cleared_echo_never_comes() -> void:
	var queue := SpellEchoQueue.new()
	var calls: Array[int] = []
	queue.add(200.0, func() -> void: calls.append(1))

	queue.clear()
	queue.advance(1000.0)

	assert_eq(calls.size(), 0)
	assert_eq(queue.get_waiting_count(), 0)


func test_resonance_makes_other_elements_hit_harder_and_the_same_softer() -> void:
	var resonance := ElementResonance.create(_resonance_rule)
	var more := 1.0 + _resonance_rule.other_element_damage_percent / 100.0
	var less := 1.0 - _resonance_rule.same_element_resistance_percent / 100.0

	assert_eq(resonance.take_factor("1", Element.Kind.FIRE, 0.0), 1.0, "noch kein Zeichen")
	assert_almost_eq(resonance.take_factor("1", Element.Kind.LIGHTNING, 100.0), more, TOLERANCE)
	assert_almost_eq(resonance.take_factor("1", Element.Kind.LIGHTNING, 200.0), less, TOLERANCE)
	assert_almost_eq(resonance.take_factor("1", Element.Kind.FROST, 300.0), more, TOLERANCE)
	assert_eq(resonance.take_factor("2", Element.Kind.FIRE, 300.0), 1.0, "je Ziel")


func test_resonance_expires_and_ignores_hits_without_element() -> void:
	var resonance := ElementResonance.create(_resonance_rule)
	resonance.take_factor("1", Element.Kind.FIRE, 0.0)

	assert_eq(resonance.take_factor("1", Element.Kind.NONE, 100.0), 1.0)
	assert_almost_eq(
		resonance.take_factor("1", Element.Kind.LIGHTNING, 200.0),
		1.0 + _resonance_rule.other_element_damage_percent / 100.0,
		TOLERANCE,
		"ohne Element kein neues Zeichen"
	)
	assert_eq(
		resonance.take_factor("1", Element.Kind.FIRE, 200.0 + _resonance_rule.duration_ms),
		1.0,
		"abgelaufen"
	)


func test_without_the_rule_resonance_changes_nothing() -> void:
	var resonance := ElementResonance.create(null)
	resonance.take_factor("1", Element.Kind.FIRE, 0.0)

	assert_eq(resonance.take_factor("1", Element.Kind.LIGHTNING, 10.0), 1.0)
