class_name PityRulesConfig
extends Resource
## Alle Regeln des Pech-Ausgleichs (PRD_Beute_Fortschrittskette 5), in
## `res://src/config/loot/pity_rules.tres`. Der Zustand dazu ist `PityState`.

## Die Regeln; jeder Schlüssel einmal.
@export var rules: Array[PityRuleDef] = []


## Die Regel mit diesem Schlüssel, oder `null`.
func find_rule(rule_key: String) -> PityRuleDef:
	for rule in rules:
		if rule != null and rule.key == rule_key:
			return rule
	return null


## Prüft sich selbst (Regel 8): jede Regel mit Index (`rules[1]: …`), Schlüssel eindeutig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	var seen_keys: Dictionary[String, bool] = {}
	for index in rules.size():
		var prefix := "rules[%d]: " % index
		var rule := rules[index]
		if rule == null:
			problems.append(prefix + "fehlt.")
			continue
		for problem in rule.validate():
			problems.append(prefix + problem)
		if seen_keys.has(rule.key):
			problems.append(prefix + "key %s gibt es schon." % rule.key)
		seen_keys[rule.key] = true
	return problems
