class_name UpgradeRarity
extends RefCounted
## Die Seltenheit einer Level-up-Karte (PRD Fähigkeiten-Upgrades 3): Normal, Selten, Legendär und
## die Sonderform Verschmelzung. Die Seltenheit bestimmt Ziehchance, Rahmenfarbe und Beschriftung
## (`UpgradePoolConfig`, `DungeonUiConfig`).

## Die Zahlen sind fest, weil die .tres sie speichern: Episch kam später dazu und steht deshalb
## hinten, in der Rangfolge (`ORDER`) aber zwischen Selten und Legendär.
enum Rarity {
	COMMON = 0,
	RARE = 1,
	LEGENDARY = 2,
	## Ersetzt mehrere Upgrades auf Maximalstufe durch eine Fähigkeit.
	FUSION = 3,
	EPIC = 4,
	## Baut eine Fähigkeit auf Maximalstufe um (PRD Fähigkeiten-Wandlung); wird nie gewürfelt, nur
	## im Wandlungs-Angebot gezeigt.
	TRANSFORMATION = 5,
	## Entwicklung oder Vollendung des Start-Zaubers (PRD Karten, Builds und Entwicklungen 9.3);
	## wird nie gewürfelt, nur im Entwicklungs-Angebot gezeigt.
	EVOLUTION = 6,
	## Eine Option einer Wegmarke (PRD Karten, Builds und Entwicklungen 10, `WaypointOption`); wird
	## nie gewürfelt, nur im Wegmarken-Fenster gezeigt, und zählt nicht als Karte.
	WAYPOINT = 7,
}

## Die Seltenheiten von gewöhnlich bis besonders (ohne Verschmelzung), für die Ziehung.
const ORDER: Array[Rarity] = [Rarity.COMMON, Rarity.RARE, Rarity.EPIC, Rarity.LEGENDARY]

## Alle Seltenheiten in der Reihenfolge der Anzeige (Listen im Regeln-Fenster).
const DISPLAY_ORDER: Array[Rarity] = [
	Rarity.COMMON, Rarity.RARE, Rarity.EPIC, Rarity.LEGENDARY, Rarity.FUSION
]


## Bekommt die Karte Glanz, Einflug und Sound? Legendär, Verschmelzung, Wandlung, Entwicklung und
## Wegmarke.
static func is_special(rarity: Rarity) -> bool:
	return (
		rarity
		in [
			Rarity.LEGENDARY,
			Rarity.FUSION,
			Rarity.TRANSFORMATION,
			Rarity.EVOLUTION,
			Rarity.WAYPOINT
		]
	)
