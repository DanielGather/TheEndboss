class_name GearInfoConfig
extends Resource
## Die Texte der Seite „Ausrüstung und Affixe“ im Regeln-Fenster und in der Enzyklopädie (PRD
## Item-Affixe 8, Regel 12; `GearInfoBuilder`): wie ein Stück aufgebaut ist, die Tiers mit ihren
## Bereichen, was jede Item-Art tragen kann, welche Tiers wo fallen, Qualität und Sockel beim Fund
## und die Begriffe mit „i“. Hängt an der `DungeonInfoUiConfig` (`gear_info`). Alle Zahlen kommen
## aus den Configs des Spiels und werden in die Vorlagen eingesetzt.

@export_group("Seite")
## Akzentfarbe der Seite (Regel 14): Farbe der ersten Überschrift, Rosa wie die Tier-Vermerke im
## Infokasten.
@export var accent_color: Color = Color(0.95, 0.5, 0.79)

@export_group("Aufbau")
## Überschrift des Aufbaus.
@export var build_heading: String = "Aufbau eines Stücks"
## Der Aufbau, eine Zeile je Gedanke. Platzhalter `{count}` (Affixe je Stück) und `{factor}`
## (`base_value_factor`).
@export var build_lines: Array[String] = [
	(
		"Jedes Stück Rüstung und Schmuck hat einen Grundwert und {count} Affixe. Hergestellt wird es"
		+ " nicht: Rüstung, Schmuck und Stäbe fallen im Dungeon und bei Bossen."
	),
	"Der Grundwert ist immer ein Charakterwert und {factor}-mal so groß wie derselbe Wert als Affix.",
	"Die Affixe sind verschieden und nie derselbe Wert wie der Grundwert.",
	(
		"Jeder Platz würfelt sein Tier für sich und dann seinen Wert im Bereich dieses Tiers (den"
		+ " Wurf). Ein Stück kann T2, T4 und T3 zugleich tragen."
	),
	(
		"Stückzahl-Affixe wie „+1 Geschoss“ haben kein Tier und einen festen Wert; die Qualität"
		+ " ändert ihn nicht."
	),
	(
		"Der Infokasten zeigt vorne den Wert, der wirkt (mit Qualität und Rahmen), in der Klammer das"
		+ " Tier, den Bereich des Wurfs, ab Gut den Aufschlag der Qualität und im Rahmen dessen"
		+ " Aufschlag."
	),
]
## Zeile mit einem Beispiel aus dem Infokasten; Platzhalter `{line}` (Wert und Klammer).
@export var example_format: String = "Beispiel: {line}"
## Der Affix des Beispiels (ID aus der `GearAffixConfig`); unbekannt = keine Beispielzeile.
@export var example_affix_id: StringName = &"life"
## Das Tier des Beispiels (1 bis 6).
@export var example_tier: int = 2
## Der Wurf des Beispiels im Bereich des Tiers (0 bis 1).
@export var example_roll_t: float = 0.7
## Die Qualität des Beispiels.
@export var example_quality: ItemQuality.Tier = ItemQuality.Tier.MASTERWORK

@export_group("Tiers")
## Überschrift der Tier-Regeln.
@export var tiers_heading: String = "Tiers"
## Die Tier-Regeln; Platzhalter `{tiers}` (Zahl der Tiers) und `{factor}` (`base_value_factor`).
@export var tiers_lines: Array[String] = [
	"Es gibt {tiers} Tiers: T1 ist das beste, T{tiers} das schlechteste.",
	(
		"Die Bereiche benachbarter Tiers überschneiden sich: Ein guter Wurf in T3 kann mehr bringen"
		+ " als ein schwacher in T2."
	),
	"Die Bereiche unten gelten für Affixe; als Grundwert ist der Wert {factor}-mal so groß.",
]
## Überschrift der Bereiche je Affix.
@export var ranges_heading: String = "Bereiche je Affix (T6 bis T1)"
## Zeile eines Affixes mit Tiers; Platzhalter `{name}` und `{ranges}`.
@export var range_line_format: String = "{name}: {ranges}"
## Name eines Affixes, dessen Werte Prozent sind; Platzhalter `{name}`.
@export var percent_name_format: String = "{name} (%)"
## Ein Tier mit seinem Bereich; Platzhalter `{tier}`, `{min}` und `{max}`. Geschütztes Leerzeichen
## (U+00A0) und Wortverbinder (U+2060) um den Strich halten ein Tier beim Umbruch zusammen.
@export var tier_range_format: String = "T{tier}\u00a0{min}\u2060–\u2060{max}"
## Zeile eines Stückzahl-Affixes; Platzhalter `{value}` (z. B. "+1 Geschoss").
@export var count_line_format: String = "{value}: ohne Tier, fester Wert"
## Trennzeichen zwischen Tiers, Fenstern und Chancen in einer Zeile.
@export var range_separator: String = " · "

