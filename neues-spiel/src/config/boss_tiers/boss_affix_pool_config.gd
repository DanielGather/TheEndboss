class_name BossAffixPoolConfig
extends Resource
## Alle Boss-Affixe (PRD Balancing-Leiter 7.2). Die Stufen der Bosse nennen sie über ihre ID. Eine
## Instanz in `GameContent.boss_affixes`.

@export_group("Affixe")
## Die Affixe; jede ID nur einmal.
@export var affixes: Array[BossAffixDef] = []


## Das Affix mit dieser ID, oder null.
func get_affix(affix_id: String) -> BossAffixDef:
	for affix in affixes:
		if affix != null and affix.id == affix_id:
			return affix
	return null


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	var seen_ids: Dictionary[String, bool] = {}
	for affix_index in affixes.size():
		var affix := affixes[affix_index]
		if affix == null:
			problems.append("affixes[%d] fehlt." % affix_index)
			continue
		for affix_problem in affix.validate():
			problems.append("affixes[%d]: %s" % [affix_index, affix_problem])
		if seen_ids.has(affix.id):
			problems.append('Affix-ID "%s" kommt mehrfach vor.' % affix.id)
		seen_ids[affix.id] = true
	return problems
