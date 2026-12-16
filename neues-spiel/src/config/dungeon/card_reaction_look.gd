class_name CardReactionLook
extends Resource
## Wie die Reaktionen zweier Element-Karten aussehen (PRD Karten, Builds und Entwicklungen 8.1 und
## 8.2), nur Optik, keine Spielwerte (`CardReactionView`). Splittertod: Der Eisblock des Toten birst
## mit einem kalten Blitz, lose Eiszacken fliegen nach außen, und je Ziel schießt eine Eisscherbe
## mit Reifspur zum Getroffenen, wo sie in Reif zerstiebt. Thermoschock: Die Mitte blitzt
## weißglühend auf, eine Feuerwalze läuft bis an den Rand der Fläche, Eisbrocken des
## zerschmetterten Blocks fliegen glühend davon, und Dampf steigt auf. „Blitzen verringern“ dämpft
## Licht und Aufblitzen.
## Eine Instanz in `DungeonAbilitiesConfig.card_reaction_look`.

@export_group("Splittertod")
## So lange fliegt eine Scherbe vom Toten zu ihrem Ziel, in Millisekunden (größer als 0).
@export var shard_flight_ms: float = 240.0
## Länge einer fliegenden Scherbe in Einheiten (größer als 0).
@export var shard_length_px: float = 16.0
## Breite einer fliegenden Scherbe in Einheiten (größer als 0).
@export var shard_width_px: float = 6.0
## Farbe der Scherbe (Rand).
@export var shard_color: Color = Color(0.62, 0.86, 1.0, 1.0)
## Farbe ihres hellen Kerns.
@export var shard_core_color: Color = Color(0.95, 0.99, 1.0, 1.0)
## Farbe der Reifspur hinter der Scherbe (Alpha = Deckkraft am Kopf).
@export var shard_trail_color: Color = Color(0.7, 0.9, 1.0, 0.55)
## Breite der Reifspur am Kopf in Einheiten (ab 0).
@export var shard_trail_width_px: float = 4.0
## Länge der Spur als Anteil des Flugwegs, 0 bis 1.
@export var shard_trail_share: float = 0.35
## So lange birst der Eisblock in der Mitte, in Millisekunden (größer als 0).
@export var burst_ms: float = 320.0
## Radius des kalten Blitzes um den Toten in Einheiten (ab 0).
@export var burst_radius_px: float = 44.0
## Farbe des kalten Blitzes (Alpha = Deckkraft).
@export var burst_color: Color = Color(0.75, 0.92, 1.0, 0.75)
## Lose Eiszacken, die ohne Ziel nach außen fliegen (ab 0).
@export var burst_spike_count: int = 7
## So weit fliegen die losen Eiszacken in Einheiten (ab 0).
@export var burst_spike_reach_px: float = 50.0
## Reif-Funken, wenn eine Scherbe ihr Ziel trifft (ab 0).
@export var hit_spark_count: int = 6
## Höchstens so viele Splittertode gleichzeitig (mindestens 1); ein weiterer verdrängt den ältesten.
@export var max_shatter_deaths: int = 8

@export_group("Thermoschock")
## So lange dauert ein Thermoschock, in Millisekunden (größer als 0).
@export var blast_ms: float = 420.0
## So lange läuft die Feuerwalze bis an den Rand der Fläche, in Millisekunden (größer als 0).
@export var blast_ring_ms: float = 220.0
## Farbe der Feuerwalze.
@export var blast_ring_color: Color = Color(1.0, 0.55, 0.16, 0.95)
## Breite der Feuerwalze in Einheiten (größer als 0).
@export var blast_ring_width_px: float = 7.0
## Farbe der glühenden Fläche hinter der Walze (Alpha = Deckkraft).
@export var blast_fill_color: Color = Color(1.0, 0.42, 0.12, 0.45)
## Radius des weißglühenden Blitzes in der Mitte als Anteil der Fläche (ab 0).
@export var blast_flash_share: float = 0.7
## Farbe des weißglühenden Blitzes (Alpha = Deckkraft).
@export var blast_flash_color: Color = Color(1.0, 0.96, 0.82, 0.95)
## Eisbrocken, die aus dem zerschmetterten Block fliegen (ab 0).
@export var ice_chunk_count: int = 7
## Größe eines Eisbrockens in Einheiten (größer als 0).
@export var ice_chunk_size_px: float = 8.0
## So weit fliegen die Eisbrocken, als Anteil der Fläche (ab 0).
@export var ice_chunk_reach_share: float = 0.9
## Farbe der Eisbrocken; sie glühen im Flug in `blast_ring_color` auf.
@export var ice_chunk_color: Color = Color(0.7, 0.9, 1.0, 1.0)
## Dampfwolken, die aus der Mitte aufsteigen (ab 0).
@export var steam_count: int = 5
## Radius einer Dampfwolke in Einheiten (größer als 0).
@export var steam_radius_px: float = 24.0
## So hoch steigt der Dampf in Einheiten (ab 0).
@export var steam_rise_px: float = 46.0
## Farbe des Dampfs (Alpha = Deckkraft).
@export var steam_color: Color = Color(0.92, 0.95, 1.0, 0.32)
## Glutfunken je Thermoschock (ab 0).
@export var ember_spark_count: int = 14
## Höchstens so viele Thermoschocks gleichzeitig (mindestens 1); ein weiterer verdrängt den
## ältesten.
@export var max_thermal_shocks: int = 6

