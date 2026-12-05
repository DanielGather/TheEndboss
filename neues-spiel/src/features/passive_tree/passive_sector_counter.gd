class_name PassiveSectorCounter
extends RefCounted
## Der Zähler eines Hauptsektors am Außenrand des Baums (PRD Berufungen und Passivbaum 5.5, Etappe
## 8): Punkte im Sektor (Mischzonen halb), was die erreichte Sektor-Schwelle gibt und ab wie vielen
## Punkten die nächste kommt. Nach `build_all` nie verändert; die Ansicht zeichnet nur die Texte.

var zone: PassiveZone.Zone = PassiveZone.Zone.DESTRUCTION
## Erste Zeile: Punkte und, wenn erreicht, der Bonus der Schwelle („12,5 Punkte · +3 % Schaden“).
var points_text: String = ""
## Zweite Zeile: die nächste Schwelle („Ab 20: +6 % Schaden“) oder dass alle erreicht sind.
var next_text: String = ""
## Wie viele Schwellen des Sektors erreicht sind und wie viele es gibt.
var reached_count: int = 0
var step_count: int = 0


## Je Hauptsektor ein Zähler für diese vergebenen Knoten.
static func build_all(
	config: PassiveTreeConfig, nodes: Array[PassiveNode], ui_config: PassiveTreeUiConfig
) -> Dictionary[PassiveZone.Zone, PassiveSectorCounter]:
	var counters: Dictionary[PassiveZone.Zone, PassiveSectorCounter] = {}
	var half_points := PassiveZoneThresholds.count_half_points(nodes)
	var reached := PassiveZoneThresholds.get_reached(config, half_points)
	for zone_value: PassiveZone.Zone in half_points:
		var counter := PassiveSectorCounter.new()
		counter.zone = zone_value
		var points := half_points[zone_value]
		for threshold in config.zone_thresholds:
			if threshold == null or threshold.zone != zone_value:
				continue
			counter.step_count += 1
			if points >= threshold.min_points * 2:
				counter.reached_count += 1
		var points_format := CountText.pick(
			points / 2.0, ui_config.sector_points_one_format, ui_config.sector_points_format
		)
		counter.points_text = points_format.format({"points": format_half_points(points)})
		var current: PassiveZoneThresholdDef = reached.get(zone_value, null)
		if current != null:
			counter.points_text += ui_config.sector_bonus_separator + describe(current, ui_config)
		var next := PassiveZoneThresholds.get_next(config, zone_value, points)
		counter.next_text = (
			ui_config.sector_max_text
			if next == null
			else ui_config.sector_next_format.format(
				{"min": str(next.min_points), "bonus": describe(next, ui_config)}
			)
		)
		counters[zone_value] = counter
	return counters


## Was eine Schwelle gibt, als eine Zeile („+3 % Schaden“).
static func describe(threshold: PassiveZoneThresholdDef, ui_config: PassiveTreeUiConfig) -> String:
	if threshold.bonus == null:
		return ""
	return ", ".join(
		PassiveBonusText.build_lines(
			threshold.bonus.get_stats(),
			threshold.bonus.get_percent_stats(),
			ui_config.bonus_line_format
		)
	)


## Halbe Punkte als Zahl für den Spieler: 25 → „12,5“, 20 → „10“.
static func format_half_points(half_points: int) -> String:
	var whole := floori(half_points / 2.0)
	if half_points % 2 == 0:
		return str(whole)
	return "%d,5" % whole
