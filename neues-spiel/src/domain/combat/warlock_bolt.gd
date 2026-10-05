class_name WarlockBolt
extends RefCounted
## Ein Geschoss des Warlock in der Luft (`Frostbolt` in warlock.behavior.ts in TheIdle): wo es ist
## und wie es fliegt. Es hat Zustand und wird mit `advance` verändert, gehört einem Echtzeit-Lauf
## und nie dem Spielstand; die Richtung ändert sich nie. Die Szene zeigt es und räumt das Bild auf,
## wenn es aus der Liste der Fähigkeit verschwindet; `id` ordnet beides zu.

## Eindeutige Nummer innerhalb eines Kampfes.
var id: int
## Mitte in Arena-Einheiten.
var position: Vector2
## Richtung mal Fluggeschwindigkeit, in Einheiten pro Sekunde.
var velocity: Vector2


static func create(bolt_id: int, start_position: Vector2, bolt_velocity: Vector2) -> WarlockBolt:
	var bolt := WarlockBolt.new()
	bolt.id = bolt_id
	bolt.position = start_position
	bolt.velocity = bolt_velocity
	return bolt


## Ein Schritt: Position plus Geschwindigkeit mal Zeit (das gedeckelte Delta, in Sekunden).
func advance(delta_s: float) -> void:
	position += velocity * delta_s


## Die Drehung des Bildes (`getWarlockProjectileRotation`): der Flugwinkel plus der Versatz in Grad,
## weil die Nadel im Bild senkrecht steht.
func get_rotation_rad(rotation_offset_deg: float) -> float:
	return atan2(velocity.y, velocity.x) + deg_to_rad(rotation_offset_deg)
