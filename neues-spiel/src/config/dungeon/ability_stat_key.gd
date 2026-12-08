class_name AbilityStatKey
extends RefCounted
## Die Kennwerte eines Zaubers, die Karten verändern können (PRD Karten, Builds und Entwicklungen
## 4.1): Jede Fähigkeit meldet, welche sie hat (`AbilityTraits.stat_keys`), statt dass eine Karte
## ihre Fähigkeit kennt. Hat keine aktive Fähigkeit den Kennwert einer Karte, wird sie nicht
## angeboten (`AbilityUpgradeOption.required_stat_keys`). Die Werte sind Zweierpotenzen
## (`@export_flags`) und müssen zu den Namen dort passen; neue kommen nur ans Ende.

enum Key {
	## Geschosse je Wurf (Feuerball, Frostlanze).
	PROJECTILE_COUNT = 1,
	## Durchschlag (Feuerball, Frostlanze).
	PIERCE = 2,
	## Sprünge einer Kette (Kettenblitz).
	CHAIN_JUMPS = 4,
	## Sprungweite einer Kette (Kettenblitz).
	CHAIN_RANGE = 8,
	## Fläche, Aura, Explosion (Pulsschlag, Mantel, Welle, Schauer, Runenmine).
	AREA_RADIUS = 16,
	## Takt von Aura und Kanal (Mantel, Glutstrahl).
	TICK_RATE = 32,
	## Dauer von Aura, Falle, Pfütze (Runenmine, Mantel).
	DURATION = 64,
	## Begleiter (Glutgeister).
	COMPANION_COUNT = 128,
	## Gleichzeitige Fallen (Runenmine).
	TRAP_COUNT = 256,
	## Flugtempo (Feuerball, Frostlanze).
	TRAVEL_SPEED = 512,
	## Stärke des Zustands (alle mit Element).
	STATUS_POTENCY = 1024,
}


## Haben `mask` und `required_mask` mindestens einen Kennwert gemeinsam? Ein leeres `required_mask`
## (0) heißt "keine Voraussetzung" und trifft immer.
static func matches_any(mask: int, required_mask: int) -> bool:
	return required_mask == 0 or (mask & required_mask) != 0
