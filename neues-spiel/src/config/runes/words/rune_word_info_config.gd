class_name RuneWordInfoConfig
extends Resource
## Die Texte der Seite „Runenwörter“ im Regeln-Fenster und in der Enzyklopädie (PRD Zauber,
## Auslöser, Runenwörter 6 und 7, Etappe 15, Regel 12; `RuneWordInfoBuilder`): die Regeln, wie man
## ein Wort entdeckt, und je Wort ein Abschnitt. Ein bekanntes Wort steht mit Runenfolge und allen
## Stufen da, ein unbekanntes nur als „???“ mit der Zahl seiner Runen (F4: Runenfolgen findet man
## nur durch Ausprobieren und Runentafeln). Zahlen stehen nicht hier, sie kommen als Platzhalter aus
## den Configs. Hängt am Wort-Katalog (`RuneWordCatalog.info`).

## Platzhalter, die `rules_lines` nutzen dürfen.
const RULES_PLACEHOLDERS: Array[String] = ["max_level", "level_count"]
## Platzhalter, die `discovery_lines` nutzen dürfen.
const DISCOVERY_PLACEHOLDERS: Array[String] = ["tablet", "percent", "bosses"]

@export_group("Seite")
## Akzentfarbe der Seite (Regel 14): Überschriften der Regeln und der unbekannten Wörter. Ein helles
## Runenblau, anders als das Türkis der Auslöser, das Messing der Runentafel und die Farben der
## Wörter.
@export var accent_color: Color = Color(0.7, 0.76, 1.0)

@export_group("Regeln")
## Überschrift der Regeln.
@export var rules_heading: String = "Runenwörter"
## Die Regeln, je Eintrag eine Zeile. Platzhalter: {max_level} = höchste Stufe eines Worts aus
## seinen Runen, {level_count} = höchste Stufe mit Wortgewalt.
@export var rules_lines: Array[String] = [
	(
		"Ein Runenwort ist eine Folge bestimmter Unterstützungs-Runen in benachbarten Plätzen, in"
		+ " genau dieser Reihenfolge von links nach rechts. Steht es im Stab, wirkt zusätzlich seine"
		+ " Zusatzregel; die Runen behalten Wirkung und Preis."
	),
	(
		"Die Stufe des Worts ist die niedrigste wirkende Stufe seiner Runen, höchstens {max_level}."
		+ " Der Knoten Wortgewalt (Berufung Runenmeister) hebt sie um eins, bis Stufe {level_count}."
	),
	(
		"Verderbte Runen zählen als ihre Rune. Eine Leitrune, eine Rune, die nicht zum Zauber passt,"
		+ " und eine überstimmte Wechsel-Rune bilden kein Wort und unterbrechen die Nachbarschaft wie"
		+ " ein leerer Platz."
	),
	"Jede Rune gehört zu höchstens einem Wort; überschneiden sich zwei, gilt das weiter links.",
	(
		"Runenwörter wirken im Dungeon und im Boss-Kampf, nur für den Hauptzauber, auch solange du"
		+ " sie noch nicht kennst."
	),
	(
		"Im Runen-Fenster verbindet eine leuchtende Linie die Runen eines Worts, sein Name steht in"
		+ " seiner Farbe darunter. Am Stab im Raster sind seine Punkte verbunden."
	),
]

@export_group("Entdecken")
## Überschrift des Abschnitts.
@export var discovery_heading: String = "Runenwörter entdecken"
## Die Regeln des Entdeckens. Platzhalter: {tablet} = Name der Runentafel, {percent} = ihre Chance
## je Gold-Truhe, {bosses} = die Bosse, deren erster Sieg sicher eine gibt.
@export var discovery_lines: Array[String] = [
	(
		"Die Runenfolgen stehen nirgends. Ein Wort wird bekannt, wenn du es zum ersten Mal in einem"
		+ " Stab bildest oder eine {tablet} liest."
	),
	(
		"{tablet}: in Gold-Truhen mit {percent} % (nur solange du ein Wort noch nicht kennst) und"
		+ " sicher beim ersten Sieg (Boss: {bosses}). Du liest sie im Runen-Fenster; sie verrät ein"
		+ " zufälliges unbekanntes Wort mit seiner Runenfolge."
	),
	(
		"Bekannte Wörter stehen hier mit Runenfolge und allen Stufen, unbekannte als „???“ mit der"
		+ " Zahl ihrer Runen."
	),
]
## Trenner zwischen den Namen mehrerer Bosse in {bosses}.
@export var boss_separator: String = ", "

@export_group("Wörter")
## Überschrift eines unbekannten Worts.
@export var unknown_heading: String = "???"
## Die Zeile eines unbekannten Worts. Platzhalter: {count} = Zahl seiner Runen.
@export var unknown_line_format: String = "Ein unbekanntes Runenwort aus {count} Runen."
## Die Runenfolge eines bekannten Worts. Platzhalter: {runes} = die Namen der Runen mit dem Trenner
## der Runentafel (`RuneTabletConfig.rune_separator`).
@export var sequence_format: String = "Runenfolge: {runes}"
## Mit welchen Zaubern sich ein Wort nur bildet. Platzhalter: {tags} = die nötigen Tags.
@export var tags_format: String = "Bildet sich nur mit: {tags}"
## Eine Stufe eines Worts. Platzhalter: {level} = Stufe, {text} = Zusatzregel der Stufe.
@export var level_format: String = "Stufe {level}: {text}"
## Eine Stufe über `RuneWordCatalog.max_word_level` (nur mit Wortgewalt). Platzhalter wie
## `level_format`.
@export var bonus_level_format: String = "Stufe {level} (nur mit Wortgewalt): {text}"


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	problems.append_array(_find_line_problems("rules_lines", rules_lines, RULES_PLACEHOLDERS))
	problems.append_array(
		_find_line_problems("discovery_lines", discovery_lines, DISCOVERY_PLACEHOLDERS)
	)
	var templates: Dictionary[String, PackedStringArray] = {
		"unknown_line_format": PackedStringArray(["count"]),
		"sequence_format": PackedStringArray(["runes"]),
		"tags_format": PackedStringArray(["tags"]),
		"level_format": PackedStringArray(["level", "text"]),
		"bonus_level_format": PackedStringArray(["level", "text"]),
	}
	for property_name in templates:
		var template: String = get(property_name)
		problems.append_array(
			ConfigChecks.find_template_problems(property_name, template, templates[property_name])
		)
	for heading: String in [rules_heading, discovery_heading, unknown_heading]:
		if heading.strip_edges().is_empty():
			problems.append("Eine Überschrift der Seite ist leer.")
	return problems


## Die Zeilen sind nicht leer und nutzen nur erlaubte Platzhalter.
static func _find_line_problems(
	property_name: String, lines: Array[String], allowed: Array[String]
) -> Array[String]:
	var problems: Array[String] = []
	if lines.is_empty():
		problems.append("%s darf nicht leer sein." % property_name)
		return problems
	var placeholder := RegEx.create_from_string("\\{([a-z_]+)\\}")
	for line in lines:
		if line.strip_edges().is_empty():
			problems.append("%s hat eine leere Zeile." % property_name)
		for found in placeholder.search_all(line):
			if not allowed.has(found.get_string(1)):
				problems.append(
					'%s: unbekannter Platzhalter "{%s}".' % [property_name, found.get_string(1)]
				)
	return problems