@export_group("Pools")
## Überschrift der Pools je Item-Art.
@export var pools_heading: String = "Was jede Item-Art tragen kann"
## Zeilen vor den Pools.
@export var pools_lines: Array[String] = [
	"Boss-Teile würfeln aus dem Pool ihrer Item-Art, genau wie die Teile aus dem Dungeon.",
]
## Zeile einer Item-Art; Platzhalter `{slot}` (Name des Teils), `{bases}` und `{affixes}`.
@export var pool_line_format: String = "{slot}: Grundwert {bases} · Affixe {affixes}"
## Steht vor dem letzten möglichen Grundwert (es wird einer davon); davor trennt `name_separator`.
@export var base_separator: String = " oder "
## Trennt die möglichen Affixe.
@export var name_separator: String = ", "
## Ein seltener Affix (geringeres Gewicht als die übrigen im Pool); Platzhalter `{name}`.
@export var rare_format: String = "{name} (selten)"

@export_group("Fundorte")
## Überschrift der Tier-Fenster.
@export var sources_heading: String = "Welche Tiers wo fallen"
## Zeilen vor den Fenstern.
@export var sources_lines: Array[String] = [
	(
		"Jede Dungeon-Stufe hat ein Fenster aus ein bis vier Tiers, bei einem Boss bestimmt es die"
		+ " Zahl der Bedingungen."
	),
	(
		"Jeder Wert eines Stücks würfelt sein Tier darin für sich, mit den Chancen der Zeile;"
		+ " höhere Stufen und mehr Bedingungen machen bessere Tiers wahrscheinlicher."
	),
]
## Überschrift der Fenster eines Dungeons (eine Zeile je Fenster); Platzhalter `{source}`.
@export var source_heading_format: String = "{source}: Tiers je Stufe"
## Überschrift der Fenster eines Bosses; Platzhalter `{source}`.
@export var boss_source_heading_format: String = "{source}: Tiers nach Bedingungen"
## Die Stückzahl-Affixe einer Quelle; Platzhalter `{names}`.
@export var source_count_format: String = "Stückzahl-Affixe: {names}"
## Ein Stückzahl-Affix einer Quelle; Platzhalter `{name}` und `{from}` (erste Stufe).
@export var count_gate_format: String = "{name} ab Stufe {from}"
## Dasselbe bei einem Boss; Platzhalter `{name}` und `{conditions}`.
@export var boss_count_gate_format: String = "{name} {conditions}"

@export_group("Qualität und Sockel")
## Überschrift von Qualität und Sockeln.
@export var find_heading: String = "Qualität und Sockel beim Fund"
## Zeilen vor den Chancen.
@export var find_lines: Array[String] = [
	(
		"Qualität und Sockel würfelt der Fund; in der Werkbank der Schmiede lassen sie sich noch"
		+ " ändern (Seite Schmiede)."
	),
	(
		"Die Qualität erhöht alle Werte des Stücks, auch die Effekt-Affixe, nicht aber"
		+ " Stückzahl-Affixe. Beim Stab erhöht sie den Angriffsschaden."
	),
	"Boss-Beute hat mit genügend Bedingungen eine Mindest-Qualität.",
]
## Die Stufe Normal; Platzhalter `{quality}` und `{chance}` (Prozent).
@export var quality_normal_format: String = "{quality}: {chance} %"
## Eine Stufe über Normal; Platzhalter `{quality}`, `{chance}` und `{bonus}` (Prozent).
@export var quality_format: String = "{quality}: {chance} % · alle Werte +{bonus} %"
## Das Kunstwerk; Platzhalter wie `quality_format`.
@export var quality_artwork_format: String = (
	"{quality}: {chance} % · alle Werte +{bonus} %" + " und ein Kunstwerk-Effekt"
)
## Die Sockel beim Fund; Platzhalter `{slots}` (Teile mit Sockeln) und `{chances}`.
@export var sockets_format: String = "Sockel beim Fund ({slots}): {chances}"
## Kein Sockel; Platzhalter `{percent}`.
@export var no_socket_format: String = "kein Sockel {percent} %"
## Eine Zahl Sockel ab 1 (das Wort ist in Einzahl und Mehrzahl gleich); Platzhalter `{count}` und
## `{percent}`.
@export var socket_count_format: String = "{count} Sockel {percent} %"
## Zeile unter den Sockeln.
@export var sockets_hint: String = "Alle anderen Teile haben keine Sockel."

