class_name FrameTypeConfig
extends Resource
## Die Typen der Rahmen (PRD_Rahmen_Umrandung 3.2, Wunsch von Daniel vom 21.11.2026): Der Juwelier
## würfelt beim Herstellen eines Rahmens einen davon nach den Gewichten (`FrameTypeRoll`).

## Alle Typen; jede ID nur einmal.
@export var types: Array[FrameTypeDef] = []

@export_group("Wirkung")
## Bonus eines Typs mit einem Wert auf diesen Wert der Items ganz in der Fläche (0,25 = +25 %).
@export var single_stat_bonus: float = 0.25
## Bonus eines Typs mit zwei Werten auf jeden der beiden (0,15 = je +15 %).
@export var double_stat_bonus: float = 0.15
## Zusätzlich auf dieselben Werte, wenn jedes Feld der Fläche von einem Item belegt ist.
@export var complete_bonus: float = 0.10
## Auf alle Werte jedes Items im aktiven Raster, wenn jedes Feld des Rasters in der Fläche eines
## Rahmens liegt.
@export var full_grid_bonus: float = 0.10


## Der Bonus dieses Typs auf jeden seiner Werte (ohne volle Fläche).
func get_value_bonus(type_def: FrameTypeDef) -> float:
	return single_stat_bonus if type_def.stats.size() == 1 else double_stat_bonus


## Wie wahrscheinlich der Juwelier diesen Typ würfelt (0 bis 1): sein Gewicht durch die Summe aller.
func get_chance(type_def: FrameTypeDef) -> float:
	var total_weight := 0.0
	for each_type in types:
		total_weight += each_type.weight
	return type_def.weight / total_weight if total_weight > 0.0 else 0.0


## Der Typ mit dieser ID, oder `null`.
func get_type(type_id: String) -> FrameTypeDef:
	for type_def in types:
		if type_def != null and type_def.id == type_id:
			return type_def
	return null


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if types.is_empty():
		problems.append("types ist leer.")
	var bonuses: Dictionary[String, float] = {
		"single_stat_bonus": single_stat_bonus,
		"double_stat_bonus": double_stat_bonus,
		"complete_bonus": complete_bonus,
		"full_grid_bonus": full_grid_bonus,
	}
	for bonus_name in bonuses:
		problems.append_array(
			ConfigChecks.find_non_negative_problems(bonus_name, bonuses[bonus_name])
		)
	var seen_ids: Array[String] = []
	for index in types.size():
		var type_def := types[index]
		if type_def == null:
			problems.append("types[%d] fehlt." % index)
			continue
		for problem in type_def.validate():
			problems.append("types[%d]: %s" % [index, problem])
		if seen_ids.has(type_def.id):
			problems.append('types[%d]: doppelte id "%s".' % [index, type_def.id])
		seen_ids.append(type_def.id)
	return problems
