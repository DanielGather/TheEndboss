class_name StationCompartmentDef
extends Resource
## Ein Fach einer Station (PRD Inventar 5.1): ein kleines Raster mit Filter, dessen Inhalt zur
## Station gehört und gespeichert wird. Zum Beispiel Eingabe, Zusatz und Ausgabe des Schmelzofens.

## Rolle eines Fachs im Arbeitsablauf der Station.
enum Role {
	## Hier legt der Spieler Material zum Verarbeiten hinein (Erz, Barren).
	INPUT,
	## Optionaler Zusatz, der das Ergebnis verbessert (Glutkohle, Knochenstaub).
	ADDITIVE,
	## Hier landet das Ergebnis; der Spieler nimmt es heraus.
	OUTPUT,
}

@export_group("Fach")
## Name des Fachs, Teil der Container-ID (`<Station>/<Name>`), im Spielstand gespeichert. Nie
## nachträglich ändern. Pflicht, ohne "/".
@export var id: String = ""
## Überschrift über dem Fach im Fenster der Station.
@export var caption: String = ""
## Wozu das Fach dient.
@export var role: Role = Role.INPUT
## Größe und Filter des Fachs.
@export var container_def: ContainerDef


## Nimmt Shift + Klick (PRD Inventar 4.4) hier Items hinein? Eingabe und Zusatz ja, die Ausgabe nie.
func accepts_quick_move() -> bool:
	return role != Role.OUTPUT


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if id.is_empty():
		problems.append("id fehlt.")
	if id.contains(ContainerIds.COMPARTMENT_SEPARATOR):
		problems.append('id darf kein "%s" enthalten.' % ContainerIds.COMPARTMENT_SEPARATOR)
	if caption.is_empty():
		problems.append("caption fehlt.")
	if container_def == null:
		problems.append("container_def fehlt.")
	else:
		for container_problem in container_def.validate():
			problems.append("container_def: %s" % container_problem)
		if container_def.accepts_bags_and_stations:
			problems.append("container_def darf keine Taschen oder Stationen aufnehmen.")
	return problems
