class_name PassiveTreeConfig
extends Resource
## Charakter-Level und Passivbaum (Wunsch von Daniel vom 15.11.2026): Jeder Kill gibt dem
## Charakter EP, jedes Level-up einen Punkt, Punkte kommen in Knoten des Baums. Der Baum (PRD
## Stäbe/Runen/Passivbaum 7) besteht aus Clustern auf Ringen um den Startknoten, Wegen aus
## Wegknoten dazwischen, Schlüsselknoten am Außenrand und Fassungen; `PassiveTree` baut daraus
## Knoten und Verbindungen, die Lage keines Knotens steht einzeln in den Daten.

@export_group("Charakter-Level")
## EP je Kill (Dungeon und Boss-Ziele; größer als 0). Beispiel: 1.
@export var xp_per_kill: float = 1.0
## EP vom Level zum nächsten (Index 0 = Level 1 zu 2), jeder Eintrag mindestens 1. Läuft die Liste
## aus, gilt der letzte Eintrag weiter.
@export var xp_per_level: Array[int] = [20, 30, 45, 60, 80, 100, 125, 150, 180, 220]
## Punkte je Level-up (mindestens 1). Beispiel: 1.
@export var points_per_level: int = 1
## Höchstes Level (mindestens 1). Beispiel: 100.
@export var max_level: int = 100

@export_group("Baum")
## Name des Startknotens.
@export var start_name: String = "Ursprung"
## Was der Startknoten ist, für den Spieler.
@export_multiline var start_description: String = "Hier beginnt dein Baum. Er ist immer vergeben."
## Die Sektoren: drei Hauptsektoren mit Leitwert und die Mischzonen dazwischen.
@export var zones: Array[PassiveZoneDef] = []
## Die Cluster des Baums. Nachbarn im selben Ring (nach Winkel) und der nächste Cluster des Rings
## weiter innen werden durch Wege verbunden.
@export var clusters: Array[PassiveClusterDef] = []
## Die Schlüsselknoten am Außenrand.
@export var keystones: Array[PassiveKeystoneDef] = []
## Die Fassungen für Relikte (1×1; eine große Fassung nimmt auch 1×2, `accepts_large`).
@export var sockets: Array[PassiveSocketDef] = []

@export_group("Meisterschaften")
## Die Themen der Meisterschaften mit je drei Wahlen (PRD Berufungen und Passivbaum 5.4). Jeder
## Cluster nennt sein Thema (`PassiveClusterDef.specialization_theme`).
@export var specialization_themes: Array[PassiveSpecializationThemeDef] = []

@export_group("Sektor-Schwellen")
## Die Sektor-Schwellen (PRD Berufungen und Passivbaum 5.5): je Hauptsektor ein Bonus ab so vielen
## Punkten; es gilt die höchste erreichte Schwelle eines Sektors.
@export var zone_thresholds: Array[PassiveZoneThresholdDef] = []

@export_group("Fassungen")
## Name einer Fassung.
@export var socket_name: String = "Fassung"
## Was eine Fassung ist, für den Spieler.
@export_multiline var socket_description: String = (
	"Gibt selbst nichts. In eine vergebene Fassung prägt " + "der Juwelier ein 1×1-Relikt."
)
## Name der großen Fassung (`PassiveSocketDef.accepts_large`).
@export var large_socket_name: String = "Große Fassung"
## Was die große Fassung ist, für den Spieler.
@export_multiline var large_socket_description: String = (
	"Gibt selbst nichts. In die vergebene große Fassung prägt der Juwelier ein Relikt, "
	+ "auch ein 1×2-Relikt."
)

## Wie eine Fassung in der Liste des Juweliers heißt. Platzhalter: {name} = `socket_name` (bei der
## großen Fassung `large_socket_name`), {first}
## und {second} = die großen Knoten der beiden Cluster. Beispiel: "Fassung: Wucht – Zielwasser".
@export var socket_label_format: String = "{name}: {first} – {second}"
## Zusatz hinter einer Fassung, die nicht vergeben ist, aber noch ein Relikt trägt.
@export var socket_unallocated_suffix: String = " (nicht vergeben, wirkt nicht)"
## Grund in der Relikt-Liste des Juweliers, warum ein großes Relikt nicht in eine Fassung passt.
@export var socket_only_small_text: String = "passt nicht in eine Fassung"

