class_name UniqueInfoConfig
extends Resource
## Die Texte der Seite „Unikate“ im Regeln-Fenster und in der Enzyklopädie (PRD Boss-Ressourcen und
## Unikate 7, Regel 12; `UniqueInfoBuilder`): die Regeln für alle Unikate, der Fund mit dem
## Pech-Ausgleich, je Unikat Herkunft, Grundwert, Effekt, Preis, Chance und Garantie, der
## Selbstbrand und die Begriffe mit „i“. Hängt an der `DungeonInfoUiConfig` (`unique_info`). Alle
## Zahlen kommen aus den Configs des Spiels (`UniqueItemDef`, `pity_rules.tres`, `SelfBurnRule`,
## `SocketConfig`, `SalvageConfig`, Tier-Fenster der Bosse) und werden in die Vorlagen eingesetzt.
## Farbe der Seltenheit, Effekt- und Preis-Zeile stehen in der `UniqueConfig`.

@export_group("Seite")
## Trennt Namen in einer Aufzählung.
@export var name_separator: String = ", "
## Steht vor der letzten von mehreren Möglichkeiten („Leben, Rüstung oder Lebensraub“).
@export var alternative_separator: String = " oder "

@export_group("Regeln")
## Überschrift der Regeln für alle Unikate.
@export var rules_heading: String = "Regeln für alle Unikate"
## Die Regeln, eine Zeile je Gedanke; Platzhalter `{essence}` (was Einschmelzen gibt).
@export var rules_lines: Array[String] = [
	(
		"Ein Unikat hat einen Grundwert wie jedes Stück: aus dem Pool seiner Item-Art, gewürfelt im"
		+ " Tier-Fenster seines Bosses für die Bedingungen, ab denen es fällt. Statt zwei Affixen"
		+ " trägt es einen festen Effekt und einen festen Preis."
	),
	(
		"Die Qualität wird wie bei Boss-Beute gewürfelt und wirkt nur auf den Grundwert; Effekt und"
		+ " Preis bleiben immer gleich. Sockel würfelt ein Unikat beim Fund wie jedes Stück."
	),
	(
		"In der Schmiede gehen nur „Sockel hinzufügen“ und „Qualität neu würfeln“. Neu würfeln,"
		+ " Verderben und die Schritte mit Boss-Ressourcen sind gesperrt."
	),
	(
		"Es wirkt im Dungeon und im Boss-Kampf, solange es im aktiven Raster liegt. Dasselbe Unikat"
		+ " zweimal wirkt nur einmal; zwei verschiedene Unikate wirken beide."
	),
	(
		"Im Raster und im Infokasten trägt es die Farbe der Seltenheit, der Preis steht rot unter dem"
		+ " Effekt. Vor einem Lauf oder Boss-Kampf nennt das Fenster den Preis jedes getragenen"
		+ " Unikats."
	),
	(
		"Verkaufen und Einschmelzen fragen mit eigener Warnung nach. „Alles einschmelzen“ lässt"
		+ " Unikate liegen. Einschmelzen gibt eine {essence}."
	),
]

@export_group("Fund")
## Überschrift des Fundes.
@export var find_heading: String = "Fund"
## Wie Unikate fallen, eine Zeile je Gedanke.
@export var find_lines: Array[String] = [
	(
		"Unikate fallen nur bei Bossen: nach einem Sieg mit genügend Bedingungen, zusätzlich zur"
		+ " Beute-Auswahl und mit eigenem Moment im Ergebnis-Bildschirm."
	),
	(
		"Jedes Unikat hat einen eigenen Zähler der Siege ohne Fund. Er bleibt im Spielstand und"
		+ " beginnt nach einem Fund von vorn; ein Unikat lässt sich mehrmals finden, etwa für einen"
		+ " besseren Grundwert."
	),
	"Deinen Zähler nennt die Seite „Beute“ im „i“ der Boss-Auswahl.",
	(
		"Ist dein Lager beim Fund voll, wartet das Stück und kommt ins Lager, sobald dort Platz"
		+ " ist."
	),
]

