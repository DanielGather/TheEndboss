class_name DamageMeterInfoConfig
extends Resource
## Die Texte der Seite „Schadensstatistik“ im Regeln-Fenster und in der Enzyklopädie (PRD
## Damage-Meter A9, Regel 12; `DamageMeterInfoBuilder`): was das Meter zählt und die Begriffe mit
## „i“-Tooltip.
## Hängt an der `DungeonInfoUiConfig` (`damage_meter_info`), damit der Builder sie über den
## `GameContent` erreicht. Nur Text, keine Spielwerte.

@export_group("Erklärung")
## Überschrift der Erklärung.
@export var intro_heading: String = "Was das Damage-Meter zählt"
## Die Erklärung, eine Zeile je Gedanke.
@export var intro_lines: Array[String] = [
	(
		"Das Damage-Meter zeigt im Dungeon und im Boss-Kampf (auch am Übungsziel), wie viel Schaden"
		+ " jeder Zauber, jede Karte und jede andere Quelle macht. Taste T blendet es ein und aus;"
		+ " verschieben kannst du es an der Kopfzeile."
	),
	(
		"Effektiver Schaden: Es zählt nur, was wirklich Leben abzieht, dazu was die Schilde von"
		+ " Elite-Gegnern und Bossen schlucken."
	),
	(
		"Overkill: Schaden über das Restleben hinaus zählt nicht als effektiver Schaden. Die"
		+ " Auswertung zeigt ihn getrennt."
	),
	(
		"Deshalb ist die Summe im Meter kleiner als die Summe der Schadenszahlen über den Gegnern"
		+ " und als der Schaden im Ergebnis: Die zählen den Overkill mit."
	),
	(
		"DPS seit Erhalt: Schaden je Sekunde, seit du die Quelle hast. Eine spät gewählte Karte"
		+ " zählt erst ab ihrer Wahl; in den ersten Sekunden rechnet sie mit einer Mindestzeit,"
		+ " damit ein einzelner Treffer sie nicht an die Spitze setzt."
	),
	(
		"Brand, Splitter, Widerhall und andere Folgetreffer zählen beim Zauber, der sie ausgelöst"
		+ " hat. In der Auswertung klappst du eine Quelle auf und siehst ihre Teile."
	),
	(
		"„Schaden anzeigen“ im Pausenmenü und im Ergebnis-Bildschirm öffnet die Auswertung: alle"
		+ " Werte je Quelle, DPS-Verlauf, gewählte Karten, Heilung und Absorb. Sie gilt nur für"
		+ " den aktuellen Lauf und wird nicht gespeichert."
	),
]

@export_group("Begriffe")
## Überschrift der Begriffe.
@export var terms_heading: String = "Begriffe der Schadensstatistik"
## Die Begriffe; jeder steht als Zeile mit „i“-Tooltip.
@export var terms: Array[StatTermDef] = []


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	for text_name: String in ["intro_heading", "terms_heading"]:
		if str(get(text_name)).strip_edges().is_empty():
			problems.append("%s darf nicht leer sein." % text_name)
	if intro_lines.is_empty():
		problems.append("intro_lines braucht mindestens eine Zeile.")
	for line in intro_lines:
		if line.strip_edges().is_empty():
			problems.append("intro_lines darf keine leere Zeile haben.")
	if terms.is_empty():
		problems.append("terms braucht mindestens einen Begriff.")
	for term_index in terms.size():
		if terms[term_index] == null:
			problems.append("terms[%d] fehlt." % term_index)
			continue
		for problem in terms[term_index].validate():
			problems.append("terms[%d]: %s" % [term_index, problem])
	return problems
