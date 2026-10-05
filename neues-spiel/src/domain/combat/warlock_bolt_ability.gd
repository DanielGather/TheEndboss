class_name WarlockBoltAbility
extends RefCounted
## Die erste Fähigkeit des Warlock, das Geschoss (`updateFrostbolts` und `spawnFrostbolt` in
## warlock.behavior.ts in TheIdle, ab Phase 1): In zufälligem Abstand schießt der Boss ein Geschoss
## von seiner Mitte gerade auf die Stelle, an der die Figur beim Abschuss steht; trifft es sie,
## nimmt sie Schaden, verlässt es die Arena, verschwindet es. Die Klasse entscheidet (Takt, Flug,
## Treffer); die Szene zeigt die Geschosse. Zustand eines Echtzeit-Laufs: Er gehört nie in den
## Spielstand.
##
## Reihenfolge eines Schritts wie in der Referenz: erst der Takt (ein neues Geschoss entsteht), dann
## fliegen alle Geschosse, auch das neue, und werden gegen die Figur und den Rand geprüft.

var _config: WarlockBoltConfig
var _ms_until_next_bolt: float
var _bolts: Array[WarlockBolt] = []
var _next_bolt_id: int = 1


## Die Fähigkeit mit ihrem ersten Abstand (ein Wurf, wie der Konstruktor des Warlock).
static func create(config: WarlockBoltConfig, rng: RandomNumberGenerator) -> WarlockBoltAbility:
	var ability := WarlockBoltAbility.new()
	ability._config = config
	ability._ms_until_next_bolt = ability._roll_interval_ms(rng, 1.0)
	return ability


## Wie lange es bis zum nächsten Geschoss dauert, in Millisekunden. Der Boss bremst, wenn es unter
## die Telegraph-Zeit fällt (der Aufrufer entscheidet das).
func get_ms_until_next_bolt() -> float:
	return _ms_until_next_bolt


## Die Geschosse in der Luft, in der Reihenfolge des Abschusses (eine Kopie).
func get_bolts() -> Array[WarlockBolt]:
	return _bolts.duplicate()


## Ein Schritt. `boss_position` ist die Mitte des Boss in diesem Frame, `player` die Hitbox der
## Figur, `interval_divisor` teilt den Abstand zum nächsten Geschoss (die Wut des Warlock, sonst 1).
## Gibt den Schaden an der Figur und zurück, ob ein Geschoss entstanden ist.
func advance(
	delta_ms: float,
	boss_position: Vector2,
	player: CircleHitbox,
	arena_size: Vector2,
	interval_divisor: float,
	rng: RandomNumberGenerator
) -> WarlockAbilityTick:
	var did_cast := false
	_ms_until_next_bolt -= delta_ms
	if _ms_until_next_bolt <= 0.0:
		_ms_until_next_bolt = _roll_interval_ms(rng, interval_divisor)
		_shoot(boss_position, player.center)
		did_cast = true

	var damage := 0.0
	var still_flying: Array[WarlockBolt] = []
	for bolt in _bolts:
		bolt.advance(delta_ms / 1000.0)
		if bolt.position.distance_to(player.center) <= _config.hit_radius + player.radius:
			damage += _config.damage
			continue
		if not _has_left_the_arena(bolt.position, arena_size):
			still_flying.append(bolt)
	_bolts = still_flying
	return WarlockAbilityTick.create(damage, did_cast)


## Der Abstand zum nächsten Geschoss: ein Wurf zwischen den Grenzen, geteilt durch `divisor`.
func _roll_interval_ms(rng: RandomNumberGenerator, divisor: float) -> float:
	var interval_s := RandomBetween.roll(rng, _config.min_interval_s, _config.max_interval_s)
	return interval_s * 1000.0 / divisor


## Ein neues Geschoss auf der Boss-Mitte, mit voller Fluggeschwindigkeit auf `target`. Liegt die
## Figur genau auf dem Boss, hat es keine Richtung und bleibt liegen (`normalized()` des Nullvektors
## ist der Nullvektor; die Referenz teilt dann durch 1).
func _shoot(boss_position: Vector2, target: Vector2) -> void:
	var velocity := (target - boss_position).normalized() * _config.speed
	_bolts.append(WarlockBolt.create(_next_bolt_id, boss_position, velocity))
	_next_bolt_id += 1


## Weiter als `arena_exit_margin` außerhalb der Arena (genau auf dem Rand fliegt es noch).
func _has_left_the_arena(point: Vector2, arena_size: Vector2) -> bool:
	var margin := _config.arena_exit_margin
	return (
		point.x < -margin
		or point.x > arena_size.x + margin
		or point.y < -margin
		or point.y > arena_size.y + margin
	)
