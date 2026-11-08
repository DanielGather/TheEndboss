class_name ArcaneOrb
extends RefCounted
## Eine Arkankugel des Warlock in der Luft (PRD Warlock-Mechaniken, Abschnitt 2): wo sie ist und wie
## sie fliegt. Sie hat Zustand und wird mit `advance` verändert, gehört einem Echtzeit-Lauf und nie
## dem Spielstand; die Richtung ändert sich nie (kein Nachlenken). Die Szene zeigt sie und räumt das
## Bild auf, wenn sie aus der Liste der Fähigkeit verschwindet; `id` ordnet beides zu.

## Eindeutige Nummer innerhalb eines Kampfes.
var id: int
## Mitte in Arena-Einheiten.
var position: Vector2
## Richtung mal Fluggeschwindigkeit, in Einheiten pro Sekunde.
var velocity: Vector2
## Wie weit die Kugel seit dem Abschuss schon geflogen ist, in Einheiten.
var travelled_px: float = 0.0


static func create(orb_id: int, start_position: Vector2, orb_velocity: Vector2) -> ArcaneOrb:
	var orb := ArcaneOrb.new()
	orb.id = orb_id
	orb.position = start_position
	orb.velocity = orb_velocity
	return orb


## Ein Schritt: Position plus Geschwindigkeit mal Zeit (das gedeckelte Delta, in Sekunden).
func advance(delta_s: float) -> void:
	position += velocity * delta_s
	travelled_px += velocity.length() * delta_s


## Der Flugwinkel im Bogenmaß (das Bild zeigt nach rechts = 0).
func get_rotation_rad() -> float:
	return atan2(velocity.y, velocity.x)
