class_name MasteryRankDef
extends Resource
## Ein Rang des Talentbaums (PRD Feuerball-Talentbaum 4.2): ab einer Kill-Schwelle wählbar, mit
## einer Gabelung aus 1 bis 3 Optionen. Hat ein Rang genau eine Option, gilt sie mit der
## Freischaltung als gewählt (für Rang 5 vorgesehen).

## Höchstzahl der Optionen eines Rangs.
const MAX_OPTIONS: int = 3

## Kumulative Kills der Fähigkeit des Baums, ab denen der Rang wählbar wird (größer als 0, höher als
## im Rang davor). Beispiel: 200.
@export var required_kills: int = 200
## Die Optionen der Gabelung (1 bis 3), in der Reihenfolge der Anzeige. Der Spielstand merkt sich
## den Index der gewählten; die Reihenfolge nie nachträglich ändern.
@export var options: Array[MasteryNodeDef] = []


## Gilt die einzige Option mit der Freischaltung als gewählt?
func is_auto_chosen() -> bool:
	return options.size() == 1


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if required_kills <= 0:
		problems.append("required_kills muss größer als 0 sein (ist %d)." % required_kills)
	if options.is_empty() or options.size() > MAX_OPTIONS:
		problems.append(
			"options braucht 1 bis %d Einträge (sind %d)." % [MAX_OPTIONS, options.size()]
		)
	for option_index in options.size():
		var option := options[option_index]
		if option == null:
			problems.append("options[%d] fehlt." % option_index)
			continue
		for option_problem in option.validate():
			problems.append("options[%d]: %s" % [option_index, option_problem])
	return problems
