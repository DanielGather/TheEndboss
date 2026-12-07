class_name TriggerInfoConfig
extends Resource
## Die Texte der Seite „Zweitzauber und Auslöser“ im Regeln-Fenster und in der Enzyklopädie
## (PRD Zauber, Auslöser, Runenwörter 7, Etappe 12, Regel 12; `TriggerInfoBuilder`):
## Bindungsplatz, Auslöser und Sperrzeit, was ein ausgelöster Zauber je Zauber tut, die
## Auslöser-Runen und die drei auslösenden Unterstützungs-Runen. Zahlen stehen nicht hier, sie
## kommen als Platzhalter aus den Configs. Ein Text darf keinen Namen in gebeugter Form enthalten
## („Widerhalls“), sonst ließe das Verdecken der Enzyklopädie Reste wie „???s“ stehen.

## Platzhalter, die `rules_lines` nutzen dürfen.
const RULES_PLACEHOLDERS: Array[String] = ["staffs", "percent"]
## Platzhalter, die `cast_lines` nutzen dürfen.
const CAST_PLACEHOLDERS: Array[String] = ["beam_s", "spirit_s", "max_spirits"]
## Platzhalter, die `trigger_intro_lines` nutzen dürfen.
const TRIGGER_PLACEHOLDERS: Array[String] = ["merge_count", "max_level"]

@export_group("Seite")
## Akzentfarbe der Seite (Regel 14): Überschriften der Regeln. Ein helles Türkis, anders als die
## Farben der Zauber und der Auslöser-Runen.
@export var accent_color: Color = Color(0.56, 0.9, 0.84)

@export_group("Zweitzauber")
## Überschrift der Regeln.
@export var rules_heading: String = "Zweitzauber"
## Die Regeln, je Eintrag eine Zeile. Platzhalter: {staffs} = die Stäbe mit Bindungsplatz,
## {percent} = Schadensanteil eines ausgelösten Zaubers.
@export var rules_lines: Array[String] = [
	(
		"Nur die Boss-Stäbe haben einen Bindungsplatz und einen Auslöser-Platz: {staffs}. Beide"
		+ " zählen nicht zu den Plätzen der Unterstützungs-Runen."
	),
	(
		"Im Bindungsplatz steckt eine zweite Fertigkeits-Rune, der gebundene Zauber. Er wirkt nie"
		+ " von selbst, nur wenn die Rune im Auslöser-Platz ihn zündet. Ohne Auslöser-Rune tut er"
		+ " nichts. Dieselbe Fertigkeits-Rune kann nicht in beiden Plätzen stecken."
	),
	(
		"Ein ausgelöster Zauber wirkt einmal, mit {percent} % seines Schadens, am Ziel des"
		+ " Auslösers; ohne Ziel an der Figur oder am nächsten Gegner."
	),
	(
		"Die Unterstützungs-Runen des Stabs und die Karten des Laufs gelten nur für den"
		+ " Hauptzauber. Der gebundene Zauber hat sein eigenes Element und legt dessen Zustand auf;"
		+ " Schlüsselknoten und Berufung gelten, wo sie zu seinen Tags passen, im Dungeon auch die"
		+ " Talente seines eigenen Zaubers."
	),
	(
		"Sperrzeit: Nach dem Zünden löst eine Auslöser-Rune eine Weile nicht erneut aus, auch wenn"
		+ " viele Geschosse zugleich kritisch treffen."
	),
	(
		"Nur der Hauptzauber löst aus: Was der gebundene Zauber, ein Widerhall oder eine Nova trifft"
		+ " oder tötet, zündet nichts. So entsteht keine Kette."
	),
	"Im Boss-Kampf zählen als Kill nur die Diener des Bosses, keine Käfige, Siegel oder Kristalle.",
	(
		"Zündet ein Auslöser, läuft ein Lichtfaden in der Farbe des gebundenen Zaubers vom Auslöser"
		+ " zur Stabspitze, und sein Platz in der Fähigkeitsleiste (Rechtsklick) blitzt auf. Dort"
		+ " steht auch die Sperrzeit."
	),
	"Ausgelöste Geschosse, die die Arena verlassen, heilen den Warlock wie jeder Fehlschuss.",
]

