class_name BalancingLadderConfig
extends Resource
## Die Daten der Balancing-Leiter (PRD Balancing-Leiter): die Referenzfiguren der Dev-Tabelle. Nur
## für Dev-Werkzeuge und Tests, im Spiel wirkt nichts davon. Eine Instanz in
## `GameContent.balancing`.

@export_group("Referenzfiguren")
## Die Beispielfiguren, von schwach bis stark (in dieser Reihenfolge stehen sie in der Tabelle).
@export var reference_characters: Array[ReferenceCharacterDef] = []


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	var seen_names: Dictionary[String, bool] = {}
	for figure_index in reference_characters.size():
		var figure := reference_characters[figure_index]
		if figure == null:
			problems.append("reference_characters[%d] fehlt." % figure_index)
			continue
		for figure_problem in figure.validate():
			problems.append("reference_characters[%d]: %s" % [figure_index, figure_problem])
		if seen_names.has(figure.display_name):
			problems.append('Referenzfigur "%s" kommt mehrfach vor.' % figure.display_name)
		seen_names[figure.display_name] = true
	return problems


## Die Referenzfigur mit diesem Namen, oder null.
func get_reference_character(display_name: String) -> ReferenceCharacterDef:
	for figure in reference_characters:
		if figure != null and figure.display_name == display_name:
			return figure
	return null
