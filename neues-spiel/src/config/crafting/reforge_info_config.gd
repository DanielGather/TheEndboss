class_name ReforgeInfoConfig
extends Resource
## Die Texte der Seite „Schmiede“ in der Enzyklopädie (PRD Item-Umschmieden 8, Regel 12;
## `ReforgeInfoBuilder`): die Werkbank, Neu würfeln mit Kosten, die Essenzen mit Tier-Fenster und
## Fundort, die Herkunfts-Grenze, Sockel, Qualität, Verderben mit Ausgängen und Chancen und die
## Begriffe mit „i“. Hängt an der `DungeonInfoUiConfig` (`reforge_info`). Alle Zahlen kommen aus den
## Configs des Spiels (`ReforgeConfig`, `ItemCorruptionConfig`, `EssenceDef`, `GearSourceDef`,
## Beute-Tabellen) und werden in die Vorlagen eingesetzt.

@export_group("Seite")
## Akzentfarbe der Seite (Regel 14): Farbe der ersten Überschrift, Glut-Orange wie der Schritt
## „Neu würfeln“ (etwa 9 : 1 zum dunklen Hintergrund).
@export var accent_color: Color = Color(1.0, 0.6, 0.3)
## Trennzeichen zwischen Teilen einer Zeile (Fenster, Kosten, Chancen).
@export var separator: String = " · "
## Trennt Namen in einer Aufzählung.
@export var name_separator: String = ", "

@export_group("Werkbank")
## Überschrift der Werkbank.
@export var intro_heading: String = "Werkbank"
## Die Regeln der Werkbank; Platzhalter `{steps}` (Namen der Schritte in ihrer Reihenfolge).
@export var intro_lines: Array[String] = [
	(
		"Die Schmiede steht im Lager. Sie stellt keine Ausrüstung her: Die fällt im Dungeon und bei"
		+ " Bossen."
	),
	(
		"In ihrer Werkbank schmiedest du Rüstung und Schmuck um: das Stück auf den Platz ziehen oder"
		+ " im Raster mit Rechtsklick wählen. Es darf dabei im aktiven Raster liegen."
	),
	"Die Schritte: {steps}. Keiner lässt sich rückgängig machen.",
	"Stäbe und Rahmen lassen sich nicht umschmieden.",
]

@export_group("Neu würfeln")
## Was „Neu würfeln“ tut, eine Zeile je Gedanke (Überschrift ist der Name des Schritts).
@export var reroll_lines: Array[String] = [
	(
		"Würfelt beide Affixe neu: Affix, Tier und Wurf, aus dem Pool der Item-Art. Grundwert,"
		+ " Qualität, Sockel, Relikte und Kunstwerk-Effekt bleiben."
	),
	"Danach zeigt die Werkbank die alten Affixe blass daneben.",
]
## Die Kosten eines Wurfs; Platzhalter `{count}` (Barren je Wurf) und `{ingots}` (Barren je
## Herkunft, `ingot_group_format`).
@export var reroll_cost_format: String = (
	"Kosten je Wurf: eine Essenz und {count} Barren," + " je nach Herkunft des Stücks ({ingots})"
)
## Eine Barren-Sorte mit ihren Herkünften; Platzhalter `{ingot}` und `{origins}`.
@export var ingot_group_format: String = "{ingot}: {origins}"
## Wie das Tier im Fenster der Essenz fällt; Platzhalter `{worse}` und `{better}` (Prozent bei
## einem Fenster aus zwei Tiers).
@export var reroll_weights_format: String = (
	"Jeder Affix würfelt sein Tier im Fenster der Essenz für sich: bei zwei Tiers das schlechtere"
	+ " mit {worse} %, das bessere mit {better} %."
)

