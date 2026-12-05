class_name CorruptionBonusDef
extends Resource
## Ein Zusatzbonus einer verderbten Rune (PRD Barriere/Schwarzglut/Verderben 6.4). Hier steht, was
## das Verderben zum Würfeln braucht: Kennung, Name, Gruppe (gewöhnlich oder zweischneidig) und ob
## ein Element mitgewürfelt wird. Die Wirkung bekommt jeder Bonus mit seiner Unterklasse
## (`add_to`, gewöhnliche Boni seit Etappe 7, zweischneidige mit Etappe 8); die Basis wirkt nicht.
## Eine Instanz je Bonus in `RuneCorruptionConfig.bonuses`.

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


## Die Wirkung am Zauber: Der Bonus trägt sich in `shape` ein (`element`: das beim Verderben
## gewürfelte Element des Stücks). Die Basis wirkt nicht; jede Unterklasse trägt ihre Zahlen ein.
func add_to(_shape: CorruptionShape, _element: Element.Kind) -> void:
	pass


## Erlässt der Bonus seiner Rune die Preise (Entfesselt)? Die Basis nicht.
func removes_rune_price() -> bool:
	return false


## Um so viele Stufen wirkt die eigene Rune höher (negativ: niedriger; Aderlass, Einzelgängerin).
## `is_only_rune`: Ist sie die einzige Unterstützungs-Rune im Stab? Die Basis: 0.
func get_own_level_bonus(_is_only_rune: bool) -> int:
	return 0


## Um so viele Stufen wirkt die Rune im Platz rechts daneben höher (Leitrune). Die Basis: 0.
func get_neighbor_level_bonus() -> int:
	return 0


## Wirkt die Rune selbst (Wirkung, Preis, Bonus am Zauber)? Die Leitrune nicht.
func acts_itself() -> bool:
	return true


## Wie viele Kopien der Rune wirken (Wirkung und Preis; Glaskern, Gefräßig). Die Basis: 1.
func get_copies() -> int:
	return 1


## Wie viele Plätze die Rune im Stab belegt (Gefräßig: ihren und den rechts daneben). Die Basis: 1.
func get_slot_span() -> int:
	return 1


## Derselbe Bonus ohne seinen Nachteil (Kernregel Gebändigte Glut des Runenmeisters, PRD Zauber,
## Auslöser, Runenwörter 4.8): eine Kopie, die nur im Aufbau des Stabs lebt. Gewöhnliche Boni haben
## keinen Nachteil; die Basis gibt sich selbst zurück.
func tamed() -> CorruptionBonusDef:
	return self


## Die Beschreibung mit den Zahlen des Bonus statt der Platzhalter (Infokasten, Regeln-Fenster).
func describe() -> String:
	return description.format(get_placeholder_values())


## Die Zahlen für die Platzhalter der Beschreibung (Name ohne Klammern -> Text); leer = keine.
func get_placeholder_values() -> Dictionary[String, String]:
	return {}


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
	var placeholders := PackedStringArray(get_placeholder_values().keys())
	if not placeholders.is_empty():
		problems.append_array(
			ConfigChecks.find_template_problems("description", description, placeholders)
		)
	return problems


## Meldung, wenn `percent` nicht über 0 liegt; sonst leer.
func _find_positive_percent_problems(property_name: String, percent: float) -> Array[String]:
	if is_finite(percent) and percent > 0.0:
		return [] as Array[String]
	return ["%s muss größer als 0 sein (ist %s)." % [property_name, percent]] as Array[String]


## Zahl für die Beschreibung (deutsch, ohne unnötige Nachkommastellen).
static func _format(value: float) -> String:
	return UpgradeStrengthTexts.format_number(value)
