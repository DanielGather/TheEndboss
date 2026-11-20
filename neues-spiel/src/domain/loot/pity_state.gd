class_name PityState
extends RefCounted
## Der Stand des Pech-Ausgleichs (PRD_Beute_Fortschrittskette 5): Fehlversuche je Schlüssel einer
## Regel (`PityRulesConfig`). Nach `guarantee_after` Fehlversuchen ist der nächste Versuch fällig
## (`is_due`), ein Treffer setzt den Zähler auf 0. Im Spielstand stehen nur die Zähler der Regeln
## mit `persistent` (`get_persistent_misses`); gespeicherte Zähler einer Regel, die es nicht mehr
## gibt, verfallen beim Anlegen. Ein Schlüssel ohne Regel ist ein Datenfehler und wird geloggt.
## Zustand eines Laufs; der Spielstand wird erst am Ende gebucht.

var _rules: PityRulesConfig
var _misses: Dictionary[String, int] = {}


## Ein Stand nach diesen Regeln, beginnend mit den gespeicherten Fehlversuchen (unverändert).
static func create(rules: PityRulesConfig, saved_misses: Dictionary[String, int] = {}) -> PityState:
	var state := PityState.new()
	state._rules = rules
	for rule_key in saved_misses:
		if rules.find_rule(rule_key) != null:
			state._misses[rule_key] = saved_misses[rule_key]
	return state


## Fehlversuche seit dem letzten Treffer (0 ohne Versuch).
func get_misses(rule_key: String) -> int:
	return _misses.get(rule_key, 0)


## Ist der nächste Versuch garantiert? Bei einem Schlüssel ohne Regel nie.
func is_due(rule_key: String) -> bool:
	var rule := _find_rule_or_log(rule_key)
	return rule != null and get_misses(rule_key) >= rule.guarantee_after


## Ein Versuch: ein Treffer setzt auf 0, ein Fehlversuch zählt hoch.
func record_attempt(rule_key: String, is_hit: bool) -> void:
	if _find_rule_or_log(rule_key) == null:
		return
	_misses[rule_key] = 0 if is_hit else get_misses(rule_key) + 1


## Setzt alle Zähler auf 0 (Dev-Werkzeug, PRD_Beute_Fortschrittskette 15).
func reset_all() -> void:
	for rule_key in _misses:
		_misses[rule_key] = 0


## Die Zähler für den Spielstand: nur Regeln mit `persistent`. Eine Kopie.
func get_persistent_misses() -> Dictionary[String, int]:
	var persistent_misses: Dictionary[String, int] = {}
	for rule_key in _misses:
		if _rules.find_rule(rule_key).persistent:
			persistent_misses[rule_key] = _misses[rule_key]
	return persistent_misses


func _find_rule_or_log(rule_key: String) -> PityRuleDef:
	var rule := _rules.find_rule(rule_key)
	if rule == null:
		push_error("%s: Pech-Ausgleich %s" % [ErrorCodes.LOOT_UNKNOWN_PITY_KEY, rule_key])
	return rule
