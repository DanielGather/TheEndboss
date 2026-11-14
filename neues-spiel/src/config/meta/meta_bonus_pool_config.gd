class_name MetaBonusPoolConfig
extends Resource
## Die Boni, auf die Meilenstein-Punkte verteilt werden (PRD Account-Meilensteine 4.3), in der
## Reihenfolge der Anzeige. Erweiterbar: ein weiterer Eintrag ist ein weiterer Bonus.

## Die Boni, je Charakterwert höchstens einer.
@export var bonuses: Array[MetaBonusDef] = []


## Der Bonus dieses Werts, oder `null`.
func get_bonus(stat: Stats.StatKey) -> MetaBonusDef:
	for bonus in bonuses:
		if bonus != null and bonus.stat == stat:
			return bonus
	return null


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if bonuses.is_empty():
		problems.append("bonuses ist leer.")
	var seen: Dictionary[Stats.StatKey, bool] = {}
	for index in bonuses.size():
		var bonus := bonuses[index]
		if bonus == null:
			problems.append("bonuses[%d] fehlt." % index)
			continue
		for problem in bonus.validate():
			problems.append("bonuses[%d]: %s" % [index, problem])
		if seen.has(bonus.stat):
			problems.append(
				"bonuses[%d]: stat %s kommt doppelt vor." % [index, Stats.get_key_name(bonus.stat)]
			)
		seen[bonus.stat] = true
	return problems
