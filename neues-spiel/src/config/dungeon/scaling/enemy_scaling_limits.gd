class_name EnemyScalingLimits
extends Resource
## Die harten Grenzen der Gegnerwerte NACH allen Multiplikatoren (`limits` in
## PRD_Dungeon_Skalierung 6.1): Egal wie hoch Stufe, Zeit, Elite, Affix und Modifikator treiben,
## das Ausweichen bleibt spielbar.

@export_group("Grenzen")
## Schneller als dieses Tempo wird kein Gegner, in Einheiten pro Sekunde (größer als 0). Beispiel:
## 320 (der Skelett-Nahkämpfer startet bei 240).
@export var move_speed_px_max: float = 320.0
## Kein Angriffs-Cooldown wird kürzer als dieser Wert, in Millisekunden (größer als 0). Gilt für
## Kontakt-Cooldown, Schuss-Cooldown und Laser-Pause. Beispiel: 400.
@export var attack_cooldown_ms_min: float = 400.0
## Kein Projektil fliegt schneller, in Einheiten pro Sekunde (größer als 0). Beispiel: 700 (der
## Pfeil startet bei 290).
@export var projectile_speed_px_max: float = 700.0
## Die Vorwarnzeit des Lasers wird nie kürzer, in Millisekunden (größer als 0). Beispiel: 250 (der
## Laser startet bei 500).
@export var laser_telegraph_ms_min: float = 250.0


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	for property_name: String in [
		"move_speed_px_max",
		"attack_cooldown_ms_min",
		"projectile_speed_px_max",
		"laser_telegraph_ms_min",
	]:
		var limit_value: float = get(property_name)
		problems.append_array(ConfigChecks.find_positive_problems(property_name, limit_value))
	return problems