@export_group("Regeln-Fenster")
## Überschrift des Abschnitts über Sektoren und Wegknoten.
@export var info_zones_heading: String = "Sektoren und Wegknoten"
## Erste Zeile dieses Abschnitts.
@export var info_zones_intro_text: String = (
	"Zwischen den Clustern liegen Wegknoten. " + "Jeder gibt den Leitwert seines Sektors."
)
## Eine Zeile je Hauptsektor. Platzhalter: {zone} = Name, {bonus} = was ein Wegknoten dort gibt.
@export var info_zone_line_format: String = "{zone}: Wegknoten geben {bonus}"
## Überschrift des Abschnitts über die Fassungen.
@export var info_sockets_heading: String = "Fassungen"
## Die Regeln der Fassungen, eine Zeile je Eintrag; darunter stehen die Fassungen des Baums.
@export var info_socket_lines: Array[String] = [
	"Eine Fassung kostet einen Punkt wie jeder Knoten und gibt selbst nichts.",
	(
		"In eine vergebene Fassung prägt der Juwelier ein 1×1-Relikt, "
		+ "mit denselben Kosten wie auf ein Item. Größere Relikte passen nicht."
	),
	(
		"Die große Fassung im äußeren Ring zwischen Festung und Schutzwall nimmt ein Relikt "
		+ "auf, auch ein 1×2-Relikt, aber nie zwei."
	),
	(
		"Das Relikt wirkt wie alle Relikte nur im Dungeon. Gleiche Relikte wirken einmal, "
		+ "es zählt der beste Wurf, auch über Items und Fassungen hinweg."
	),
	(
		"Nimmst du die Fassung zurück, bleibt das Relikt darin. "
		+ "Es wirkt erst wieder, wenn die Fassung vergeben ist."
	),
]
## Überschrift des Abschnitts über die Sektor-Schwellen.
@export var info_thresholds_heading: String = "Sektor-Schwellen"
## Die Regeln der Sektor-Schwellen, eine Zeile je Eintrag; darunter je Hauptsektor seine Schwellen.
@export var info_threshold_lines: Array[String] = [
	(
		"Je mehr Punkte du in einem Sektor vergibst, desto mehr Bonus gibt er. Gezählt werden "
		+ "vergebene Knoten nach ihrem Sektor; ein Knoten einer Mischzone zählt für beide Seiten "
		+ "halb, der Ursprung zählt nicht."
	),
	(
		"Je Sektor gilt nur die höchste erreichte Schwelle. Die Schwellen wirken im Kampf, zählen "
		+ "aber noch nicht zur angezeigten Stärke. Den Stand zeigt der Zähler am Sektornamen."
	),
]
## Eine Zeile je Hauptsektor. Platzhalter: {zone} = Name, {steps} = die Schwellen.
@export var info_threshold_zone_format: String = "{zone}: {steps}"
## Eine Schwelle in dieser Zeile. Platzhalter: {min} = ab so vielen Punkten, {bonus} = was sie gibt.
@export var info_threshold_step_format: String = "ab {min} Punkten {bonus}"
## Trennt die Schwellen eines Sektors.
@export var info_threshold_separator: String = " · "
## Überschrift des Abschnitts mit den Regeln der Meisterschaften.
@export var info_specializations_heading: String = "Meisterschaften"
## Die Regeln der Meisterschaften, eine Zeile je Eintrag.
@export var info_specialization_lines: Array[String] = [
	(
		"Jeder Cluster gehört zu einem von acht Themen. Hast du einen großen Knoten eines Themas "
		+ "vergeben, wählst du dort eine von drei Meisterschaften (Leiste rechts neben dem Baum)."
	),
	(
		"Die Wahl kostet keinen Punkt und lässt sich jederzeit ändern. Ohne großen Knoten des "
		+ "Themas ruht sie: Sie bleibt gespeichert und wirkt wieder, sobald einer vergeben ist."
	),
	"Meisterschaften wirken im Kampf, zählen aber noch nicht zur angezeigten Stärke.",
]
## Überschrift je Thema. Platzhalter: {theme}.
@export var info_specialization_theme_format: String = "Meisterschaft: {theme}"
## Erste Zeile je Thema: welche großen Knoten es öffnen. Platzhalter: {notables}.
@export var info_specialization_notables_format: String = "Geöffnet von: {notables}"
## Eine Meisterschaft. Platzhalter: {name}, {description}, {dungeon_only} (leer oder
## `info_dungeon_only_suffix`).
@export var info_specialization_option_format: String = "{name}: {description}{dungeon_only}"
## Zusatz hinter einer Meisterschaft, die nur im Dungeon wirkt.
@export var info_dungeon_only_suffix: String = " Nur im Dungeon."
## Überschrift der Begriffe.
@export var info_terms_heading: String = "Begriffe des Baums"
## Eine Zeile je Begriff. Platzhalter: {term}, {explanation}.
@export var info_term_line_format: String = "{term}: {explanation}"
## Die Begriffe (Begriff -> Erklärung); die Erklärung steht auch im „i“ der Zeile.
@export var info_terms: Dictionary[String, String] = {
	"Cluster":
	"Ein Kreis kleiner Knoten um einen großen Knoten. Der Baum hat 32 davon auf drei Ringen.",
	"Wegknoten":
	"Ein Knoten auf dem Weg zwischen zwei Clustern. Er gibt den Leitwert seines Sektors.",
	"Schlüsselknoten":
	(
		"Ein Knoten am Außenrand, der viel ändert: ein starker Vorteil gegen einen Preis. "
		+ "Er wirkt im Dungeon und im Boss-Kampf."
	),
	"Fassung":
	(
		"Ein Knoten, der selbst nichts gibt, aber ein 1×1-Relikt aufnimmt "
		+ "(die große Fassung auch ein 1×2-Relikt)."
	),
	"Sektor": "Ein Drittel des Baums mit einem Thema: Zerstörung, Gewandtheit oder Beständigkeit.",
	"Begleiter-Knoten":
	(
		"Knoten, die nur Begleiter stärken: der Cluster Gefolge und der Schlüsselknoten "
		+ "Herdenführer. Ohne Zauber mit dem Tag Begleiter im Stab nützen sie nichts."
	),
}