@export_group("Ausgelöstes Wirken")
## Überschrift des Abschnitts.
@export var cast_heading: String = "Was ein ausgelöster Zauber tut"
## Je Zauber ein Satz, der mit seinem Namen beginnt. Platzhalter: {beam_s} = Dauer des Strahls in
## Sekunden, {spirit_s} = Lebensdauer eines zusätzlichen Geists, {max_spirits} = Höchstzahl.
@export var cast_lines: Array[String] = [
	"Feuerball: ein Geschoss von der Stabspitze auf das Ziel.",
	"Kettenblitz: eine Kette ab dem Ziel.",
	"Pulsschlag: ein Puls um die Figur.",
	"Frostlanze: eine Lanze von der Stabspitze auf das Ziel.",
	"Glutstrahl: ein Strahl für {beam_s} s auf das Ziel; du läufst dabei nicht langsamer.",
	"Glutgeister: ein zusätzlicher Geist für {spirit_s} s, höchstens {max_spirits} zugleich.",
	"Runenmine: eine Mine am Ziel.",
]

@export_group("Auslöser-Runen")
## Überschrift der Regeln der Auslöser-Runen.
@export var trigger_heading: String = "Auslöser-Runen"
## Die Regeln. Platzhalter: {merge_count} = gleiche Runen je Verschmelzen, {max_level} = höchste
## Stufe.
@export var trigger_intro_lines: Array[String] = [
	(
		"Auslöser-Runen stecken nur im Auslöser-Platz eines Boss-Stabs. Sie fallen wie"
		+ " Unterstützungs-Runen aus Truhen und nach Boss-Siegen, aber seltener;"
		+ " {merge_count} gleiche verschmelzen zur nächsten Stufe, bis Stufe"
		+ " {max_level}. Verderben lassen sie sich nicht."
	),
]
## Eine Stufe einer Auslöser-Rune. Platzhalter: {level} = Stufe, {text} = Wirkung der Stufe.
@export var trigger_level_format: String = "Stufe {level}: {text}"
## Woher eine Auslöser-Rune kommt. Platzhalter: {gold} = Preis beim Händler.
@export var trigger_source_format: String = "Beim Händler auf Stufe 1 für {gold} Gold."

@export_group("Auslösende Unterstützungs-Runen")
## Überschrift des Abschnitts.
@export var support_heading: String = "Auslösende Unterstützungs-Runen"
## Einleitung, je Eintrag eine Zeile.
@export var support_intro_lines: Array[String] = [
	(
		"Sie brauchen keinen Bindungsplatz und passen zu jedem Zauber. Ihre Werte je Stufe stehen"
		+ " auf der Seite „Stäbe und Runen“."
	),
]
## Die Unterstützungs-Runen dieses Abschnitts (Kennungen aus dem Runen-Katalog).
@export var support_rune_ids: Array[StringName] = [&"reverb", &"death_spark", &"overcharge"]
## Eine dieser Runen. Platzhalter: {name}, {description}.
@export var support_line_format: String = "{name}: {description}"
## Hinweise am Ende des Abschnitts.
@export var support_note_lines: Array[String] = [
	"Todesfunke: Im Boss-Kampf zählen nur die Diener des Bosses als Kill.",
]


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	problems.append_array(_find_line_problems("rules_lines", rules_lines, RULES_PLACEHOLDERS))
	problems.append_array(_find_line_problems("cast_lines", cast_lines, CAST_PLACEHOLDERS))
	problems.append_array(
		_find_line_problems("trigger_intro_lines", trigger_intro_lines, TRIGGER_PLACEHOLDERS)
	)
	problems.append_array(
		ConfigChecks.find_template_problems(
			"trigger_level_format", trigger_level_format, PackedStringArray(["level", "text"])
		)
	)
	problems.append_array(
		ConfigChecks.find_template_problems(
			"trigger_source_format", trigger_source_format, PackedStringArray(["gold"])
		)
	)
	problems.append_array(
		ConfigChecks.find_template_problems(
			"support_line_format", support_line_format, PackedStringArray(["name", "description"])
		)
	)
	for heading: String in [rules_heading, cast_heading, trigger_heading, support_heading]:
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
