class_name PassiveZoneDef
extends Resource
## Ein Sektor des Passivbaums (PRD Stäbe/Runen/Passivbaum 7.3): Name, Farbe, Richtung und, bei den
## drei Hauptsektoren, der Leitwert, den jeder Wegknoten in seiner Nähe gibt.

@export_group("Anzeige")
## Welcher Sektor das ist.
@export var zone: PassiveZone.Zone = PassiveZone.Zone.DESTRUCTION
## Name am Außenrand des Baums, z. B. "Zerstörung".
@export var display_name: String = ""
## Farbe des Sektors (Grenzen, Name, Wegknoten).
@export var color: Color = Color.WHITE

@export_group("Lage")
## Richtung der Mitte des Sektors vom Start aus in Grad (0 = rechts, 90 = unten). Beispiel: 270.
@export var angle_deg: float = 0.0

@export_group("Wegknoten")
## Was ein Wegknoten in diesem Sektor gibt (der Leitwert). Leer bei Mischzonen: Dort bekommt ein
## Wegknoten den Leitwert des nächsten Hauptsektors.
@export var way_bonus: PassiveNodeBonus


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if display_name.strip_edges().is_empty():
		problems.append("display_name darf nicht leer sein.")
	if not is_finite(angle_deg):
		problems.append("angle_deg muss eine Zahl sein.")
	if way_bonus != null:
		for problem in way_bonus.validate():
			problems.append("way_bonus: %s" % problem)
	return problems
