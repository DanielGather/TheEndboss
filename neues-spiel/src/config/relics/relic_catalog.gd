class_name RelicCatalog
extends Resource
## Alle Relikte (PRD_Sockel_Praegen 4.1) und ihre Darstellung. Ob eine ID zugleich ein Item oder
## Verbrauchsgut ist, prüft `GameContent`.

## Die Relikte in der Reihenfolge des Regeln-Fensters.
@export var relics: Array[RelicDef] = []
## Farben, Stufen-Namen und Texte der Relikte.
@export var visual: RelicVisualConfig
## Die festen Werte der Relikt-Verhalten im Dungeon.
@export var run_config: RelicRunConfig

var _items: Dictionary[String, RelicItemDef] = {}


## Das Relikt mit dieser ID, oder `null`.
func get_relic(relic_id: String) -> RelicDef:
	for relic in relics:
		if relic != null and relic.id == relic_id:
			return relic
	return null


func has_relic(relic_id: String) -> bool:
	return get_relic(relic_id) != null


## Das Item zu diesem Relikt (einmal erzeugt, dann dasselbe), oder `null`.
func get_item(relic_id: String) -> RelicItemDef:
	if _items.has(relic_id):
		return _items[relic_id]
	var relic := get_relic(relic_id)
	if relic == null:
		return null
	var color := visual.get_tier_color(relic.tier) if visual != null else Color.WHITE
	_items[relic_id] = RelicItemDef.create_for(relic, color)
	return _items[relic_id]


## Prüft sich selbst (Regel 8): jedes Relikt, keine doppelte ID, die Darstellung.
func validate() -> Array[String]:
	var problems: Array[String] = []
	var seen: Dictionary[String, bool] = {}
	for index in relics.size():
		var relic := relics[index]
		if relic == null:
			problems.append("relics[%d] fehlt." % index)
			continue
		for problem in relic.validate():
			problems.append('relics[%d] "%s": %s' % [index, relic.id, problem])
		if seen.has(relic.id):
			problems.append('relics[%d]: ID "%s" ist doppelt.' % [index, relic.id])
		seen[relic.id] = true
	if run_config == null:
		problems.append("run_config fehlt.")
	else:
		for problem in run_config.validate():
			problems.append("run_config: " + problem)
	if visual == null:
		problems.append("visual fehlt.")
	else:
		for problem in visual.validate():
			problems.append("visual: " + problem)
	return problems