@export_group("Licht und Funken")
## Lichter gleichzeitig (ab 0): eins je Splittertod und je Thermoschock.
@export var max_lights: int = 4
## So lange leuchtet ein Licht, in Millisekunden (größer als 0).
@export var light_ms: float = 220.0
## Radius eines Lichts in Einheiten (größer als 0).
@export var light_radius_px: float = 120.0
## Stärke eines Lichts (ab 0). „Blitzen verringern“ dämpft sie.
@export var light_energy: float = 1.2
## Farbe des Lichts beim Splittertod.
@export var frost_light_color: Color = Color(0.6, 0.85, 1.0, 1.0)
## Farbe des Lichts beim Thermoschock.
@export var fire_light_color: Color = Color(1.0, 0.7, 0.35, 1.0)
## Höchstens so viele Funken gleichzeitig (mindestens 1).
@export var max_sparks: int = 120
## Tempo der Funken in Einheiten je Sekunde (ab 0).
@export var spark_speed_px_per_s: float = 170.0
## Lebensdauer eines Funkens in Millisekunden (größer als 0).
@export var spark_life_ms: float = 340.0
## Breite eines Funkens in Einheiten (größer als 0).
@export var spark_width_px: float = 2.0
## Farbe der Reif-Funken (Splittertod).
@export var frost_spark_color: Color = Color(0.85, 0.96, 1.0, 1.0)
## Farbe der Glutfunken (Thermoschock).
@export var ember_spark_color: Color = Color(1.0, 0.75, 0.35, 1.0)


func validate() -> Array[String]:
	var problems: Array[String] = []
	for field: String in [
		"shard_flight_ms",
		"shard_length_px",
		"shard_width_px",
		"burst_ms",
		"blast_ms",
		"blast_ring_ms",
		"blast_ring_width_px",
		"ice_chunk_size_px",
		"steam_radius_px",
		"light_ms",
		"light_radius_px",
		"spark_life_ms",
		"spark_width_px",
	]:
		problems.append_array(ConfigChecks.find_positive_problems(field, get(field)))
	for field: String in [
		"shard_trail_width_px",
		"burst_radius_px",
		"burst_spike_reach_px",
		"blast_flash_share",
		"ice_chunk_reach_share",
		"steam_rise_px",
		"light_energy",
		"spark_speed_px_per_s",
	]:
		var amount: float = get(field)
		if not is_finite(amount) or amount < 0.0:
			problems.append("%s darf nicht negativ sein (ist %s)." % [field, amount])
	if not (shard_trail_share >= 0.0 and shard_trail_share <= 1.0):
		problems.append(
			"shard_trail_share muss zwischen 0 und 1 liegen (ist %s)." % shard_trail_share
		)
	for field: String in ["max_shatter_deaths", "max_thermal_shocks", "max_sparks"]:
		if int(get(field)) < 1:
			problems.append("%s muss mindestens 1 sein (ist %d)." % [field, get(field)])
	for field: String in [
		"burst_spike_count",
		"hit_spark_count",
		"ice_chunk_count",
		"steam_count",
		"ember_spark_count",
		"max_lights"
	]:
		if int(get(field)) < 0:
			problems.append("%s darf nicht negativ sein (ist %d)." % [field, get(field)])
	return problems
