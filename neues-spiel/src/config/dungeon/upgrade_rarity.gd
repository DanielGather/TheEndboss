class_name UpgradeRarity
extends RefCounted
## Die Seltenheit einer Level-up-Karte (PRD Fähigkeiten-Upgrades 3): Normal, Selten, Legendär und
## die Sonderform Verschmelzung. Die Seltenheit bestimmt Ziehchance, Rahmenfarbe und Beschriftung
## (`UpgradePoolConfig`, `DungeonUiConfig`).

enum Rarity {
	COMMON,
	RARE,
	LEGENDARY,
	## Ersetzt mehrere Upgrades auf Maximalstufe durch eine Fähigkeit.
	FUSION,
}
