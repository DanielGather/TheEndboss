class_name CorruptionInfoConfig
extends Resource
## Die Texte der Seite „Schwarzglut und Verderben“ im Regeln-Fenster und in der Enzyklopädie und des
## Abschnitts „Barriere“ (PRD Barriere/Schwarzglut/Verderben 7, Regel 12; `CorruptionInfoBuilder`).
## Nur Text und die Farbe der Seite; die Zahlen kommen aus den Configs (Schwarzglut, Verderben,
## Boni, Runenstufen, Gold-Kugel, Barriere). Hängt an `RuneCorruptionConfig.info`. Die Vorlagen
## haben benannte Platzhalter in geschweiften Klammern; `validate()` prüft, dass jeder da ist.

@export_group("Seite")
## Akzentfarbe der Seite (Regel 14): Überschriften der Abschnitte. Glutrot wie das Fenster
## „Schwarzglut“ beim Juwelier (mindestens 4,5 : 1 auf dem dunklen Grund).
@export var accent_color: Color = Color(0.95, 0.32, 0.36, 1.0)

@export_group("Schwarzglut")
## Überschrift des Abschnitts über die Schwarzglut.
@export var black_ember_heading: String = "Schwarzglut"
## Wofür die Schwarzglut gut ist; Platzhalter `{description}` (Beschreibung des Items).
@export_multiline var black_ember_intro_format: String = (
	"{description} Sie bezahlt das Verderben von Runen beim Juwelier und von Ausrüstung in der"
	+ " Schmiede (Seite Schmiede)."
)
## Quelle Boss-Sieg; Platzhalter `{conditions}`, `{quantity}`, `{higher_conditions}`,
## `{higher_quantity}`, `{untiered}` (der Archivar, immer gleich).
@export_multiline var boss_source_format: String = (
	"Boss-Sieg {conditions}: {quantity}, {higher_conditions}: "
	+ "{higher_quantity}. Der Archivar gibt immer {untiered} je Sieg."
)
## Quelle Dungeon; Platzhalter `{elite}` und `{goblin}` (Chance in Prozent).
@export_multiline var dungeon_source_format: String = (
	"Im Dungeon: jeder erlegte Elite mit {elite} % Chance, der Schatz-Goblin mit "
	+ "{goblin} %. Sie liegt dann am Boden und zählt am Laufende zur Beute."
)

@export_group("Zerlegen")
## Überschrift des Abschnitts über das Zerlegen.
@export var dismantle_heading: String = "Rune zerlegen"
## Die Regel; Platzhalter `{min_level}` und `{quantity}`.
@export_multiline var dismantle_format: String = (
	"Beim Juwelier („Schwarzglut…“, Reiter „Zerlegen“) wird eine "
	+ "Unterstützungs-Rune ab Stufe {min_level} aus dem Lager zu {quantity} "
	+ "Schwarzglut. Auch verderbte Runen lassen sich zerlegen, niedrigere Stufen "
	+ "nicht."
)

@export_group("Verderben")
## Überschrift des Abschnitts über das Verderben.
@export var corruption_heading: String = "Verderben"
## Die Regeln von oben nach unten; Platzhalter `{cost}` (Schwarzglut je Verderben).
@export var corruption_rule_lines: Array[String] = [
	(
		"Beim Juwelier („Schwarzglut…“, Reiter „Verderben“) setzt du eine "
		+ "Unterstützungs-Rune aus dem Lager und {cost} Schwarzglut ein. "
		+ "Fertigkeits-Runen und Runen im Stab lassen sich nicht verderben."
	),
	(
		"Es kommt genau einer der fünf Ausgänge unten; die Chancen stehen auch im "
		+ "Fenster. Das lässt sich nicht rückgängig machen."
	),
	(
		"Eine verderbte Rune ist ein Einzelstück: nicht stapelbar, nicht verschmelzbar "
		+ "und nicht ein zweites Mal zu verderben. Einsetzen, herausnehmen und zerlegen "
		+ "geht wie bei jeder Rune."
	),
]
## Die Namen der Ausgänge in der Reihenfolge von `RuneCorruption.Result` (Zusatzbonus, Überladen,
## Umformung, Nichts, Zerbricht).
@export var outcome_names: Array[String] = [
	"Zusatzbonus",
	"Überladen",
	"Umformung",
	"Nichts",
	"Zerbricht",
]
## Was jeder Ausgang tut, in derselben Reihenfolge. Platzhalter `{max_level}` (Grenze des
## Verschmelzens) und `{max_item_level}` (höchste Stufe als Item).
@export var outcome_texts: Array[String] = [
	"Die Rune bekommt einen der Zusatzboni unten.",
	"Stufe +1, auch von Stufe {max_level} auf {max_item_level}.",
	"Sie wird zu einer anderen Unterstützungs-Rune derselben Stufe.",
	"Sie ist nur verderbt.",
	"Die Rune ist weg, die Schwarzglut auch.",
]
## Zeile eines Ausgangs; Platzhalter `{name}`, `{percent}` (Chance) und `{text}`.
@export var outcome_format: String = "{name} ({percent} %): {text}"