@export_group("Essenzen")
## Überschrift der Essenzen beim Neu würfeln.
@export var essences_heading: String = "Essenzen beim Neu würfeln"
## Zeilen vor den Essenzen.
@export var essences_lines: Array[String] = [
	(
		"Die Essenz bestimmt das Tier-Fenster der neuen Affixe. Essenzen fallen bei Elite-Gegnern,"
		+ " in Truhen und beim Schatz-Goblin (Seite Beute), entstehen beim Einschmelzen, und zwei"
		+ " gleiche werden in der Essenz-Tasche zu einer größeren."
	),
]
## Eine Essenz; Platzhalter `{essence}`, `{tiers}` (ihr Fenster) und `{sources}` (wo sie fällt).
@export var essence_line_format: String = "{essence}: {tiers}{sources}"
## Wo eine Essenz bei Elite-Gegnern fällt; Platzhalter `{sources}` (die Dungeons mit Stufen).
@export var essence_sources_format: String = " · im Dungeon: {sources}"
## Ein Dungeon, in dem sie ab einer Stufe fällt; Platzhalter `{dungeon}` und `{tier}`.
@export var essence_source_from_format: String = "{dungeon} ab Stufe {tier}"
## Ein Dungeon, in dem sie nur auf einigen Stufen fällt; Platzhalter `{dungeon}`, `{min}` und
## `{max}`.
@export var essence_source_band_format: String = "{dungeon} auf Stufe {min}–{max}"
## Ein Dungeon, in dem sie auf jeder Stufe fällt; Platzhalter `{dungeon}`.
@export var essence_source_always_format: String = "{dungeon}"
## Statt der Fundorte, wenn sie in keinem Dungeon fällt.
@export var essence_no_source_text: String = " · nur durch Zusammenführen und Einschmelzen"
## Stückzahl-Affixe beim Neu würfeln.
@export var count_affix_rule_text: String = (
	"Stückzahl-Affixe erscheinen nur, wenn die Herkunft des Stücks" + " sie auch fallen lässt."
)
## Ein Stückzahl-Affix, den nicht jede Essenz erlaubt; Platzhalter `{affix}` (z. B. "+1 Geschoss")
## und `{essences}`.
@export var count_affix_essences_format: String = "{affix} nur mit diesen Essenzen: {essences}"

@export_group("Herkunfts-Grenze")
## Überschrift der Herkunfts-Grenze.
@export var cap_heading: String = "Herkunfts-Grenze"
## Die Regel der Grenze.
@export var cap_lines: Array[String] = [
	(
		"Beim Neu würfeln wird kein Affix besser als das beste Tier, das die Herkunft des Stücks"
		+ " geben kann. Ein besseres Tier aus der Essenz wird auf diese Grenze gesetzt; die Werkbank"
		+ " zeigt das vor dem Wurf."
	),
	"Nur „Überladen“ beim Verderben hebt ein Stück darüber.",
]
## Die Grenzen je Herkunft; Platzhalter `{caps}` (`cap_part_format`, mit `separator`).
@export var caps_format: String = "Höchstens: {caps}"
## Die Grenze einer Herkunft; Platzhalter `{origin}` und `{tier}`.
@export var cap_part_format: String = "{origin} T{tier}"
## Ein Beispiel mit der besten Essenz; Platzhalter `{essence}`, `{tiers}` (ihr Fenster), `{origin}`
## und `{tier}` (was daraus wird).
@export var cap_example_format: String = (
	"Beispiel: {essence} ({tiers}) auf einem Stück" + " der Herkunft {origin} ergibt T{tier}."
)

@export_group("Sockel hinzufügen")
## Was der Schritt tut; Platzhalter `{slots}` (Teile mit Sockeln) und `{max}` (höchste Zahl).
@export var socket_lines: Array[String] = [
	(
		"Gibt einem Stück ({slots}) einen weiteren Sockel, bis höchstens {max}. Geprägte Relikte"
		+ " bleiben, wo sie sind."
	),
	"Auch ein verderbtes Stück bekommt noch Sockel.",
]
## Die Kosten je Sockel; Platzhalter `{costs}` (`socket_cost_format`, mit `separator`).
@export var socket_costs_format: String = "Kosten: {costs}"
## Ein Sockel; Platzhalter `{number}` (der wievielte), `{count}` und `{item}`.
@export var socket_cost_format: String = "{number}. Sockel {count} × {item}"

