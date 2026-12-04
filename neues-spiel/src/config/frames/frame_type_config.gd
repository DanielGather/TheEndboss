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

@export_group("Texte (Regeln-Fenster und „i“ des Juweliers)")
## Überschrift der Seite „Rahmen“ im Regeln-Fenster (Regel 12).
@export var info_heading: String = "Rahmen"
## Die Regeln als Zeilen; `{single}`, `{double}`, `{complete}`, `{full_grid}` die Boni in Prozent.
@export var info_rules_lines: Array[String] = [
	(
		"Rahmen stellt der Juwelier her. Sie liegen als Umrandung mit Griff in der Farbe ihres"
		+ " Typs; es zählt nur ihre Fläche."
	),
	(
		"Im aktiven Raster belegt ein Rahmen keine Felder: Items liegen in seiner Fläche, nur die"
		+ " Flächen zweier Rahmen dürfen sich nicht überlappen. Ein Item liegt ganz in einer Fläche"
		+ " oder ganz daneben, nie halb. In Lager, Taschen und Fächern belegt er seine Fläche."
	),
	(
		"Ein Rahmen verstärkt die Items, die ganz in seiner Fläche liegen. Welche Werte, sagt sein"
		+ " Typ: ein Wert +{single} %, zwei Werte je +{double} %."
	),
	(
		"Ist jedes Feld der Fläche belegt (volle Fläche), leuchtet sie, und es kommen weitere"
		+ " +{complete} % dazu."
	),
	(
		"Liegt jedes Feld des aktiven Rasters in einer Fläche, bekommen alle Items +{full_grid} %"
		+ " auf alle Werte."
	),
	(
		"Manche Typen verstärken Werte, die Items nicht tragen: Jedes belegte Feld ihrer Fläche"
		+ " gibt den Wert direkt; eine volle Fläche macht diesen Bonus um {complete} % höher."
	),
	"Rahmen wirken nur im aktiven Raster.",
]
## Überschrift der Typen (Regeln-Fenster und „i“ des Juweliers).
@export var info_types_heading: String = "Rahmen-Typen"
## Hinweis über den Typen: wie der Typ entsteht.
@export var info_types_hint: String = "Beim Herstellen wird ein Typ gewürfelt (Chance in Klammern)."
## Name eines Typs; `{name}` der Typ, `{chance}` wie oft er gewürfelt wird (in Prozent).
@export var info_type_name_format: String = "{name} ({chance} %)"
## Wirkung eines Typs; `{stats}` seine Werte, `{percent}` der Bonus auf jeden.
@export var info_type_bonus_format: String = "{stats} +{percent} %"
## Wirkung eines Typs mit festem Bonus je Feld; `{stats}` seine Werte, `{percent}` der Bonus
## je Feld.
@export var info_type_flat_format: String = "{stats} +{percent} % je belegtes Feld"
## Wie `info_type_flat_format` für Typen, deren Wert eine Zahl ist (Schutz: Barriere); `{amount}`
## der Bonus je Feld.
@export var info_type_flat_number_format: String = "{stats} +{amount} je belegtes Feld"
## Trennt die Namen zweier Werte eines Typs in diesen Texten.
@export var info_stats_joiner: String = " und "


## Der Bonus dieses Typs auf jeden seiner Werte (ohne volle Fläche); 0 bei einem Typ mit festem
## Bonus je Feld.
func get_value_bonus(type_def: FrameTypeDef) -> float:
	if type_def.is_flat():
		return 0.0
	return single_stat_bonus if type_def.stats.size() == 1 else double_stat_bonus


## Der feste Bonus eines Typs mit Bonus je Feld auf jeden seiner Werte: je belegtem Feld
## `flat_bonus_per_cell`, mit voller Fläche mal (1 + `complete_bonus`). 0 bei den übrigen Typen.
func get_flat_bonus(type_def: FrameTypeDef, filled_cells: int, is_complete: bool) -> float:
	var bonus := type_def.flat_bonus_per_cell * filled_cells
	return bonus * (1.0 + complete_bonus) if is_complete else bonus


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
	var texts: Dictionary[String, String] = {
		"info_heading": info_heading,
		"info_types_heading": info_types_heading,
		"info_types_hint": info_types_hint,
		"info_type_name_format": info_type_name_format,
		"info_type_bonus_format": info_type_bonus_format,
		"info_type_flat_format": info_type_flat_format,
		"info_type_flat_number_format": info_type_flat_number_format,
	}
	for text_name in texts:
		if texts[text_name].strip_edges().is_empty():
			problems.append("%s darf nicht leer sein." % text_name)
	if info_rules_lines.is_empty():
		problems.append("info_rules_lines darf nicht leer sein.")
	var has_fixed_roll := false
	for type_def in types:
		if type_def != null and type_def.in_fixed_roll:
			has_fixed_roll = true
	if not types.is_empty() and not has_fixed_roll:
		problems.append("Kein Typ hat in_fixed_roll: Rahmen ohne gespeicherten Typ hätten keinen.")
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