@export_group("Zusatzboni")
## Überschrift des Abschnitts über die Zusatzboni.
@export var bonuses_heading: String = "Zusatzboni"
## Wie die Boni gewürfelt werden; Platzhalter `{common}` und `{double}` (Anteil der Gruppen in
## Prozent), `{common_count}` und `{double_count}` (Zahl der Boni), `{common_each}` und
## `{double_each}` (Chance eines bestimmten Bonus je Verderben in Prozent).
@export_multiline var bonuses_rule_format: String = (
	"Gewöhnliche Boni ({common_count}) teilen sich {common} % des Ausgangs "
	+ "„Zusatzbonus“, zweischneidige mit Vorteil und Preis ({double_count}) {double} "
	+ "%. Je Verderben kommt ein bestimmter gewöhnlicher Bonus mit rund {common_each} "
	+ "%, ein zweischneidiger mit rund {double_each} %."
)
## Wo die Boni wirken und wann sie in der Enzyklopädie stehen.
@export_multiline var bonuses_scope_text: String = (
	"Ein Bonus wirkt auf den Zauber der Fertigkeits-Rune im selben Stab, im Dungeon "
	+ "und im Boss-Kampf, wenn nichts anderes dasteht. In der Enzyklopädie steht er, "
	+ "sobald du ihn einmal bekommen hast; vorher bleibt sein Abschnitt verdeckt."
)
## Zeile mit der Wirkung eines Bonus; Platzhalter `{kind}` (Gruppe) und `{text}` (Beschreibung mit
## Zahlen).
@export var bonus_line_format: String = "{kind}: {text}"
## Name der Gruppe der gewöhnlichen Boni.
@export var common_kind_text: String = "Gewöhnlich"
## Name der Gruppe der zweischneidigen Boni.
@export var double_edged_kind_text: String = "Zweischneidig"
## Zeile mit den Elementen, aus denen ein Bonus würfelt; Platzhalter `{elements}`.
@export var bonus_elements_format: String = "Gewürfelt wird eines davon: {elements}."
## Trenner zwischen Namen in einer Aufzählung.
@export var name_separator: String = ", "

@export_group("Runenstufen über 3")
## Überschrift; Platzhalter `{max_level}` (Grenze des Verschmelzens).
@export var levels_heading_format: String = "Runenstufen über {max_level}"
## Die Regeln von oben nach unten; Platzhalter `{max_level}`, `{max_item_level}` und
## `{max_effective_level}`.
@export var levels_lines: Array[String] = [
	(
		"Verschmelzen endet bei Stufe {max_level}. Als Item gibt es höchstens Stufe "
		+ "{max_item_level}, und nur durch Überladen."
	),
	(
		"Eine Rune im Stab wirkt auf der Stufe ihres Items plus aller Zuschläge: "
		+ "Stabeigenschaft Lehrmeister, Aderlass, Einzelgängerin und eine Leitrune im "
		+ "Platz links daneben. Die Zuschläge stapeln frei; eine Rune hat aber nur einen "
		+ "Ausgang."
	),
	(
		"Werte gibt es bis Stufe {max_effective_level}, die Seite „Stäbe und Runen“ "
		+ "nennt sie je Rune. Liegt die Summe darüber, wirkt die Rune als Stufe "
		+ "{max_effective_level}; nie unter Stufe 1."
	),
	(
		"Die Reihenfolge der Plätze gehört zum Build: Das Runen-Fenster zeigt je Platz "
		+ "„Stufe X, wirkt als Stufe Y“ mit den Gründen."
	),
]
## Das Rechenbeispiel (überladene Rune neben einer Leitrune in einem Stab mit Lehrmeister);
## Platzhalter `{derivation}` (Herleitung wie im Runen-Fenster).
@export_multiline var levels_example_format: String = (
	"Rechenbeispiel, eine überladene Rune neben einer Leitrune in einem Stab mit "
	+ "Lehrmeister: {derivation}."
)

@export_group("Gold-Kugeln")
## Überschrift des Abschnitts über die Gold-Kugeln.
@export var gold_orb_heading: String = "Gold-Kugeln"
## Die Regel; Platzhalter `{gold}` (Gold je Kugel auf Stufe 1) und `{per_tier}` (mehr je Stufe).
@export_multiline var gold_orb_format: String = (
	"Krits eines Zaubers mit Goldader lassen manchmal eine Gold-Kugel fallen. Sie "
	+ "fliegt wie eine EXP-Kugel zur Figur, auch der Magnet zieht sie. Jede ist "
	+ "{gold} Gold wert, auf jeder höheren Dungeon-Stufe {per_tier} mehr. Das Gold "
	+ "wird am Laufende gebucht, auch bei einer Niederlage; was dann noch liegt, "
	+ "verfällt."
)

