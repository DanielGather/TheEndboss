class_name VocationNodeDef
extends Resource
## Ein Knoten im Baum einer Berufung (PRD Berufungen und Passivbaum 4.1): Stamm, Ast oder Kernregel.
## Ein Knoten hängt an genau einem Vorgänger (`parent_id`, leer = der erste Knoten des Stamms) und
## lässt sich erst vergeben, wenn dieser vergeben ist. Seine ID steht im Spielstand und bleibt fest.

@export_group("Anzeige")
## Feste ID innerhalb der Berufung (steht im Spielstand, nie umbenennen). Beispiel: "zuendfunke".
@export var id: StringName = &""
## Name für den Spieler. Beispiel: "Zündfunke".
@export var display_name: String = ""

@export_group("Baum")
## ID des Knotens, an dem dieser hängt; leer = der erste Knoten des Stamms.
@export var parent_id: StringName = &""
## Ist das eine Kernregel (das Ende eines Asts)? Je Berufung lässt sich nur eine vergeben.
@export var is_core: bool = false

@export_group("Wirkung")
## Was der Knoten gibt: Werte, Effekte und Regeln wie ein Knoten des Passivbaums. Pflicht (seit
## Etappe 3 des PRDs wirkt jeder Knoten).
@export var bonus: PassiveNodeBonus


## Was der Knoten tut, für den Spieler: der Text seines Bonus (`PassiveNodeBonus.description`), so
## steht er nur an einer Stelle der Config. Leer ohne Bonus. Beispiel: "+10 % Zustandsstärke".
func get_description() -> String:
	return bonus.description if bonus != null else ""


## Die Wirkung in einem Satz für die Auswahl-Karte (PRD 4.5): der Text bis zum ersten Doppelpunkt
## oder Punkt, mit Punkt am Ende. So steht der Text nur einmal in der Config.
func get_summary() -> String:
	var text := get_description().strip_edges()
	var cut := text.length()
	for mark: String in [":", "."]:
		var found := text.find(mark)
		if found > 0:
			cut = mini(cut, found)
	return text.substr(0, cut).strip_edges() + "."


## Die Regeln dieses Knotens (leer ohne Bonus).
func get_rules() -> Array[PassiveRuleDef]:
	return bonus.rules if bonus != null else [] as Array[PassiveRuleDef]


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if id == &"":
		problems.append("id fehlt.")
	if display_name.strip_edges().is_empty():
		problems.append("display_name fehlt.")
	if bonus == null:
		problems.append("bonus fehlt (was der Knoten gibt).")
	else:
		if get_description().strip_edges().is_empty():
			problems.append("bonus.description fehlt (der Text des Knotens).")
		for problem in bonus.validate():
			problems.append("bonus: %s" % problem)
	return problems
