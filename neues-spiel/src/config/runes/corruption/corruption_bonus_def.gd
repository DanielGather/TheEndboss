class_name CorruptionBonusDef
extends Resource
## Ein Zusatzbonus einer verderbten Rune (PRD Barriere/Schwarzglut/Verderben 6.4). Hier steht, was
## das Verderben zum Würfeln braucht: Kennung, Name, Gruppe (gewöhnlich oder zweischneidig) und ob
## ein Element mitgewürfelt wird. Die Wirkung bekommt jeder Bonus mit seiner Unterklasse (Etappe 7
## und 8); bis dahin hat er keine. Eine Instanz je Bonus in `RuneCorruptionConfig.bonuses`.

@export_group("Bonus")
## Eindeutige Kennung; steht in jeder verderbten Rune mit diesem Bonus im Spielstand und darf sich
## deshalb nie ändern. Beispiel: &"unleashed".
@export var id: StringName = &""
## Name im Spiel, z. B. „Entfesselt“.
@export var display_name: String = ""
## Was der Bonus tut (Regeln-Fenster, Infokasten der Rune).
@export_multiline var description: String = ""
## Akzentfarbe des Bonus (Regel 14): Risse und Hervorhebungen der verderbten Rune.
@export var accent_color: Color = Color.WHITE
## Zweischneidig (Vorteil mit Preis)? Sonst gewöhnlich. Die Gruppen teilen sich das Bonus-Gewicht
## nach `RuneCorruptionConfig.common_bonus_weight` und `double_edged_bonus_weight`.
@export var is_double_edged: bool = false
## Elemente, aus denen beim Verderben eines für diese Rune gewürfelt wird (gleich wahrscheinlich;
## „Elementgeprägt“). Leer = der Bonus würfelt kein Element.
@export var rolled_elements: Array[Element.Kind] = []


## Passt dieses gewürfelte Element zum Bonus? Ohne Elemente-Liste nur NONE, sonst eines daraus.
func fits_element(element: Element.Kind) -> bool:
	if rolled_elements.is_empty():
		return element == Element.Kind.NONE
	return rolled_elements.has(element)


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if String(id).is_empty():
		problems.append("id fehlt.")
	if display_name.is_empty():
		problems.append("display_name fehlt.")
	var seen: Dictionary[Element.Kind, bool] = {}
	for element in rolled_elements:
		if element == Element.Kind.NONE or seen.has(element):
			problems.append("rolled_elements: kein Element oder doppelt (%d)." % element)
		seen[element] = true
	return problems
