class_name WarlockBoltView
extends Node2D
## Ein Geschoss des Warlock in der Szene (`createWarlockProjectileSprite` und
## `getWarlockProjectileRotation` in warlock.visuals.ts in TheIdle): eine senkrechte Nadel
## (`Warlock_Death.png`, Bild 9) mit dem Drehpunkt an der Position, gedreht um den Flugwinkel plus
## den Versatz der Config (die Nadel steht im Bild senkrecht) und vergrößert. Gedreht wird die
## Wurzel, skaliert das Bild.
##
## Die Ansicht führt nur aus: Wo das Geschoss ist und was es trifft, entscheidet die Domain
## (`WarlockBoltAbility`, `WarlockBolt`); sie folgt ihr (`sync_to_bolt`). Der Trefferkreis des
## Debug-Overlays (`WarlockDebugOverlay`) ist unabhängig von der Größe dieses Bildes (Regel 8).

var _bolt: WarlockBolt = null
var _shared_frames: SpriteFrames = null
var _visual: WarlockVisualConfig = null

@onready var _sprite: AnimatedSprite2D = %Sprite


## Gibt der Ansicht, was sie zum Zeigen braucht (die `SpriteFrames` mit dem Clip `projectile` teilen
## sich alle Geschosse). Wird vor dem Einhängen aufgerufen; angewendet wird es in `_ready()`.
func setup(new_bolt: WarlockBolt, shared_frames: SpriteFrames, visual: WarlockVisualConfig) -> void:
	_bolt = new_bolt
	_shared_frames = shared_frames
	_visual = visual


func _ready() -> void:
	_sprite.sprite_frames = _shared_frames
	# Das Bild hängt mit seinem Drehpunkt an der Position, die Skalierung wirkt um ihn.
	_sprite.offset = -_visual.projectile_pivot_px
	_sprite.scale = Vector2.ONE * _visual.projectile_scale
	_sprite.play(WarlockVisualConfig.CLIP_PROJECTILE)
	sync_to_bolt()


## Setzt die Ansicht auf den Ort und die Richtung des Geschosses der Domain.
func sync_to_bolt() -> void:
	position = _bolt.position
	rotation = _bolt.get_rotation_rad(_visual.projectile_rotation_offset_deg)


## Die Nummer des Geschosses der Domain: Der Boss ordnet damit Ansicht und Geschoss zu.
func get_bolt_id() -> int:
	return _bolt.id
