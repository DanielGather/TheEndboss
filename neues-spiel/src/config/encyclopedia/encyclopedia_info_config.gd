class_name EncyclopediaInfoConfig
extends Resource
## Die Texte der Seiten, die es nur in der Enzyklopädie gibt (`EncyclopediaInfoBuilder`): Erste
## Schritte, Charakterwerte, Handwerk, Verbessern, Inventar und die Knoten des Passivbaums. Alle
## Zahlen kommen aus den Configs des Spiels und werden in die Vorlagen eingesetzt.

@export_group("Erste Schritte")
## Überschrift des Ablaufs.
@export var first_steps_heading: String = "So spielst du"
## Der Ablauf, eine Zeile je Schritt.
@export var first_steps_lines: Array[String] = [
	"1. Geh in den Dungeon. Dort sammelst du Erz und andere Beute.",
	"2. Leg das Erz in den Schmelzofen (im Lager) und mach daraus Barren.",
	"3. Stell in der Schmiede Rüstung und beim Juwelier Schmuck und Rahmen her.",
	"4. Zieh die Stücke ins aktive Raster: Nur was dort liegt, zählt für deine Werte.",
	"5. Verteile Talente und Punkte im Passivbaum.",
	"6. Fordere einen Boss heraus, sobald deine Stärke zur Zielstärke passt.",
	"7. Wähl höhere Stufen: Sie sind schwerer und geben mehr Beute.",
]
## Überschrift der Steuerung.
@export var controls_heading: String = "Steuerung"
## Zeilen der Steuerung ohne eigene Taste in der Belegung; sie stehen über der Tastentabelle.
@export var controls_lines: Array[String] = [
	"Im Dungeon greifst du von selbst an, im Boss-Kampf zielst du mit der Maus.",
]
## Eine Taste als Satz (für die Suche; die Seite zeigt Taste und Wirkung als Tabelle); Platzhalter
## `{key}` und `{text}`.
@export var control_format: String = "{key}: {text}"
## Je Aktion der Belegung, was sie tut, in dieser Reihenfolge (eine Zeile der Tastentabelle).
@export var controls: Dictionary[StringName, String] = {
	&"ui_cancel": "Pause, Fenster schließen",
	&"move_up": "nach oben laufen",
	&"move_left": "nach links laufen",
	&"move_down": "nach unten laufen",
	&"move_right": "nach rechts laufen",
	&"blink": "Blink",
	&"fire": "Feuerball im Boss-Kampf",
	&"run_stats": "Werte des Laufs",
	&"toggle_damage_meter": "Damage-Meter ein- und ausblenden",
	&"tooltip_details": "mehr Infos im Infokasten",
	&"rotate_item": "Item beim Ziehen drehen",
	&"mirror_item": "Item beim Ziehen spiegeln",
	&"toggle_fullscreen": "Vollbild",
}

@export_group("Charakterwerte")
## Überschrift der Werte.
@export var stats_heading: String = "Deine Werte"
## Ein Wert; Platzhalter `{stat}`, `{description}`, `{base}` und `{cap}`.
@export var stat_format: String = "{stat}: {description} Anfangs {base}{cap}."
## Obergrenze in der Zeile eines Werts; Platzhalter `{max}`.
@export var stat_cap_format: String = ", höchstens {max}"
## Überschrift der Regeln zu den Werten.
@export var stat_rules_heading: String = "Wie Werte entstehen"
## Die Regeln zu den Werten.
@export var stat_rules_lines: Array[String] = [
	"Basiswert + Ausrüstung im aktiven Raster + Passivbaum; danach zählen Prozent-Boni.",
	"Ein Stück zählt mit Qualität × Verbesserung × Veredelung × Rahmenbonus.",
	"Im Dungeon wirken einzelne Werte schwächer (Kapitel Dungeons, Überblick).",
]
## Überschrift des Charakter-Levels.
@export var level_heading: String = "Charakter-Level"
## Regel des Levels; Platzhalter `{xp}`, `{points}` und `{max}`.
@export var level_format: String = (
	"Jeder Kill gibt {xp} EP, jedes Level {points} Punkte für den Passivbaum. "
	+ "Höchstes Level: {max}."
)
## Dieselbe Regel bei genau einem Punkt je Level; Platzhalter wie `level_format`.
@export var level_one_format: String = (
	"Jeder Kill gibt {xp} EP, jedes Level {points} Punkt für den Passivbaum. "
	+ "Höchstes Level: {max}."
)
## Die EP je Level; Platzhalter `{list}`.
@export
var level_xp_format: String = "EP bis zum nächsten Level: {list}, danach immer der letzte Wert."

