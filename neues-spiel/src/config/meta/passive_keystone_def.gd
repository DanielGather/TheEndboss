class_name PassiveKeystoneDef
extends Resource
## Ein Schlüsselknoten des Passivbaums (PRD Stäbe/Runen/Passivbaum 7.5): liegt am Außenrand hinter
## seinem Cluster und ändert, wie der Charakter spielt (ein Vorteil gegen einen Preis).

## Das gezeichnete Zeichen im Kern des Schlüsselknotens (PRD Berufungen und Passivbaum 5.9);
## `PassiveGlyphPainter` zeichnet es. Jeder Schlüsselknoten hat ein eigenes.
enum Glyph {
	NONE,
	## Ein Kristall mit Riss (Glaskanone).
	GLASS,
	## Ein Pfeil mit Strichen davor (Blinkfeuer).
	BLINK,
	## Ein Fadenkreuz (Scharfschütze).
	CROSSHAIR,
	## Drei Wellen (Aschenmeer).
	WAVES,
	## Ein doppelter Winkel (Schnellzauber).
	CHEVRONS,
	## Ein Wirbel (Windglut).
	SWIRL,
	## Ein Tropfen mit Plus (Trollblut).
	DROP_PLUS,
	## Ein Schild (Bollwerk).
	SHIELD,
	## Ein Tropfen mit Minus (Blutzoll).
	DROP_TOLL,
	## Eine Flamme (Seelenfeuer).
	FLAME,
	## Eine Schneeflocke (Kaltes Blut).
	SNOWFLAKE,
	## Zwei Bögen wie ein Echo (Zauberecho).
	ECHO,
	## Drei verbundene Punkte (Gleichklang).
	TRIAD,
	## Ein Punkt in zwei Ringen (Ruhepol).
	ANCHOR,
	## Drei leere Plätze (Reine Lehre).
	EMPTY_SLOTS,
	## Eine Kante mit Pfeil nach unten (Am Abgrund).
	ABYSS,
	## Ein Geist (Geisterhaut).
	GHOST,
	## Ein großer Punkt mit Winkel vorn, drei kleine dahinter (Herdenführer).
	HERD,
}

@export_group("Anzeige")
## Stabile Kennung in snake_case; der Knoten im Spielstand heißt "keystone:<id>". Nicht umbenennen.
@export var id: StringName = &""
## Name des Schlüsselknotens.
@export var display_name: String = ""
## Was er tut, für den Spieler.
@export_multiline var description: String = ""
## Das gezeichnete Zeichen im Kern (Pflicht, eigenes je Schlüsselknoten).
@export var glyph: Glyph = Glyph.NONE

@export_group("Lage")
## Der Cluster (`PassiveClusterDef.id`), hinter dem er liegt.
@export var attach_cluster_id: StringName = &""

@export_group("Wirkung")
## Was er gibt: flache Werte, Prozent-Werte, Effekte.
@export var bonus: PassiveNodeBonus


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	var snake_case := RegEx.create_from_string("^[a-z][a-z0-9_]*$")
	if snake_case.search(String(id)) == null:
		problems.append('id muss snake_case sein (ist "%s").' % id)
	if display_name.strip_edges().is_empty():
		problems.append("display_name darf nicht leer sein.")
	if description.strip_edges().is_empty():
		problems.append("description darf nicht leer sein.")
	if glyph == Glyph.NONE:
		problems.append("glyph fehlt.")
	if String(attach_cluster_id).is_empty():
		problems.append("attach_cluster_id fehlt.")
	if bonus == null:
		problems.append("bonus fehlt.")
	else:
		for problem in bonus.validate():
			problems.append("bonus: %s" % problem)
	return problems