@export_group("Anordnung")
## Abstand der Cluster-Mitten vom Start je Ring in Einheiten (Index 0 = innerer Ring), jeder
## größer als 0. Beispiel: 520, 900, 1290.
@export var ring_radius: Array[float] = [520.0, 900.0, 1290.0]
## Radius des Kreises kleiner Knoten um den großen Knoten in Einheiten (größer als 0).
## Beispiel: 92.
@export var cluster_radius: float = 92.0
## Abstand der Schlüsselknoten vom Start in Einheiten (größer als 0). Beispiel: 1530.
@export var keystone_radius: float = 1530.0
## Abstand der Wegknoten auf einem Weg zwischen zwei Nachbarn desselben Rings in Einheiten (größer
## als 0): Ein Weg der Länge L bekommt L / path_spacing Wegknoten (abgerundet). Beispiel: 350.
@export var path_spacing: float = 350.0
## Dasselbe für die Wege nach außen (vom Start zum inneren Ring, von Ring zu Ring, zum
## Schlüsselknoten). Kleiner = mehr Punkte bis zum Außenrand. Beispiel: 125.
@export var radial_path_spacing: float = 125.0


## Der Cluster mit dieser Kennung oder `null`.
func find_cluster(cluster_id: StringName) -> PassiveClusterDef:
	for cluster in clusters:
		if cluster != null and cluster.id == cluster_id:
			return cluster
	return null


## Der Name einer Fassung für Listen ("Fassung: Wucht – Zielwasser"); leer, wenn es sie nicht gibt.
func describe_socket(socket_id: StringName) -> String:
	for socket in sockets:
		if socket == null or socket.id != socket_id or socket.between_cluster_ids.size() != 2:
			continue
		var first := find_cluster(socket.between_cluster_ids[0])
		var second := find_cluster(socket.between_cluster_ids[1])
		return (
			socket_label_format
			. format(
				{
					"name": large_socket_name if socket.accepts_large else socket_name,
					"first": first.notable_name if first != null else "",
					"second": second.notable_name if second != null else "",
				}
			)
		)
	return ""


## Das Thema der Meisterschaften mit dieser Kennung oder `null`.
func find_specialization_theme(theme_id: StringName) -> PassiveSpecializationThemeDef:
	for theme in specialization_themes:
		if theme != null and theme.id == theme_id:
			return theme
	return null


## Die Fassung mit dieser Kennung oder `null`.
func find_socket(socket_id: StringName) -> PassiveSocketDef:
	for socket in sockets:
		if socket != null and socket.id == socket_id:
			return socket
	return null


## Der Sektor oder `null`.
func find_zone(zone: PassiveZone.Zone) -> PassiveZoneDef:
	for zone_def in zones:
		if zone_def != null and zone_def.zone == zone:
			return zone_def
	return null


## Der Sektor mit Leitwert, dessen Winkel diesem am nächsten liegt (bei Gleichstand der frühere in
## der Liste), oder `null`, wenn keiner einen Leitwert hat.
func find_way_zone(angle_deg: float) -> PassiveZoneDef:
	var nearest: PassiveZoneDef = null
	var nearest_gap := INF
	for zone_def in zones:
		if zone_def == null or zone_def.way_bonus == null:
			continue
		var gap := PassiveZone.angle_gap_deg(angle_deg, zone_def.angle_deg)
		if gap < nearest_gap - 0.001:
			nearest = zone_def
			nearest_gap = gap
	return nearest


