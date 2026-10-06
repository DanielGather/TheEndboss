class_name ExpOrbsView
extends Node2D
## Die EXP-Orbs am Boden (`acquireGraphics` und `update` in ExpOrbController.ts in TheIdle): je Orb
## ein `Sprite2D` mit dem Bild der `ExpOrbLootConfig`, an der Stelle und in der Größe, die die
## Domain sagt (`ExpOrbField`, `LootPickup`: Sprung, Schweben, Magnet, Schrumpfen). Abgleich je
## Frame über die Nummer der Orbs (neu anlegen, nachführen, entfernen).

## Bild, Größe und Bewegung der Orbs (aus der `DungeonConfig` des Laufs, setzt die Welt).
var config: ExpOrbLootConfig = null

var _sprites: Dictionary[int, Sprite2D] = {}


## Gleicht die Bilder mit den Orbs ab; `player_position` für das Schrumpfen im Magnet.
func sync(field: ExpOrbField, player_position: Vector2) -> void:
	var seen: Dictionary[int, bool] = {}
	for orb in field.get_orbs():
		seen[orb.id] = true
		var sprite: Sprite2D = _sprites.get(orb.id)
		if sprite == null:
			sprite = Sprite2D.new()
			sprite.texture = config.texture
			add_child(sprite)
			_sprites[orb.id] = sprite
		sprite.position = orb.pickup.get_display_position()
		var scale_factor := orb.pickup.get_scale_factor(player_position, config.motion)
		sprite.scale = Vector2.ONE * config.sprite_scale * scale_factor
	for orb_id: int in _sprites.keys():
		if not seen.has(orb_id):
			_sprites[orb_id].queue_free()
			_sprites.erase(orb_id)


func get_sprite_count() -> int:
	return _sprites.size()


## Das Bild des Orbs mit dieser Nummer, oder `null`.
func get_sprite(orb_id: int) -> Sprite2D:
	return _sprites.get(orb_id)
