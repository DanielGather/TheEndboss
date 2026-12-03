class_name ElementResistances
extends Resource
## Schwächen und Resistenzen eines Gegnertyps gegen die Elemente (PRD Elemente und Zustände 5.1):
## positiv = Resistenz, negativ = Schwäche, in Prozent. Ein Treffer nimmt `1 - Prozent / 100` seines
## Schadens (`get_damage_factor`), ein Treffer ohne Element den vollen. Fehlt sie am Gegner, ist
## alles 0. Den Zuschlag je Dungeon-Stufe, den Elite-Faktor und die Obergrenze rechnet
## `EnemyResistanceScaling` beim Spawnen ein; das Ergebnis ist wieder eine `ElementResistances`.

## Kleinster erlaubter Grundwert: -100 = doppelter Schaden.
const MIN_PERCENT: float = -100.0
## Größter erlaubter Grundwert (PRD 5.1); mehr gibt es nur über Stufe und Elite bis zur Obergrenze.
const MAX_PERCENT: float = 75.0

@export_group("Elemente")
## Feuer in Prozent, von -100 bis 75. Beispiel: -25 = nimmt 25 % mehr Feuerschaden (Schwäche).
@export_range(-100.0, 75.0, 1.0) var fire_percent: float = 0.0
## Frost in Prozent, von -100 bis 75. Beispiel: 25 = nimmt 25 % weniger Frostschaden (Resistenz).
@export_range(-100.0, 75.0, 1.0) var frost_percent: float = 0.0
## Blitz in Prozent, von -100 bis 75. Beispiel: 0 = nimmt vollen Blitzschaden.
@export_range(-100.0, 75.0, 1.0) var lightning_percent: float = 0.0


static func create(fire: float, frost: float, lightning: float) -> ElementResistances:
	var resistances := ElementResistances.new()
	resistances.fire_percent = fire
	resistances.frost_percent = frost
	resistances.lightning_percent = lightning
	return resistances


## Der Faktor eines Treffers mit diesem Element an einem Gegner mit `resistances` (`null` = keine).
static func get_factor_of(resistances: ElementResistances, kind: Element.Kind) -> float:
	if resistances == null:
		return 1.0
	return resistances.get_damage_factor(kind)


## Der Wert dieses Elements in Prozent; ohne Element 0.
func get_percent(kind: Element.Kind) -> float:
	match kind:
		Element.Kind.FIRE:
			return fire_percent
		Element.Kind.FROST:
			return frost_percent
		Element.Kind.LIGHTNING:
			return lightning_percent
	return 0.0


## Wie viel des Schadens ankommt: 1 - Prozent / 100 (Schwäche über 1, Resistenz unter 1).
func get_damage_factor(kind: Element.Kind) -> float:
	return 1.0 - get_percent(kind) / 100.0


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	for property_name: String in ["fire_percent", "frost_percent", "lightning_percent"]:
		var percent: float = get(property_name)
		problems.append_array(
			ConfigChecks.find_range_problems(property_name, percent, MIN_PERCENT, MAX_PERCENT)
		)
	return problems