## Die Cluster eines Rings, nach Winkel sortiert (bei gleichem Winkel in der Reihenfolge der Liste).
func get_ring_clusters(ring: int) -> Array[PassiveClusterDef]:
	var ring_clusters: Array[PassiveClusterDef] = []
	for cluster in clusters:
		if cluster != null and cluster.ring == ring:
			ring_clusters.append(cluster)
	ring_clusters.sort_custom(
		func(first: PassiveClusterDef, second: PassiveClusterDef) -> bool:
			return fposmod(first.angle_deg, 360.0) < fposmod(second.angle_deg, 360.0)
	)
	return ring_clusters


## Sind diese beiden Cluster Nachbarn im selben Ring?
func are_ring_neighbors(first_id: StringName, second_id: StringName) -> bool:
	var first := find_cluster(first_id)
	if first == null:
		return false
	var ring_clusters := get_ring_clusters(first.ring)
	var index := ring_clusters.find(first)
	var count := ring_clusters.size()
	if count < 2:
		return false
	return (
		ring_clusters[(index + 1) % count].id == second_id
		or ring_clusters[(index + count - 1) % count].id == second_id
	)


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	problems.append_array(ConfigChecks.find_positive_problems("xp_per_kill", xp_per_kill))
	if xp_per_level.is_empty():
		problems.append("xp_per_level braucht mindestens einen Eintrag.")
	for xp in xp_per_level:
		if xp < 1:
			problems.append("xp_per_level: jeder Eintrag mindestens 1 (ist %d)." % xp)
	if points_per_level < 1:
		problems.append("points_per_level muss mindestens 1 sein (ist %d)." % points_per_level)
	if max_level < 1:
		problems.append("max_level muss mindestens 1 sein (ist %d)." % max_level)
	if start_name.strip_edges().is_empty():
		problems.append("start_name darf nicht leer sein.")
	if socket_name.strip_edges().is_empty():
		problems.append("socket_name darf nicht leer sein.")
	if large_socket_name.strip_edges().is_empty():
		problems.append("large_socket_name darf nicht leer sein.")
	for value_name: String in [
		"cluster_radius", "keystone_radius", "path_spacing", "radial_path_spacing"
	]:
		var value: float = get(value_name)
		problems.append_array(ConfigChecks.find_positive_problems(value_name, value))
	if ring_radius.is_empty():
		problems.append("ring_radius braucht mindestens einen Eintrag.")
	for radius in ring_radius:
		problems.append_array(ConfigChecks.find_positive_problems("ring_radius", radius))
	for text_name: String in [
		"info_zones_heading",
		"info_zones_intro_text",
		"info_sockets_heading",
		"info_terms_heading",
		"info_thresholds_heading",
		"info_specializations_heading",
		"info_dungeon_only_suffix",
	]:
		if str(get(text_name)).strip_edges().is_empty():
			problems.append("%s darf nicht leer sein." % text_name)
	var templates: Dictionary[String, PackedStringArray] = {
		"socket_label_format": PackedStringArray(["name", "first", "second"]),
		"info_zone_line_format": PackedStringArray(["zone", "bonus"]),
		"info_term_line_format": PackedStringArray(["term", "explanation"]),
		"info_threshold_zone_format": PackedStringArray(["zone", "steps"]),
		"info_threshold_step_format": PackedStringArray(["min", "bonus"]),
		"info_specialization_theme_format": PackedStringArray(["theme"]),
		"info_specialization_notables_format": PackedStringArray(["notables"]),
		"info_specialization_option_format":
		PackedStringArray(["name", "description", "dungeon_only"]),
	}
	for template_name in templates:
		problems.append_array(
			ConfigChecks.find_template_problems(
				template_name, str(get(template_name)), templates[template_name]
			)
		)
	problems.append_array(_find_zone_problems())
	problems.append_array(_find_node_def_problems())
	problems.append_array(_find_specialization_problems())
	return problems


