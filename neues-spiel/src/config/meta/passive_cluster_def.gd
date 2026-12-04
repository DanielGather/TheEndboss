class_name PassiveClusterDef
extends Resource
## Ein Cluster des Passivbaums (PRD Stäbe/Runen/Passivbaum 7.2): ein Ring kleiner Knoten um einen
## großen Knoten. Der Cluster liegt auf einem der Ringe des Baums in einer Richtung; `PassiveTree`
## baut daraus Knoten und Verbindungen. Die kleinen Knoten bekommen reihum eine der Varianten.

@export_group("Anzeige")
## Stabile Kennung in snake_case; die Knoten im Spielstand heißen danach. Nicht umbenennen.
@export var id: StringName = &""
## Der Sektor, zu dem der Cluster gehört (Thema und Farbe der Umgebung).
@export var zone: PassiveZone.Zone = PassiveZone.Zone.DESTRUCTION
## Farbe des Kerns des großen Knotens (und des Schlüsselknotens, der an ihm hängt).
@export var color: Color = Color(0.3, 0.55, 1.0, 1.0)
## Das Thema der Meisterschaften (`PassiveSpecializationThemeDef.id`), zu dem der große Knoten
## gehört (PRD Berufungen und Passivbaum 5.4). Leer = keins.
@export var specialization_theme: StringName = &""

@export_group("Lage")
## Auf welchem Ring des Baums der Cluster liegt (1 = innen). Beispiel: 2.
@export var ring: int = 1
## Richtung vom Start aus in Grad (0 = rechts, 90 = unten).
@export var angle_deg: float = 0.0

@export_group("Kleine Knoten")
## Kleine Knoten im Kreis um den großen Knoten (mindestens 3). Beispiel: 6.
@export var small_node_count: int = 6
## Was die kleinen Knoten geben; die Varianten werden reihum verteilt (Knoten 0 bekommt die erste).
@export var small_variants: Array[PassiveNodeBonus] = []

@export_group("Großer Knoten")
## Name des großen Knotens.
@export var notable_name: String = ""
## Was der große Knoten gibt.
@export var notable: PassiveNodeBonus


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	var snake_case := RegEx.create_from_string("^[a-z][a-z0-9_]*$")
	if snake_case.search(String(id)) == null:
		problems.append('id muss snake_case sein (ist "%s").' % id)
	if ring < 1:
		problems.append("ring muss mindestens 1 sein (ist %d)." % ring)
	if small_node_count < 3:
		problems.append("small_node_count muss mindestens 3 sein (ist %d)." % small_node_count)
	if small_variants.is_empty():
		problems.append("small_variants braucht mindestens einen Eintrag.")
	for variant in small_variants:
		if variant == null:
			problems.append("small_variants enthält einen leeren Eintrag.")
			continue
		for problem in variant.validate():
			problems.append("small_variants: %s" % problem)
	if notable_name.strip_edges().is_empty():
		problems.append("notable_name darf nicht leer sein.")
	if notable == null:
		problems.append("notable fehlt.")
	else:
		for problem in notable.validate():
			problems.append("notable: %s" % problem)
	return problems