@export_group("Qualität neu würfeln")
## Was der Schritt tut; Platzhalter `{count}`, `{item}` (Kosten) und `{confirm}` (ab dieser
## Qualität fragt die Werkbank nach).
@export var quality_lines: Array[String] = [
	(
		"Würfelt die Qualität mit den Chancen des Funds neu, für {count} × {item}. Sie kann auch"
		+ " schlechter werden; ab {confirm} fragt die Werkbank vorher nach."
	),
	(
		"Wird ein Stück zum Kunstwerk, bekommt es einen Effekt aus dem Pool seiner Art. Verliert es"
		+ " die Stufe, verliert es auch den Effekt."
	),
]
## Eine Qualität mit ihrer Chance; Platzhalter `{quality}` und `{chance}` (Prozent).
@export var quality_chance_format: String = "{quality}: {chance} %"

@export_group("Boss-Ressourcen")
## Überschrift des Abschnitts über die Schritte mit Boss-Ressource (Item-Umbau Teil 3).
@export var boss_steps_heading: String = "Schritte mit Boss-Ressourcen"
## Was für alle diese Schritte gilt.
@export var boss_steps_lines: Array[String] = [
	(
		"Vier Schritte brauchen eine Ressource, die nur ein Boss fallen lässt; im Laden gibt es sie"
		+ " nicht. Jeder Schritt verbraucht 1 Stück."
	),
	"Verderbte Stücke, Unikate, Stäbe und Rahmen lassen sich damit nicht verändern.",
]
## Ein Schritt; Platzhalter `{step}` (Name), `{item}` (Ressource) und `{description}`.
@export var boss_step_format: String = "{step} ({item}): {description}"
## Woher die Ressource eines Schritts kommt, aus der Material-Tabelle des Bosses; Platzhalter
## `{item}` (die Ressource), `{boss}` und `{amounts}` (je Zahl der Bedingungen
## `boss_step_conditions_format`, mit `separator`).
@export var boss_step_source_format: String = "Quelle: {boss} – {amounts}"
## Die Menge mit so vielen Bedingungen; Platzhalter `{conditions}` und `{amount}`.
@export var boss_step_conditions_format: String = "{conditions}: {amount}"
## Die Menge bei einem Boss, der immer dasselbe gibt; Platzhalter `{amount}`.
@export var boss_step_untiered_format: String = "{amount} je Sieg"
## Eine sichere Menge; Platzhalter `{count}` (Zahl oder Bereich).
@export var boss_step_amount_format: String = "{count} Stück"
## Eine Menge mit Chance; Platzhalter `{percent}` und `{count}`.
@export var boss_step_chance_format: String = "mit {percent} % {count} Stück"
## Zusatz an der Zeile einer Boss-Ressource auf der Beute-Seite des Bosses
## (`BossLootInfoBuilder`): wofür sie gut ist. Platzhalter `{line}` (die Zeile) und `{step}`.
@export var boss_resource_use_format: String = "{line} · für „{step}“ in der Schmiede"

@export_group("Verderben")
## Überschrift des Abschnitts; nicht nur „Verderben“, weil die Seite der Runen so einen
## Abschnitt hat.
@export var corruption_heading: String = "Ausrüstung verderben"
## Was der Schritt tut; Platzhalter `{count}` und `{item}` (Kosten).
@export var corruption_lines: Array[String] = [
	(
		"Verdirbt ein Stück für {count} × {item}, einmal und mit genau einem der Ausgänge unten. Die"
		+ " Werkbank zeigt die Chancen vorher und fragt nach; das lässt sich nicht rückgängig machen."
	),
	(
		"Das Stück geht nie verloren. Danach ist es verderbt: kein Neu würfeln, kein Qualitäts-Wurf,"
		+ " kein zweites Verderben. Sockel hinzufügen, Prägen, Einschmelzen, Verkaufen und Ausrüsten"
		+ " gehen weiter."
	),
	"Verderbte Stücke tragen im Raster die Marke der verderbten Runen.",
]
## Ein Ausgang; Platzhalter `{name}`, `{percent}` und `{description}`.
@export var outcome_format: String = "{name} – {percent} %: {description}"
## Das Fenster des dritten Affixes je Herkunft; Platzhalter `{windows}` (`third_affix_part_format`,
## mit `separator`).
@export var third_affix_windows_format: String = "Fenster des dritten Affixes: {windows}"
## Das Fenster einer Herkunft; Platzhalter `{origin}` und `{tiers}`.
@export var third_affix_part_format: String = "{origin} {tiers}"
## Verweis auf die Seite der Schwarzglut.
@export var corruption_more_text: String = (
	"Woher die Schwarzglut kommt, steht auf der Seite" + " „Schwarzglut und Verderben“."
)

