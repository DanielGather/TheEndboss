class_name SlimeGlob
extends RefCounted
## Ein Schleimklumpen eines Spuckers (Seuchen-Ghul, Wunsch von Daniel vom 29.11.2026): fliegt in
## `flight_ms` vom Maul zum Ziel, die Stelle, an der die Figur beim Spucken stand. Die Bahn am
## Boden ist gerade, darüber steht ein Bogen (nur Anblick). Beim Landen trifft er, wenn sich der
## Kreis der Figur und sein Trefferkreis berühren, und hinterlässt eine Giftpfütze. Kreis-Mathematik
## (Regel 10); die Szene zeigt ihn nur. Zustand eines Laufs, nie im Spielstand.

## Nummer im Lauf (vergibt `SlimeField`; die Ansicht ordnet damit zu).
var id: int = 0
## Startpunkt am Boden (das Maul).
var start: Vector2
## Landepunkt.
var target: Vector2
## Schaden eines Volltreffers (mit den Faktoren des Spuckers).
var damage: float
## Der Spucker, dessen Werte Flug und Pfütze bestimmen (skaliert beim Spawnen).
var spitter: SpitterEnemyDef

var _elapsed_ms: float = 0.0


## Ein Klumpen von `from` nach `to` mit den Werten des Spuckers.
static func launch(from: Vector2, to: Vector2, spitter_def: SpitterEnemyDef) -> SlimeGlob:
	var glob := SlimeGlob.new()
	glob.start = from
	glob.target = to
	glob.damage = spitter_def.glob_damage
	glob.spitter = spitter_def
	return glob


## Ein Schritt (das gedeckelte Delta in Millisekunden).
func advance(delta_ms: float) -> void:
	_elapsed_ms = minf(_elapsed_ms + delta_ms, spitter.glob_flight_ms)


## Wie weit der Flug ist (0 bis 1).
func get_progress() -> float:
	return clampf(_elapsed_ms / spitter.glob_flight_ms, 0.0, 1.0)


## Der Flug ist vorbei (der Klumpen liegt am Ziel).
func has_landed() -> bool:
	return get_progress() >= 1.0


## Der Punkt am Boden unter dem Klumpen.
func get_ground_position() -> Vector2:
	return start.lerp(target, get_progress())


## Die Höhe über dem Boden (Parabel, im Scheitel `glob_arc_height_px`).
func get_height() -> float:
	var progress := get_progress()
	return 4.0 * spitter.glob_arc_height_px * progress * (1.0 - progress)


## Der Zustand des Klumpens vor `back_ms` (für den Schweif): Punkt am Boden minus Höhe.
func get_drawn_position_before(back_ms: float) -> Vector2:
	var progress := clampf((_elapsed_ms - back_ms) / spitter.glob_flight_ms, 0.0, 1.0)
	var height := 4.0 * spitter.glob_arc_height_px * progress * (1.0 - progress)
	return start.lerp(target, progress) - Vector2(0.0, height)


## Trifft der gelandete Klumpen die Figur?
func is_hitting(player_hitbox: CircleHitbox) -> bool:
	return (
		target.distance_to(player_hitbox.center)
		<= player_hitbox.radius + spitter.glob_hit_radius_px
	)
