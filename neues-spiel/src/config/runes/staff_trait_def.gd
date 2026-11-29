class_name StaffTraitDef
extends Resource
## Die einzigartige Eigenschaft eines Stabs (PRD Stäbe/Runen/Passivbaum 4.4): eine eigene Regel,
## kein Zahlenbonus. Sie ändert, wie Runen im Stab zählen oder wie der Stab schießt. Jede Art ist
## eine Unterklasse mit ihren Zahlen in einer `@export_group` (Regel 8), wie die Kunstwerk-Effekte.
## Die Eigenschaft gehört fest zur Stabart; sie wirkt nur für den Stab im aktiven Raster, im Dungeon
## und im Boss-Kampf.
##
## Die Beschreibung ist eine Vorlage mit Platzhaltern in geschweiften Klammern; die Unterklasse
## nennt in `get_placeholder_values` die echten Zahlen, damit Tooltip und Regeln-Fenster nie
## andere Zahlen zeigen, als das Spiel benutzt.

@export_group("Anzeige")
## Stabile Kennung in snake_case, z. B. &"mentor".
@export var id: StringName = &""
## Name der Eigenschaft in der Oberfläche. Beispiel: "Lehrmeister".
@export var display_name: String = ""
## Erklärung für den Spieler mit Platzhaltern in geschweiften Klammern. Welche es gibt, nennt die
## Klasse der Eigenschaft. Kein Text nennt einen einzelnen Zauber.
@export_multiline var description: String = ""

@export_group("Spielerstärke")
## Nur für die Spielerstärke: Faktor auf den Schaden pro Sekunde, in der Simulation gemessen (PRD
## 9.2). 1 = die Eigenschaft ändert die Stärke nicht. Beispiel: 1,1.
@export var power_dps_factor: float = 1.0
## Nur für die Spielerstärke: Faktor auf das effektive Leben. 1 = nichts.
@export var power_ehp_factor: float = 1.0


## Die Zahlen, die in `description` eingesetzt werden: Platzhalter -> fertiger Text.
func get_placeholder_values() -> Dictionary[String, String]:
	return {}


## Die Beschreibung mit den echten Zahlen der Config.
func describe() -> String:
	return description.format(get_placeholder_values())


## Prüft sich selbst (Regel 8). Leere Liste = gültig. Unterklassen rufen `validate_base()` und
## hängen ihre Werte an.
func validate() -> Array[String]:
	return validate_base()


## Prüft Kennung, Anzeige, Faktoren und die Platzhalter der Beschreibung.
func validate_base() -> Array[String]:
	var problems: Array[String] = []
	if String(id).is_empty():
		problems.append("id fehlt.")
	if display_name.strip_edges().is_empty():
		problems.append("display_name fehlt.")
	if description.strip_edges().is_empty():
		problems.append("description fehlt.")
	problems.append_array(ConfigChecks.find_positive_problems("power_dps_factor", power_dps_factor))
	problems.append_array(ConfigChecks.find_positive_problems("power_ehp_factor", power_ehp_factor))
	var rest := describe()
	if rest.contains("{") or rest.contains("}"):
		problems.append(
			(
				"description enthält einen unbekannten Platzhalter (bekannt: %s)."
				% ", ".join(get_placeholder_values().keys())
			)
		)
	for placeholder: String in get_placeholder_values():
		if not description.contains("{%s}" % placeholder):
			problems.append('description braucht den Platzhalter "{%s}".' % placeholder)
	return problems
