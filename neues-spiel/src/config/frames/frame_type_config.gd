class_name FrameTypeConfig
extends Resource
## Die Typen der Rahmen (PRD_Rahmen_Umrandung 3.2, Wunsch von Daniel vom 21.11.2026): Der Juwelier
## würfelt beim Herstellen eines Rahmens einen davon nach den Gewichten (`FrameTypeRoll`).

## Alle Typen; jede ID nur einmal.
@export var types: Array[FrameTypeDef] = []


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