@export_group("Begriffe")
## Überschrift der Begriffe.
@export var terms_heading: String = "Begriffe der Ausrüstung"
## Die Begriffe; jeder steht als Zeile mit „i“-Tooltip.
@export var terms: Array[StatTermDef] = []


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	var templates: Dictionary[String, PackedStringArray] = {
		"build_heading": PackedStringArray(),
		"example_format": PackedStringArray(["line"]),
		"tiers_heading": PackedStringArray(),
		"ranges_heading": PackedStringArray(),
		"range_line_format": PackedStringArray(["name", "ranges"]),
		"percent_name_format": PackedStringArray(["name"]),
		"tier_range_format": PackedStringArray(["tier", "min", "max"]),
		"count_line_format": PackedStringArray(["value"]),
		"range_separator": PackedStringArray(),
		"pools_heading": PackedStringArray(),
		"pool_line_format": PackedStringArray(["slot", "bases", "affixes"]),
		"base_separator": PackedStringArray(),
		"name_separator": PackedStringArray(),
		"rare_format": PackedStringArray(["name"]),
		"sources_heading": PackedStringArray(),
		"source_heading_format": PackedStringArray(["source"]),
		"boss_source_heading_format": PackedStringArray(["source"]),
		"source_count_format": PackedStringArray(["names"]),
		"count_gate_format": PackedStringArray(["name", "from"]),
		"boss_count_gate_format": PackedStringArray(["name", "conditions"]),
		"find_heading": PackedStringArray(),
		"quality_normal_format": PackedStringArray(["quality", "chance"]),
		"quality_format": PackedStringArray(["quality", "chance", "bonus"]),
		"quality_artwork_format": PackedStringArray(["quality", "chance", "bonus"]),
		"sockets_format": PackedStringArray(["slots", "chances"]),
		"no_socket_format": PackedStringArray(["percent"]),
		"socket_count_format": PackedStringArray(["count", "percent"]),
		"sockets_hint": PackedStringArray(),
		"terms_heading": PackedStringArray(),
	}
	for property_name in templates:
		problems.append_array(
			ConfigChecks.find_template_problems(
				property_name, get(property_name), templates[property_name]
			)
		)
	for lines_name: String in [
		"build_lines", "tiers_lines", "pools_lines", "sources_lines", "find_lines"
	]:
		var lines: Array[String] = get(lines_name)
		if lines.is_empty() or lines.has(""):
			problems.append("%s: leer oder mit leerer Zeile." % lines_name)
	if example_tier < 1 or example_tier > GearAffixDef.TIER_COUNT:
		problems.append(
			"example_tier muss 1 bis %d sein (ist %d)." % [GearAffixDef.TIER_COUNT, example_tier]
		)
	problems.append_array(
		ConfigChecks.find_range_problems("example_roll_t", example_roll_t, 0.0, 1.0)
	)
	if terms.is_empty():
		problems.append("terms braucht mindestens einen Begriff.")
	for term_index in terms.size():
		if terms[term_index] == null:
			problems.append("terms[%d] fehlt." % term_index)
			continue
		for problem in terms[term_index].validate():
			problems.append("terms[%d]: %s" % [term_index, problem])
	return problems
