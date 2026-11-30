class_name PowerBreakdown
extends RefCounted
## Woher die Spielerstärke einer Figur kommt (PRD Balancing-Leiter 5.2): Grundwerte, Ausrüstung,
## Passivbaum und Talente, jeweils als Anteil an der Stärke. Alle Anteile zusammen ergeben 1. Nach
## `compute` nie verändert.
##
## Die Grundwerte bekommen ihren Anteil linear: Power der Grundwerte ÷ Power am Ende (Härtung der
## Balancing-Leiter, Entscheidung mit Daniel vom 18.11.2026). Den Rest teilen die übrigen Quellen
## schrittweise in fester Reihenfolge (Grundwerte → + Ausrüstung → + Passivbaum → + Talente → +
## Stab und Runen) und
## logarithmisch: ln(Power nach dem Schritt / Power davor) ÷ ln(Power am Ende / Power der
## Grundwerte). So bekommt eine Quelle, die alles mit einem Faktor malnimmt (Talente), denselben
## Anteil, egal an welcher Stelle sie steht.

## Woher die Stärke kommt.
enum Source {
	## Ausrüstung samt Qualität, Aufwertung und Rahmen.
	GEAR,
	## Die Knoten des Passivbaums (früher die Account-Meilensteine).
	PASSIVE_TREE,
	## Gewählte Talente.
	TALENTS,
	## Die Grundwerte der Figur (ohne Ausrüstung, Passivbaum, Talente).
	BASE,
	## Der Stab im aktiven Raster mit seinen Runen und seiner Eigenschaft (PRD
	## Stäbe/Runen/Passivbaum 9.2).
	STAFF_RUNES,
}

## Rohwert der Power mit den Grundwerten (ohne Ausrüstung, Passivbaum, Talente).
var base_power: float
## Rohwert der Power mit allen Quellen.
var total_power: float

var _shares: Dictionary[Source, float] = {}


## Die Aufteilung. `base_stats` sind die Endwerte ohne Ausrüstung und Passivbaum, `gear_stats`
## mit Ausrüstung, `full_stats` mit Ausrüstung und Passivbaum; `talent_nodes` die gewählten
## Talente, `passive_nodes` die vergebenen Knoten des Passivbaums (ihre Features zählen zum Baum),
## `loadout` der Aufbau des Stabs (`null` = ohne Stab), `staff_stats` die Endwerte mit dem, was
## der Stab an ihnen ändert (der Lebenspreis des Blutpakts; `null` = wie `full_stats`).
static func compute(
	base_stats: FinalStats,
	gear_stats: FinalStats,
	full_stats: FinalStats,
	talent_nodes: Array[MasteryNodeDef],
	ability_def: AbilityDef,
	character_config: CharacterConfig,
	config: PowerConfig,
	passive_nodes: Array[PassiveNode] = [],
	loadout: StaffLoadout = null,
	staff_stats: FinalStats = null
) -> PowerBreakdown:
	var no_talents: Array[MasteryNodeDef] = []
	var steps: Array[float] = [
		PlayerPower.measure_raw(base_stats, ability_def, character_config, config, no_talents),
		PlayerPower.measure_raw(gear_stats, ability_def, character_config, config, no_talents),
		PlayerPower.measure_raw(
			full_stats, ability_def, character_config, config, no_talents, passive_nodes
		),
		PlayerPower.measure_raw(
			full_stats, ability_def, character_config, config, talent_nodes, passive_nodes
		),
		PlayerPower.measure_raw(
			staff_stats if staff_stats != null else full_stats,
			ability_def,
			character_config,
			config,
			talent_nodes,
			passive_nodes,
			loadout
		),
	]
	var breakdown := PowerBreakdown.new()
	breakdown.base_power = steps[0]
	breakdown.total_power = steps[4]
	var sources: Array[Source] = [
		Source.GEAR, Source.PASSIVE_TREE, Source.TALENTS, Source.STAFF_RUNES
	]
	var total_growth := log(steps[4] / steps[0])
	if total_growth <= 0.0:
		for source in sources:
			breakdown._shares[source] = 0.0
		breakdown._shares[Source.BASE] = 1.0
		return breakdown
	var base_share := steps[0] / steps[4]
	breakdown._shares[Source.BASE] = base_share
	for step_index in sources.size():
		var growth := log(steps[step_index + 1] / steps[step_index])
		breakdown._shares[sources[step_index]] = growth / total_growth * (1.0 - base_share)
	return breakdown


## Der Anteil dieser Quelle an der Stärke (meist 0 bis 1, negativ, wenn die Quelle schwächt). Ohne
## Zuwachs über die Grundwerte haben die Grundwerte 1 und alle anderen 0.
func get_share(source: Source) -> float:
	return _shares[source]


## Wie viel stärker die Figur als mit den Grundwerten ist (1 = gleich stark).
func get_growth_factor() -> float:
	return total_power / base_power