@export_group("Handwerk")
## Überschrift des Ablaufs einer Station; Platzhalter `{station}`.
@export var station_heading_format: String = "So geht es: {station}"
## Ablauf im Schmelzofen; Platzhalter `{coal}`, `{coal_count}` und `{saving}`.
@export var smelting_lines: Array[String] = [
	"Der Schmelzofen steht im Lager. Doppelklick öffnet ihn.",
	"Erz in die Eingabe, Barren aus der Ausgabe. Herstellen geht sofort.",
	"{coal}: {coal_count} Stück spart {saving} Erz je Barren (mindestens 1 Erz bleibt).",
]
## Ablauf in der Schmiede.
@export var smithing_lines: Array[String] = [
	"Die Schmiede steht im Lager. Barren hinein, Rezept wählen, Rüstung ins Fach „Fertig“.",
	"Die Qualität hängt nur vom Zusatz ab (siehe „Chancen je Zusatz“).",
	"Auch Essenzen lassen sich als Zusatz wählen (Seite Essenzen).",
]
## Ablauf beim Juwelier.
@export var jewelcrafting_lines: Array[String] = [
	"Der Juwelier steht im Lager. Barren hinein, Rahmen und Schmuck heraus.",
	"Schmuck bekommt eine Qualität, die mit deinem Level steigt.",
	"Rahmen bekommen einen gewürfelten Typ (Seite Rahmen). Hier prägst du auch Relikte.",
]
## Überschrift der Rezepte.
@export var recipes_heading: String = "Rezepte"
## Ein Rezept; Platzhalter `{name}`, `{level}`, `{inputs}`, `{xp}` und `{stats}`.
@export var recipe_format: String = "{name} (Level {level}): {inputs} · {xp} EP{stats}"
## Die Werte des Ergebnisses; Platzhalter `{stats}`.
@export var recipe_stats_format: String = " · {stats}"
## Eine Zutat; Platzhalter `{count}` und `{name}`.
@export var input_format: String = "{count} {name}"
## Trennzeichen zwischen Zutaten, Werten und Stufen.
@export var separator: String = ", "
## Überschrift des Berufslevels.
@export var skill_heading: String = "Berufslevel"
## Das Berufslevel; Platzhalter `{max}` und `{list}`.
@export var skill_format: String = "Höchstes Level {max}. EP bis zum nächsten Level: {list}."
## Überschrift der Chancen der Schmiede.
@export var forge_chances_heading: String = "Chancen je Zusatz"
## Name des Eintrags ohne Zusatz.
@export var no_additive_text: String = "Ohne Zusatz"
## Chancen eines Zusatzes; Platzhalter `{name}` und `{chances}`.
@export var forge_chance_format: String = "{name}: {chances}, sonst Normal"
## Eine Chance; Platzhalter `{quality}` und `{percent}`.
@export var chance_format: String = "{quality} {percent} %"

