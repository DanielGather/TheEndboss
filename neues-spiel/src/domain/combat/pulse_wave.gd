class_name PulseWave
extends RefCounted
## Die Schadensverteilung des Pulsschlags (PRD Kettenblitz/Pulsschlag 5.2), gleich im Dungeon und im
## Boss-Kampf: in der Mitte der volle Schaden, zum Rand hin linear weniger bis
## `edge_damage_percent`. Gemessen wird der Abstand von der Mitte des Pulses zum nächsten Punkt des
## Ziels (Rand seines Trefferkreises): Ein großes Ziel, das die Figur berührt, nimmt den vollen
## Schaden, eines, das gerade noch hineinragt, den am Rand.


## Der Faktor auf den Schaden der Mitte für ein Ziel, dessen nächster Punkt `gap_px` von der Mitte
## entfernt ist (0 = berührt die Mitte), bei diesem Radius.
static func get_damage_factor(gap_px: float, radius_px: float, edge_damage_percent: float) -> float:
	var share := clampf(gap_px / radius_px, 0.0, 1.0)
	return lerpf(1.0, edge_damage_percent / 100.0, share)


## Der Abstand vom Kreis eines Ziels (Mitte `target_center`, Radius `target_radius`) zur Mitte des
## Pulses, nie unter 0.
static func get_gap(origin: Vector2, target_center: Vector2, target_radius: float) -> float:
	return maxf(0.0, origin.distance_to(target_center) - target_radius)
