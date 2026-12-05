class_name PassiveZoneThresholdDef
extends Resource
## Eine Sektor-Schwelle des Passivbaums (PRD Berufungen und Passivbaum 5.5, Ersatz für Attribute):
## Ab so vielen vergebenen Punkten in einem Hauptsektor gibt es diesen Bonus. Gezählt werden die
## vergebenen Knoten nach ihrem Sektor; ein Knoten einer Mischzone zählt für beide Sektoren halb.
## Je Sektor gilt nur die höchste erreichte Schwelle (die Boni zählen nicht zusammen).

@export_group("Schwelle")
## Der Hauptsektor (Zerstörung, Gewandtheit oder Beständigkeit; keine Mischzone).
@export var zone: PassiveZone.Zone = PassiveZone.Zone.DESTRUCTION
## Ab so vielen Punkten in diesem Sektor (mindestens 1). Beispiel: 10.
@export var min_points: int = 10

@export_group("Bonus")
## Was die Schwelle gibt (Werte im Kampf, nicht in der gemessenen Stärke).
@export var bonus: PassiveNodeBonus


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if min_points < 1:
		problems.append("min_points muss mindestens 1 sein (ist %d)." % min_points)
	if not PassiveZoneThresholdDef.is_main_zone(zone):
		problems.append("zone muss ein Hauptsektor sein (keine Mischzone).")
	if bonus == null:
		problems.append("bonus fehlt.")
	else:
		for problem in bonus.validate():
			problems.append("bonus: %s" % problem)
	return problems


## Ist das ein Hauptsektor (keine Mischzone)?
static func is_main_zone(zone_value: PassiveZone.Zone) -> bool:
	return (
		zone_value
		in [PassiveZone.Zone.DESTRUCTION, PassiveZone.Zone.AGILITY, PassiveZone.Zone.RESILIENCE]
	)