@export_group("Qualität und Verbessern")
## Überschrift der Qualitätsstufen.
@export var quality_heading: String = "Qualitätsstufen"
## Eine Stufe; Platzhalter `{quality}` und `{percent}`.
@export var quality_format: String = "{quality}: alle Werte +{percent} %"
## Überschrift der Chancen des Juweliers.
@export var jewelry_chances_heading: String = "Chancen bei Schmuck"
## Eine Chance des Juweliers; Platzhalter `{quality}`, `{start}` und `{max}`.
@export var jewelry_chance_format: String = "{quality}: {start} % bis {max} %"
## Garantie des Juweliers; Platzhalter `{quality}` und `{count}`.
@export var pity_format: String = "Spätestens jedes {count}. Stück ist mindestens {quality}."
## Steht statt des Namens eines noch nicht gefundenen Stücks.
@export var undiscovered_text: String = "???"
## Überschrift des Verbesserns.
@export var upgrade_heading: String = "Verbessern"
## Regeln des Verbesserns.
@export var upgrade_lines: Array[String] = [
	"Rechtsklick auf ein Stück öffnet „Verbessern“. Jede Stufe hebt alle seine Werte.",
	"Die Stufen zählen zusammen: +5 %, dann +10 % ergibt +15 %.",
	"Verbessern kostet Material und gelingt immer.",
]
## Ein Stück; Platzhalter `{name}` und `{steps}`.
@export var upgrade_item_format: String = "{name}: {steps}"
## Eine Stufe; Platzhalter `{percent}` und `{cost}`.
@export var upgrade_step_format: String = "+{percent} % ({cost})"

@export_group("Inventar")
## Überschrift der Regeln.
@export var inventory_heading: String = "Lager und aktives Raster"
## Die Regeln; Platzhalter `{active}` und `{storage}` (Größen am Anfang).
@export var inventory_lines: Array[String] = [
	"Aktives Raster: anfangs {active} Felder. Nur Items hier zählen für deine Werte.",
	"In das aktive Raster passen nur Ausrüstung, Schmuck und Rahmen.",
	"Lager: anfangs {storage} Felder. Hier liegen auch Taschen, Stationen und Relikte.",
	"Beide wachsen: das Lager durch Gold, das aktive Raster durch Boss-Siege (Seite Gold und Shop).",
	"Jedes Stück hat eine Form. Beim Ziehen kannst du es drehen und spiegeln.",
]
## Größe; Platzhalter `{width}` und `{height}`.
@export var size_format: String = "{width} × {height}"
## Überschrift der Taschen.
@export var bags_heading: String = "Taschen"
## Eine Tasche; Platzhalter `{name}`, `{size}` und `{description}`.
@export var bag_format: String = "{name} (innen {size}): {description}"
## Überschrift der Stationen.
@export var stations_heading: String = "Stationen"
## Eine Station; Platzhalter `{name}` und `{description}`.
@export var station_format: String = "{name}: {description}"
## Überschrift der Stapel.
@export var stacks_heading: String = "Stapel"
## Stapelgröße; Platzhalter `{count}` und `{names}`.
@export var stack_format: String = "Bis {count} je Stapel: {names}"

@export_group("Passivbaum")
## Überschrift des Baums.
@export var tree_heading: String = "So wächst der Baum"
## Regeln des Baums.
@export var tree_lines: Array[String] = [
	"Ein Punkt öffnet einen Knoten, der mit einem schon vergebenen verbunden ist.",
	"Kleine Knoten geben wenig, große mehrere Werte, Schlüsselknoten ändern viel.",
]
## Die kleinen Knoten einer Gruppe; Platzhalter `{count}` und `{bonus}`.
@export var small_nodes_format: String = "{count} kleine Knoten: je {bonus}"
## Dasselbe für genau einen kleinen Knoten; Platzhalter wie `small_nodes_format`.
@export var small_nodes_one_format: String = "{count} kleiner Knoten: {bonus}"
## Steht zwischen den Varianten der kleinen Knoten eines Clusters (sie wechseln sich ab).
@export var small_variants_separator: String = " oder "
## Ein großer Knoten; Platzhalter `{name}` und `{bonus}`.
@export var notable_format: String = "Großer Knoten {name}: {bonus}"
## Ein Schlüsselknoten; Platzhalter `{name}`, `{description}` und `{bonus}`.
@export var keystone_format: String = "Schlüsselknoten {name}: {description}{bonus}"
## Die Boni eines Schlüsselknotens; Platzhalter `{bonus}`.
@export var keystone_bonus_format: String = " ({bonus})"
## Ein Bonus; Platzhalter `{value}` und `{stat}`.
@export var bonus_format: String = "{value} {stat}"