## Themen und Meisterschaften: eindeutige Kennungen, jeder Cluster mit bekanntem Thema; Schwellen
## gültig und je Sektor mit verschiedenen Punktzahlen.
func _find_specialization_problems() -> Array[String]:
	var problems: Array[String] = []
	var theme_ids: Dictionary[StringName, bool] = {}
	var option_ids: Dictionary[StringName, bool] = {}
	for theme in specialization_themes:
		if theme == null:
			problems.append("specialization_themes enthält einen leeren Eintrag.")
			continue
		if theme_ids.has(theme.id):
			problems.append('specialization_themes: die id "%s" kommt doppelt vor.' % theme.id)
		theme_ids[theme.id] = true
		for problem in theme.validate():
			problems.append("specialization_themes[%s]: %s" % [theme.id, problem])
		for option in theme.options:
			if option == null:
				continue
			if option_ids.has(option.id):
				problems.append(
					'specialization_themes: die Wahl "%s" kommt doppelt vor.' % option.id
				)
			option_ids[option.id] = true
	for cluster in clusters:
		if cluster != null and not specialization_themes.is_empty():
			if not theme_ids.has(cluster.specialization_theme):
				problems.append(
					(
						'clusters[%s]: das Thema "%s" gibt es nicht.'
						% [cluster.id, cluster.specialization_theme]
					)
				)
	var seen_steps: Dictionary[String, bool] = {}
	for threshold in zone_thresholds:
		if threshold == null:
			problems.append("zone_thresholds enthält einen leeren Eintrag.")
			continue
		var key := "%d:%d" % [threshold.zone, threshold.min_points]
		if seen_steps.has(key):
			problems.append("zone_thresholds: eine Schwelle kommt doppelt vor (%s)." % key)
		seen_steps[key] = true
		for problem in threshold.validate():
			problems.append("zone_thresholds[%s]: %s" % [key, problem])
	return problems


func _find_zone_problems() -> Array[String]:
	var problems: Array[String] = []
	var seen_zones: Dictionary[int, bool] = {}
	for zone_def in zones:
		if zone_def == null:
			problems.append("zones enthält einen leeren Eintrag.")
			continue
		if seen_zones.has(zone_def.zone):
			problems.append('zones: der Sektor "%s" kommt doppelt vor.' % zone_def.display_name)
		seen_zones[zone_def.zone] = true
		for problem in zone_def.validate():
			problems.append("zones[%s]: %s" % [zone_def.display_name, problem])
	if find_way_zone(0.0) == null:
		problems.append("zones: kein Sektor hat einen Leitwert für die Wegknoten (way_bonus).")
	return problems


## Cluster, Schlüsselknoten und Fassungen: eindeutige Kennungen, bekannte Bezüge.
func _find_node_def_problems() -> Array[String]:
	var problems: Array[String] = []
	var seen_ids: Dictionary[StringName, bool] = {&"start": true}
	for cluster in clusters:
		if cluster == null:
			problems.append("clusters enthält einen leeren Eintrag.")
			continue
		if seen_ids.has(cluster.id):
			problems.append('clusters: die id "%s" kommt doppelt vor.' % cluster.id)
		seen_ids[cluster.id] = true
		if cluster.ring > ring_radius.size():
			problems.append("clusters[%s]: den Ring %d gibt es nicht." % [cluster.id, cluster.ring])
		if find_zone(cluster.zone) == null:
			problems.append("clusters[%s]: sein Sektor steht nicht in zones." % cluster.id)
		for problem in cluster.validate():
			problems.append("clusters[%s]: %s" % [cluster.id, problem])
	for keystone in keystones:
		if keystone == null:
			problems.append("keystones enthält einen leeren Eintrag.")
			continue
		if seen_ids.has(keystone.id):
			problems.append('keystones: die id "%s" kommt doppelt vor.' % keystone.id)
		seen_ids[keystone.id] = true
		if find_cluster(keystone.attach_cluster_id) == null:
			problems.append(
				(
					'keystones[%s]: den Cluster "%s" gibt es nicht.'
					% [keystone.id, keystone.attach_cluster_id]
				)
			)
		for problem in keystone.validate():
			problems.append("keystones[%s]: %s" % [keystone.id, problem])
	var seen_socket_ids: Dictionary[StringName, bool] = {}
	for socket in sockets:
		if socket == null:
			problems.append("sockets enthält einen leeren Eintrag.")
			continue
		if seen_socket_ids.has(socket.id):
			problems.append('sockets: die id "%s" kommt doppelt vor.' % socket.id)
		seen_socket_ids[socket.id] = true
		var socket_problems := socket.validate()
		for problem in socket_problems:
			problems.append("sockets[%s]: %s" % [socket.id, problem])
		if (
			socket_problems.is_empty()
			and not are_ring_neighbors(socket.between_cluster_ids[0], socket.between_cluster_ids[1])
		):
			problems.append(
				"sockets[%s]: die beiden Cluster sind keine Nachbarn im selben Ring." % socket.id
			)
	return problems