@export_group("Barriere")
## Die Barriere: Aufladen und Akzentfarbe (dieselbe .tres wie `PlayerCombatConfig.barrier`).
@export var barrier: BarrierConfig = null
## Überschrift des Abschnitts über die Barriere (Seiten „Begriffe“ und „Charakterwerte“).
@export var barrier_heading: String = "Barriere"
## Die Regeln von oben nach unten; Platzhalter `{delay}` (Wartezeit in Sekunden), `{percent}`
## (Aufladen je Sekunde), `{full}` (Sekunden bis voll) und `{per_cell}` (Barriere je Feld des
## Rahmen-Typs „Schutz“).
@export var barrier_lines: Array[String] = [
	(
		"Die Barriere ist eine zweite Schicht vor dem Leben: Schaden trifft zuerst sie, "
		+ "der Rest das Leben."
	),
	(
		"Nach {delay} s ohne Treffer lädt sie {percent} % der vollen Barriere je "
		+ "Sekunde (in {full} s voll). Jeder Treffer setzt die Wartezeit neu, auch einer, "
		+ "den sie ganz schluckt."
	),
	(
		"Heilung, Regeneration und Lebensraub füllen nur das Leben, nie die Barriere; "
		+ "Heilungsreduktion trifft sie nicht."
	),
	(
		"Tödliche Boss-Mechaniken gehen an ihr vorbei, Treffer mit einem Anteil des "
		+ "Lebens trifft sie zuerst. Was auf deinen Lebensanteil schaut, zählt nur das "
		+ "Leben."
	),
	(
		"Quellen: Rahmen-Typ „Schutz“ (+{per_cell} Barriere je belegtes Feld), der "
		+ "Zusatzbonus Schildfunke, im Passivbaum der Cluster Schutzwall, die Meisterschaft "
		+ "Schutzschicht und der Schlüsselknoten Geisterhaut (dein Leben wird zu Barriere), "
		+ "dazu in den Berufungen die Knoten Blutschild und Frostmantel (je +10 Barriere), "
		+ "die Kernregel Überfluss (Überheilung wird zu Barriere) und die Kernregel "
		+ "Eispanzer (Frostweber: jedes Einfrieren füllt sie, im Boss-Kampf das "
		+ "Spröde-Werden des Bosses). Gilt im Dungeon und im Boss-Kampf."
	),
]


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	var templates: Dictionary[String, PackedStringArray] = {
		"black_ember_intro_format": PackedStringArray(["description"]),
		"boss_source_format":
		PackedStringArray(
			["conditions", "quantity", "higher_conditions", "higher_quantity", "untiered"]
		),
		"dungeon_source_format": PackedStringArray(["elite", "goblin"]),
		"dismantle_format": PackedStringArray(["min_level", "quantity"]),
		"outcome_format": PackedStringArray(["name", "percent", "text"]),
		"bonuses_rule_format":
		PackedStringArray(["common", "double", "common_each", "double_each"]),
		"bonus_line_format": PackedStringArray(["kind", "text"]),
		"bonus_elements_format": PackedStringArray(["elements"]),
		"levels_heading_format": PackedStringArray(["max_level"]),
		"levels_example_format": PackedStringArray(["derivation"]),
		"gold_orb_format": PackedStringArray(["gold", "per_tier"]),
	}
	for template_name in templates:
		problems.append_array(
			ConfigChecks.find_template_problems(
				template_name, String(get(template_name)), templates[template_name]
			)
		)
	for text_name: String in [
		"black_ember_heading",
		"dismantle_heading",
		"corruption_heading",
		"bonuses_heading",
		"bonuses_scope_text",
		"common_kind_text",
		"double_edged_kind_text",
		"gold_orb_heading",
		"barrier_heading",
	]:
		if String(get(text_name)).strip_edges().is_empty():
			problems.append("%s darf nicht leer sein." % text_name)
	for list_name: String in ["outcome_names", "outcome_texts"]:
		var count := (get(list_name) as Array).size()
		if count != RuneCorruption.Result.size():
			problems.append(
				"%s braucht %d Texte (hat %d)." % [list_name, RuneCorruption.Result.size(), count]
			)
	for list_name: String in ["corruption_rule_lines", "levels_lines", "barrier_lines"]:
		if (get(list_name) as Array).is_empty():
			problems.append("%s ist leer." % list_name)
	if barrier == null:
		problems.append("barrier fehlt.")
	return problems
