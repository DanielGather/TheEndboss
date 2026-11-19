class_name FrostBoltBarrage
extends RefCounted
## Die Frostblitze des Winters (PRD Boss2_Deathknight 3.4, Daniel 19.11.2026: „lass dann in den
## Kreis vom Bildschirmrand Frostblitze reinfliegen, denen man dann ausweichen muss“): Solange das
## Eis liegt, fliegen nacheinander `bolt_count` Blitze von zufälligen Stellen am Rand der Arena los,
## der erste `bolt_first_s` nach dem Einfrieren, dann alle `bolt_interval_s`. Jeder zielt auf die
## Stelle, an der die Figur beim Abflug steht, und fliegt gerade weiter (kein Nachlenken). Ein Blitz
## trifft höchstens einmal und verschwindet dabei; trifft er nicht, verschwindet er am Rand. Liegt
## der Startpunkt näher als `bolt_min_spawn_distance` an der Figur, startet er gegenüber (an der
## Mitte der Arena gespiegelt), damit immer Zeit zum Ausweichen bleibt. Ein Blitz in der Luft fliegt
## weiter, auch wenn das Eis schon weg ist. Die Daten eines Blitzes sind die der Arkankugel
## (`ArcaneOrb`: Nummer, Ort, Geschwindigkeit). Zustand eines Echtzeit-Laufs; reine Mathematik, der
## Zufall kommt von außen (Regel 5).

var _config: FrostNovaConfig
## Volles Leben der Figur beim Kampfstart; daraus der Schaden.
var _player_max_hp: float
var _bolts: Array[ArcaneOrb] = []
var _next_id: int = 1
## Lag das Eis im letzten Schritt? Beginnt es neu, beginnt auch eine neue Folge von Blitzen.
var _was_launching: bool = false
var _launched: int = 0
var _ms_until_launch: float = 0.0


static func create(config: FrostNovaConfig, player_max_hp: float) -> FrostBoltBarrage:
	var barrage := FrostBoltBarrage.new()
	barrage._config = config
	barrage._player_max_hp = player_max_hp
	return barrage


## Die Blitze in der Luft, in der Reihenfolge des Abflugs (eine Kopie).
func get_bolts() -> Array[ArcaneOrb]:
	return _bolts.duplicate()


## Der Schaden eines Blitzes.
func get_damage() -> float:
	return _player_max_hp * _config.bolt_damage_percent_of_max_hp / 100.0


## Ein Schritt. `is_launching` sagt, ob das Eis gerade liegt (nur dann fliegen neue Blitze los).
## Im Schritt, in dem das Eis beginnt, läuft die Uhr der Blitze noch nicht (es beginnt an seinem
## Ende).
## Gibt den Schaden an der Figur zurück.
func advance(
	delta_ms: float,
	player: CircleHitbox,
	arena_size: Vector2,
	rng: RandomNumberGenerator,
	is_launching: bool
) -> float:
	var launch_ms := delta_ms
	if is_launching and not _was_launching:
		_launched = 0
		_ms_until_launch = _config.bolt_first_s * 1000.0
		launch_ms = 0.0
	_was_launching = is_launching
	if is_launching:
		_launch_due(launch_ms, player, arena_size, rng)
	return _fly(delta_ms / 1000.0, player, arena_size)


## Fällige Blitze fliegen los, höchstens `bolt_count` je Eis.
func _launch_due(
	delta_ms: float, player: CircleHitbox, arena_size: Vector2, rng: RandomNumberGenerator
) -> void:
	_ms_until_launch -= delta_ms
	while _ms_until_launch <= 0.0 and _launched < _config.bolt_count:
		var start := _get_start(player, arena_size, rng)
		var direction := (player.center - start).normalized()
		_bolts.append(ArcaneOrb.create(_next_id, start, direction * _config.bolt_speed))
		_next_id += 1
		_launched += 1
		_ms_until_launch += _config.bolt_interval_s * 1000.0


## Ein zufälliger Punkt auf dem Rand der Arena; zu nah an der Figur, dann der gegenüber.
func _get_start(player: CircleHitbox, arena_size: Vector2, rng: RandomNumberGenerator) -> Vector2:
	var start := _get_edge_point(rng.randf() * 2.0 * (arena_size.x + arena_size.y), arena_size)
	if start.distance_to(player.center) < _config.bolt_min_spawn_distance:
		start = arena_size - start
	return start


## Der Punkt nach `along` Einheiten auf dem Rand, links oben beginnend im Uhrzeigersinn.
func _get_edge_point(along: float, arena_size: Vector2) -> Vector2:
	if along < arena_size.x:
		return Vector2(along, 0.0)
	along -= arena_size.x
	if along < arena_size.y:
		return Vector2(arena_size.x, along)
	along -= arena_size.y
	if along < arena_size.x:
		return Vector2(arena_size.x - along, arena_size.y)
	return Vector2(0.0, arena_size.y - (along - arena_size.x))


## Alle Blitze fliegen einen Schritt. Berührt der Weg dieses Schritts die Figur, trifft er und
## verschwindet; wer die Arena verlassen hat, verschwindet ohne Schaden.
func _fly(delta_s: float, player: CircleHitbox, arena_size: Vector2) -> float:
	var damage := 0.0
	var still_flying: Array[ArcaneOrb] = []
	for bolt in _bolts:
		var from := bolt.position
		bolt.advance(delta_s)
		var closest := Geometry2D.get_closest_point_to_segment(player.center, from, bolt.position)
		if closest.distance_to(player.center) <= _config.bolt_radius + player.radius:
			damage += get_damage()
			continue
		if not Rect2(Vector2.ZERO, arena_size).grow(_config.bolt_radius).has_point(bolt.position):
			continue
		still_flying.append(bolt)
	_bolts = still_flying
	return damage
