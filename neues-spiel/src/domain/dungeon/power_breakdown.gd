class_name PowerBreakdown
extends RefCounted
## Woher die Spielerstärke einer Figur kommt (PRD Balancing-Leiter 5.2): Ausrüstung, Passivbaum
## und Talente, jeweils als Anteil am Zuwachs über die Grundwerte. Nach `compute` nie verändert.
##
## Gerechnet wird schrittweise in fester Reihenfolge (Grundwerte → + Ausrüstung → + Passivbaum →
## + Talente) und logarithmisch: Anteil = ln(Power nach dem Schritt / Power davor) ÷ ln(Power am
## Ende / Power der Grundwerte). So ergeben die Anteile zusammen genau 1, und eine Quelle, die
## alles mit einem Faktor malnimmt (Talente), bekommt denselben Anteil, egal an welcher Stelle sie
## steht.

## Die Quellen, die über die Grundwerte hinaus Stärke geben.
enum Source {
	## Ausrüstung samt Qualität, Aufwertung und Rahmen.
	GEAR,
	## Die Knoten des Passivbaums (früher die Account-Meilensteine).
	PASSIVE_TREE,
	## Gewählte Talente.
	TALENTS,
}

## Rohwert der Power mit den Grundwerten (ohne Ausrüstung, Passivbaum, Talente).
var base_power: float
## Rohwert der Power mit allen Quellen.
var total_power: float

var _shares: Dictionary[Source, float] = {}


## Die Aufteilung. `base_stats` sind die Endwerte ohne Ausrüstung und Passivbaum, `gear_stats`
## mit Ausrüstung, `full_stats` mit Ausrüstung und Passivbaum; `talent_nodes` die gewählten
## Talente.
static func compute(
	base_stats: FinalStats,
	gear_stats: FinalStats,
	full_stats: FinalStats,
	talent_nodes: Array[MasteryNodeDef],
	ability_def: AbilityDef,
	character_config: CharacterConfig,
	config: PowerConfig
) -> PowerBreakdown:
	var no_talents: Array[MasteryNodeDef] = []
	var steps: Array[float] = [
		PlayerPower.measure_raw(base_stats, ability_def, character_config, config, no_talents),
		PlayerPower.measure_raw(gear_stats, ability_def, character_config, config, no_talents),
		PlayerPower.measure_raw(full_stats, ability_def, character_config, config, no_talents),
		PlayerPower.measure_raw(full_stats, ability_def, character_config, config, talent_nodes),
	]
	var breakdown := PowerBreakdown.new()
	breakdown.base_power = steps[0]
	breakdown.total_power = steps[3]
	var total_growth := log(steps[3] / steps[0])
	var sources: Array[Source] = [Source.GEAR, Source.PASSIVE_TREE, Source.TALENTS]
	for step_index in sources.size():
		var growth := log(steps[step_index + 1] / steps[step_index])
		breakdown._shares[sources[step_index]] = (
			growth / total_growth if total_growth > 0.0 else 0.0
		)
	return breakdown


## Der Anteil dieser Quelle am Zuwachs über die Grundwerte (meist 0 bis 1, negativ, wenn die Quelle
## schwächt; ohne Zuwachs 0).
func get_share(source: Source) -> float:
	return _shares[source]


## Wie viel stärker die Figur als mit den Grundwerten ist (1 = gleich stark).
func get_growth_factor() -> float:
	return total_power / base_power