@export_group("Je Unikat")
## Item-Art und Quelle; Platzhalter `{slot}`, `{boss}` und `{conditions}`.
@export var piece_source_format: String = "{slot} · Quelle: {boss}, {conditions}"
## Der Grundwert; Platzhalter `{names}` (die möglichen Werte) und `{tiers}` (das Tier-Fenster).
@export var piece_base_format: String = "Grundwert: {names}, {tiers}"
## Die Qualität beim Fund, wenn die Bedingungen eine Mindest-Qualität geben; Platzhalter
## `{quality}`.
@export var piece_quality_format: String = "Qualität beim Fund: mindestens {quality}"
## Sockel bei einer Item-Art mit Sockeln; Platzhalter `{find_max}` (höchstens beim Fund) und
## `{max}` (höchstens mit der Schmiede).
@export var piece_sockets_format: String = (
	"Sockel: beim Fund bis {find_max} gewürfelt," + " in der Schmiede bis {max}"
)
## Sockel bei einer Item-Art ohne Sockel.
@export var piece_no_sockets_text: String = "Sockel: keine"
## Die Chance je Sieg; Platzhalter `{percent}` und `{conditions}`.
@export var piece_chance_format: String = "Chance: {percent} % je Sieg {conditions}"
## Die Garantie des Pech-Ausgleichs; Platzhalter `{count}` (der sichere Sieg, z. B. 40) und
## `{conditions}`.
@export var piece_guarantee_format: String = (
	"Garantie: spätestens beim {count}. Sieg ohne Fund" + " (es zählen Siege {conditions})"
)

@export_group("Selbstbrand")
## Überschrift des Selbstbrands.
@export var self_burn_heading: String = "Selbstbrand"
## Je Unikat mit Selbstbrand; Platzhalter `{name}` und `{percent}` (Anteil des maximalen Lebens je
## Sekunde).
@export var self_burn_piece_format: String = (
	"{name} lässt dich brennen: Im Dungeon und im Boss-Kampf verlierst du jede Sekunde {percent} %"
	+ " deines maximalen Lebens."
)
## Was für jeden Selbstbrand gilt, eine Zeile je Gedanke.
@export var self_burn_lines: Array[String] = [
	(
		"Der Brand ist kein Treffer: Er geht an der Barriere vorbei, löst keine Treffer-Effekte aus,"
		+ " unterbricht das Aufladen der Barriere nicht, wirkt auch während der Unverwundbarkeit und"
		+ " zählt nicht im Schadensmesser."
	),
	"Er tötet nie: Bei 1 Leben hört er auf.",
	"Lebensregeneration und Lebensraub wirken normal dagegen.",
	(
		"Mit dem Schlüsselknoten Geisterhaut zahlt die Barriere, gerechnet mit dem Leben, das du ohne"
		+ " Geisterhaut hättest. Ist die Barriere leer, hört der Brand auf."
	),
	"Regeln für wenig Leben („Unter N % Leben …“) sind dadurch fast immer aktiv.",
]

@export_group("Begriffe")
## Überschrift der Begriffe.
@export var terms_heading: String = "Begriffe der Unikate"
## Die Begriffe; jeder steht als Zeile mit „i“-Tooltip.
@export var terms: Array[StatTermDef] = []


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	var templates: Dictionary[String, PackedStringArray] = {
		"name_separator": PackedStringArray(),
		"alternative_separator": PackedStringArray(),
		"rules_heading": PackedStringArray(),
		"find_heading": PackedStringArray(),
		"piece_source_format": PackedStringArray(["slot", "boss", "conditions"]),
		"piece_base_format": PackedStringArray(["names", "tiers"]),
		"piece_quality_format": PackedStringArray(["quality"]),
		"piece_sockets_format": PackedStringArray(["find_max", "max"]),
		"piece_no_sockets_text": PackedStringArray(),
		"piece_chance_format": PackedStringArray(["percent", "conditions"]),
		"piece_guarantee_format": PackedStringArray(["count", "conditions"]),
		"self_burn_heading": PackedStringArray(),
		"self_burn_piece_format": PackedStringArray(["name", "percent"]),
		"terms_heading": PackedStringArray(),
	}
	for property_name in templates:
		problems.append_array(
			ConfigChecks.find_template_problems(
				property_name, get(property_name), templates[property_name]
			)
		)
	for lines_name: String in ["rules_lines", "find_lines", "self_burn_lines"]:
		var lines: Array[String] = get(lines_name)
		if lines.is_empty() or lines.has(""):
			problems.append("%s: leer oder mit leerer Zeile." % lines_name)
	if not "".join(rules_lines).contains("{essence}"):
		problems.append("rules_lines braucht {essence}.")
	if terms.is_empty():
		problems.append("terms braucht mindestens einen Begriff.")
	for term_index in terms.size():
		if terms[term_index] == null:
			problems.append("terms[%d] fehlt." % term_index)
			continue
		for problem in terms[term_index].validate():
			problems.append("terms[%d]: %s" % [term_index, problem])
	return problems
