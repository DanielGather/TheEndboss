class_name LootMotionConfig
extends Resource
## Die Bewegung eines aufhebbaren Objekts im Dungeon (`expOrb` und `itemDrop` in effects.config.ts
## in TheIdle, PRD_Dungeon_Visual_Effects 6.5): Pop-Sprung beim Erscheinen, Schweben in Ruhe,
## Magnet-Zug zum Spieler, Schrumpfen auf den letzten Pixeln. EXP-Orbs und Items haben je eine
## eigene (gleiche Werte, einzeln einstellbar). Aus Phase 9 vorgezogen, weil die Orbs und Drops in
## 8b sonst nicht aufgehoben werden könnten. Steht als Sub-Resource in `ExpOrbLootConfig` und
## `ItemDropLootConfig`.

@export_group("Pop-Sprung")
## Höhe des Bogens in Einheiten (mindestens 0). Referenzwert (pop.arcHeightPx): 20.
@export var pop_arc_height_px: float = 20.0
## Dauer des Sprungs in Millisekunden (mindestens 0, 0 = sofort). Referenzwert (pop.durationMs):
## 300.
@export var pop_duration_ms: float = 300.0
## Wie weit der Landepunkt höchstens vom Ort des Todes abweicht, je Achse, in Einheiten (mindestens
## 0). Referenzwert (pop.landingSpreadPx): 24.
@export var landing_spread_px: float = 24.0

@export_group("Schweben")
## Ausschlag des Schwebens in Einheiten (mindestens 0). Referenzwert (bobbing.amplitudePx): 2.
@export var bob_amplitude_px: float = 2.0
## Dauer einer Schwingung in Millisekunden (mindestens 0, 0 = kein Schweben). Referenzwert
## (bobbing.periodMs): 900.
@export var bob_period_ms: float = 900.0

@export_group("Magnet")
## Beschleunigung zum Spieler in Einheiten pro Sekunde² (größer als 0). Referenzwert
## (magnet.accelPxPerSec2): 1400.
@export var magnet_acceleration: float = 1400.0
## Höchsttempo in Einheiten pro Sekunde (größer als 0). Referenzwert (magnet.maxSpeedPx): 900.
@export var magnet_max_speed: float = 900.0
## Ab diesem Abstand zum Spieler gilt das Objekt als erreicht, und auf dieser Strecke schrumpft es,
## in Einheiten (größer als 0). Referenzwert (magnet.shrinkAtDistancePx): 12.
@export var magnet_reach_distance_px: float = 12.0
## Um welchen Anteil es beim Erreichen geschrumpft ist (0 bis 1). In der Referenz fest im Code
## (`1 - shrinkT * 0.8` in ExpOrbController und ItemDropController): 0,8.
@export_range(0.0, 1.0, 0.01) var shrink_fraction: float = 0.8


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	for property_name: String in [
		"pop_arc_height_px",
		"pop_duration_ms",
		"landing_spread_px",
		"bob_amplitude_px",
		"bob_period_ms",
	]:
		var property_value: float = get(property_name)
		problems.append_array(
			ConfigChecks.find_non_negative_problems(property_name, property_value)
		)
	for property_name: String in [
		"magnet_acceleration", "magnet_max_speed", "magnet_reach_distance_px"
	]:
		var property_value: float = get(property_name)
		problems.append_array(ConfigChecks.find_positive_problems(property_name, property_value))
	problems.append_array(
		ConfigChecks.find_range_problems("shrink_fraction", shrink_fraction, 0.0, 1.0)
	)
	return problems