## Prüft sich selbst (Regel 8). Leere Liste = gültig: jeder Text gefüllt, Vorlagen mit ihren
## Platzhaltern.
func validate() -> Array[String]:
	var problems: Array[String] = []
	for property in get_property_list():
		if not (int(property["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE):
			continue
		var property_name := str(property["name"])
		var content: Variant = get(property_name)
		if content is String and str(content).is_empty():
			problems.append("%s fehlt." % property_name)
	for lines_name: String in [
		"first_steps_lines",
		"controls_lines",
		"stat_rules_lines",
		"smelting_lines",
		"smithing_lines",
		"jewelcrafting_lines",
		"upgrade_lines",
		"inventory_lines",
		"tree_lines",
	]:
		var lines: Array[String] = get(lines_name)
		if lines.is_empty() or lines.has(""):
			problems.append("%s: leer oder mit leerer Zeile." % lines_name)
	for action in controls:
		if controls[action].is_empty():
			problems.append("controls: %s hat keinen Text." % action)
	problems.append_array(_find_template_problems())
	return problems


func _find_template_problems() -> Array[String]:
	var problems: Array[String] = []
	var templates: Dictionary[String, PackedStringArray] = {
		"control_format": PackedStringArray(["key", "text"]),
		"stat_format": PackedStringArray(["stat", "description", "base", "cap"]),
		"stat_cap_format": PackedStringArray(["max"]),
		"level_format": PackedStringArray(["xp", "points", "max"]),
		"level_one_format": PackedStringArray(["xp", "points", "max"]),
		"level_xp_format": PackedStringArray(["list"]),
		"station_heading_format": PackedStringArray(["station"]),
		"recipe_format": PackedStringArray(["name", "level", "inputs", "xp", "stats"]),
		"recipe_stats_format": PackedStringArray(["stats"]),
		"input_format": PackedStringArray(["count", "name"]),
		"skill_format": PackedStringArray(["max", "list"]),
		"forge_chance_format": PackedStringArray(["name", "chances"]),
		"chance_format": PackedStringArray(["quality", "percent"]),
		"quality_format": PackedStringArray(["quality", "percent"]),
		"jewelry_chance_format": PackedStringArray(["quality", "start", "max"]),
		"pity_format": PackedStringArray(["quality", "count"]),
		"upgrade_item_format": PackedStringArray(["name", "steps"]),
		"upgrade_step_format": PackedStringArray(["percent", "cost"]),
		"size_format": PackedStringArray(["width", "height"]),
		"bag_format": PackedStringArray(["name", "size", "description"]),
		"station_format": PackedStringArray(["name", "description"]),
		"stack_format": PackedStringArray(["count", "names"]),
		"small_nodes_format": PackedStringArray(["count", "bonus"]),
		"small_nodes_one_format": PackedStringArray(["count", "bonus"]),
		"notable_format": PackedStringArray(["name", "bonus"]),
		"keystone_format": PackedStringArray(["name", "description", "bonus"]),
		"keystone_bonus_format": PackedStringArray(["bonus"]),
		"bonus_format": PackedStringArray(["value", "stat"]),
	}
	for property_name in templates:
		problems.append_array(
			ConfigChecks.find_template_problems(
				property_name, get(property_name), templates[property_name]
			)
		)
	return problems
