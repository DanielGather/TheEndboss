class_name LifestealBudget
extends RefCounted
## Das Heilbudget für Lebensraub (PRD Fähigkeiten-Upgrades 10.2): Es füllt sich mit der Zeit um
## `max_heal_per_sec_ratio` des maximalen Lebens pro Sekunde, höchstens bis zu einer Sekunde im
## Vorrat, und ist zu Beginn voll. Jede Heilung zieht davon ab; ist es leer, heilt Lebensraub
## nicht. Zustand eines Laufs.

var _budget: float = INF


## Füllt das Budget um die Zeit `delta_ms` (Millisekunden) auf. Beim ersten Aufruf wird es voll.
func refill(delta_ms: float, max_hp: float, rules: LifestealRules) -> void:
	var capacity := max_hp * rules.max_heal_per_sec_ratio
	if _budget == INF:
		_budget = capacity
		return
	_budget = minf(capacity, _budget + capacity * delta_ms / 1000.0)


## Die Heilung durch diesen Treffer (schon vom Budget abgezogen). Ohne Lebensraub-Regel (`enabled`
## aus) und vor dem ersten `refill` nichts.
func take_heal_for_hit(
	damage: float, lifesteal: float, coefficient: float, rules: LifestealRules
) -> float:
	if not rules.enabled or _budget == INF:
		return 0.0
	var result := LifestealCalc.heal_for_hit(damage, lifesteal, coefficient, _budget)
	_budget = result.budget_left
	return result.heal


## Gibt Budget zurück, das nicht verheilt wurde (Heilungsreduktion, volles Leben): Das Budget sinkt
## nur um die tatsächliche Heilung. Höchstens bis zum Vorrat von einer Sekunde.
func give_back(amount: float, max_hp: float, rules: LifestealRules) -> void:
	if _budget == INF or amount <= 0.0:
		return
	_budget = minf(max_hp * rules.max_heal_per_sec_ratio, _budget + amount)


## Was gerade im Budget ist (für die Anzeige im Dev-Panel); vor dem ersten `refill` 0.
func get_budget() -> float:
	return 0.0 if _budget == INF else _budget
