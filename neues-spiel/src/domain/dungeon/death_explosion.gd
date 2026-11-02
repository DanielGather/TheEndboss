class_name DeathExplosion
extends RefCounted
## Die Explosion, die ein Elite mit dem Affix "Explosiv" beim Tod hinterlässt
## (PRD_Dungeon_Skalierung 8.2): erst eine sichtbare Vorwarnung (`telegraph_ms`), dann die
## Explosion, die genau einmal die Figur trifft, wenn ihr Kreis den Radius berührt, danach ein
## kurzer Blitz (`flash_ms`) und dann ist sie weg. Radius, Zeiten und Darstellung stehen im
## `DeathExplosionEffect`. Zustand eines Laufs, nie im Spielstand.

## Wo sie ist (die Stelle, an der der Gegner starb).
var position: Vector2
## Schaden an der Figur (schon mit dem Schaden-Multiplikator des Gegners).
var damage: float
## Die Farbe des Affixes.
var color: Color
## Die Config der Wirkung (Radius, Zeiten, Darstellung).
var effect: DeathExplosionEffect

var _elapsed_ms: float = 0.0
var _has_exploded: bool = false


static func create(
	blast_position: Vector2,
	blast_damage: float,
	blast_effect: DeathExplosionEffect,
	blast_color: Color
) -> DeathExplosion:
	var explosion := DeathExplosion.new()
	explosion.position = blast_position
	explosion.damage = blast_damage
	explosion.effect = blast_effect
	explosion.color = blast_color
	return explosion


## Radius in Einheiten.
func get_radius() -> float:
	return effect.radius_px


## Ein Schritt (das gedeckelte Delta in Millisekunden). Gibt den Schaden an der Figur zurück: nur in
## dem Schritt, in dem die Explosion geschieht, und nur wenn die Figur im Radius steht.
func advance(delta_ms: float, player_hitbox: CircleHitbox) -> float:
	_elapsed_ms += delta_ms
	if _has_exploded or _elapsed_ms < effect.telegraph_ms:
		return 0.0
	_has_exploded = true
	if position.distance_to(player_hitbox.center) <= effect.radius_px + player_hitbox.radius:
		return damage
	return 0.0


## Wie weit die Vorwarnung ist, 0 bis 1 (1 = es explodiert gleich).
func get_telegraph_progress() -> float:
	return clampf(_elapsed_ms / effect.telegraph_ms, 0.0, 1.0)


## Ist sie explodiert (der Blitz läuft)?
func has_exploded() -> bool:
	return _has_exploded


## Wie viel vom Blitz noch übrig ist, 1 bis 0; 0 vor der Explosion und ohne Blitz.
func get_flash_remaining() -> float:
	if not _has_exploded or effect.flash_ms <= 0.0:
		return 0.0
	return clampf(1.0 - (_elapsed_ms - effect.telegraph_ms) / effect.flash_ms, 0.0, 1.0)


## Ist sie ganz vorbei (explodiert und der Blitz erloschen)?
func is_finished() -> bool:
	return _has_exploded and _elapsed_ms >= effect.telegraph_ms + effect.flash_ms
