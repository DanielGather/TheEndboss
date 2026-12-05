class_name PassiveZoneThresholds
extends RefCounted
## Die Sektor-Schwellen (PRD Berufungen und Passivbaum 5.5, Ersatz für Attribute): Gezählt werden
## die vergebenen Knoten nach ihrem Sektor. Ein Knoten eines Hauptsektors zählt einen Punkt, einer
## einer Mischzone für beide angrenzenden Sektoren je einen halben. Gerechnet wird in halben Punkten
## (ganze Zahlen), damit nichts an Kommazahlen hängt. Je Sektor gilt die höchste erreichte Schwelle.
## Reine Entscheidung (Regel 5).


## Halbe Punkte je Hauptsektor (Zerstörung, Gewandtheit, Beständigkeit) aus diesen Knoten.
static func count_half_points(nodes: Array[PassiveNode]) -> Dictionary[PassiveZone.Zone, int]:
	var half_points: Dictionary[PassiveZone.Zone, int] = {
		PassiveZone.Zone.DESTRUCTION: 0,
		PassiveZone.Zone.AGILITY: 0,
		PassiveZone.Zone.RESILIENCE: 0,
	}
	for node in nodes:
		if node.kind == PassiveNode.Kind.START:
			continue
		for main_zone in get_main_zones(node.zone):
			half_points[main_zone] += 2 if PassiveZoneThresholdDef.is_main_zone(node.zone) else 1
	return half_points


## Die Hauptsektoren, für die ein Knoten in `zone` zählt (eine Mischzone: beide angrenzenden).
static func get_main_zones(zone: PassiveZone.Zone) -> Array[PassiveZone.Zone]:
	var main_zones: Array[PassiveZone.Zone] = [zone]
	match zone:
		PassiveZone.Zone.DESTRUCTION_AGILITY:
			main_zones = [PassiveZone.Zone.DESTRUCTION, PassiveZone.Zone.AGILITY]
		PassiveZone.Zone.AGILITY_RESILIENCE:
			main_zones = [PassiveZone.Zone.AGILITY, PassiveZone.Zone.RESILIENCE]
		PassiveZone.Zone.RESILIENCE_DESTRUCTION:
			main_zones = [PassiveZone.Zone.RESILIENCE, PassiveZone.Zone.DESTRUCTION]
	return main_zones


## Die erreichte (höchste) Schwelle je Hauptsektor; ein Sektor ohne erreichte Schwelle fehlt.
static func get_reached(
	config: PassiveTreeConfig, half_points: Dictionary[PassiveZone.Zone, int]
) -> Dictionary[PassiveZone.Zone, PassiveZoneThresholdDef]:
	var reached: Dictionary[PassiveZone.Zone, PassiveZoneThresholdDef] = {}
	for threshold in config.zone_thresholds:
		if threshold == null or half_points.get(threshold.zone, 0) < threshold.min_points * 2:
			continue
		var best: PassiveZoneThresholdDef = reached.get(threshold.zone, null)
		if best == null or threshold.min_points > best.min_points:
			reached[threshold.zone] = threshold
	return reached


## Die nächste noch nicht erreichte Schwelle dieses Sektors bei so vielen halben Punkten (die
## mit den wenigsten Punkten); `null`, wenn alle erreicht sind.
static func get_next(
	config: PassiveTreeConfig, zone: PassiveZone.Zone, half_points: int
) -> PassiveZoneThresholdDef:
	var next: PassiveZoneThresholdDef = null
	for threshold in config.zone_thresholds:
		if threshold == null or threshold.zone != zone or threshold.min_points * 2 <= half_points:
			continue
		if next == null or threshold.min_points < next.min_points:
			next = threshold
	return next


## Die Schwellen, die mit `after` erreicht sind, mit `before` aber nicht (je Sektor die höchste;
## für die Wert-Vorschau eines Wegs im Baum).
static func get_newly_reached(
	config: PassiveTreeConfig, before: Array[PassiveNode], after: Array[PassiveNode]
) -> Array[PassiveZoneThresholdDef]:
	var reached_before := get_reached(config, count_half_points(before))
	var reached_after := get_reached(config, count_half_points(after))
	var newly: Array[PassiveZoneThresholdDef] = []
	for zone: PassiveZone.Zone in reached_after:
		if reached_before.get(zone, null) != reached_after[zone]:
			newly.append(reached_after[zone])
	return newly


## Was die erreichten Schwellen dieser Knoten geben.
static func collect_bonuses(
	config: PassiveTreeConfig, nodes: Array[PassiveNode]
) -> Array[PassiveNodeBonus]:
	var bonuses: Array[PassiveNodeBonus] = []
	var reached := get_reached(config, count_half_points(nodes))
	for threshold: PassiveZoneThresholdDef in reached.values():
		if threshold.bonus != null:
			bonuses.append(threshold.bonus)
	return bonuses