@export_group("Begriffe")
## Überschrift der Begriffe.
@export var terms_heading: String = "Begriffe der Schmiede"
## Die Begriffe; jeder steht als Zeile mit „i“-Tooltip.
@export var terms: Array[StatTermDef] = []


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	var templates: Dictionary[String, PackedStringArray] = {
		"separator": PackedStringArray(),
		"name_separator": PackedStringArray(),
		"intro_heading": PackedStringArray(),
		"reroll_cost_format": PackedStringArray(["count", "ingots"]),
		"ingot_group_format": PackedStringArray(["ingot", "origins"]),
		"reroll_weights_format": PackedStringArray(["worse", "better"]),
		"essences_heading": PackedStringArray(),
		"essence_line_format": PackedStringArray(["essence", "tiers", "sources"]),
		"essence_sources_format": PackedStringArray(["sources"]),
		"essence_source_from_format": PackedStringArray(["dungeon", "tier"]),
		"essence_source_band_format": PackedStringArray(["dungeon", "min", "max"]),
		"essence_source_always_format": PackedStringArray(["dungeon"]),
		"essence_no_source_text": PackedStringArray(),
		"count_affix_rule_text": PackedStringArray(),
		"count_affix_essences_format": PackedStringArray(["affix", "essences"]),
		"cap_heading": PackedStringArray(),
		"caps_format": PackedStringArray(["caps"]),
		"cap_part_format": PackedStringArray(["origin", "tier"]),
		"cap_example_format": PackedStringArray(["essence", "tiers", "origin", "tier"]),
		"socket_costs_format": PackedStringArray(["costs"]),
		"socket_cost_format": PackedStringArray(["number", "count", "item"]),
		"quality_chance_format": PackedStringArray(["quality", "chance"]),
		"outcome_format": PackedStringArray(["name", "percent", "description"]),
		"third_affix_windows_format": PackedStringArray(["windows"]),
		"third_affix_part_format": PackedStringArray(["origin", "tiers"]),
		"boss_steps_heading": PackedStringArray(),
		"boss_step_format": PackedStringArray(["step", "item", "description"]),
		"boss_step_source_format": PackedStringArray(["boss", "amounts"]),
		"boss_step_conditions_format": PackedStringArray(["conditions", "amount"]),
		"boss_step_untiered_format": PackedStringArray(["amount"]),
		"boss_step_amount_format": PackedStringArray(["count"]),
		"boss_step_chance_format": PackedStringArray(["percent", "count"]),
		"boss_resource_use_format": PackedStringArray(["line", "step"]),
		"corruption_heading": PackedStringArray(),
		"corruption_more_text": PackedStringArray(),
		"terms_heading": PackedStringArray(),
	}
	for property_name in templates:
		problems.append_array(
			ConfigChecks.find_template_problems(
				property_name, get(property_name), templates[property_name]
			)
		)
	for lines_name: String in [
		"intro_lines",
		"reroll_lines",
		"essences_lines",
		"cap_lines",
		"socket_lines",
		"quality_lines",
		"boss_steps_lines",
		"corruption_lines",
	]:
		var lines: Array[String] = get(lines_name)
		if lines.is_empty() or lines.has(""):
			problems.append("%s: leer oder mit leerer Zeile." % lines_name)
	if terms.is_empty():
		problems.append("terms braucht mindestens einen Begriff.")
	for term_index in terms.size():
		if terms[term_index] == null:
			problems.append("terms[%d] fehlt." % term_index)
			continue
		for problem in terms[term_index].validate():
			problems.append("terms[%d]: %s" % [term_index, problem])
	return problems
