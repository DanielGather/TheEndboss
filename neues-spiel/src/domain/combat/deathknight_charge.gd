class_name DeathknightCharge
extends RefCounted
## Der Sturmangriff des Deathknight als Entscheidung (PRD Boss2_Deathknight 3.2): Ist er fällig,
## steht der Boss, und ein Streifen von ihm in Richtung der Figur warnt `windup_s` lang. Die
## Richtung steht beim Beginn der Warnung fest, der Streifen endet nach `max_distance` oder am Rand
## der Arena. Dann stürmt der Boss mit `speed` bis ans Ende; berührt er die Figur dabei, nimmt sie
## `damage` (einmal je Sturm). Danach steht er `recovery_s` lang, und die Pause bis zum nächsten
## Sturm beginnt. Zustand eines Echtzeit-Laufs; reine Mathematik, kein Node (Regel 5).

## Was der Sturmangriff gerade tut.
enum State {
	## Wartet auf den nächsten Sturm.
	IDLE,
	## Der Streifen warnt, der Boss steht.
	WINDUP,
	## Der Boss stürmt den Streifen entlang.
	DASHING,
	## Der Boss steht nach dem Sturm.
	RECOVERY,
}

var _config: DeathknightChargeConfig
var _state: State = State.IDLE
## Bis zur nächsten Warnung, in Millisekunden; negativ, solange der Sturm in keiner Phase verfügbar
## war (dann beginnt die Uhr mit `first_charge_s`).
var _ms_until_next: float = -1.0
var _state_ms: float = 0.0
var _origin: Vector2
var _end: Vector2
var _direction: Vector2
var _position: Vector2
var _has_hit: bool = false


static func create(config: DeathknightChargeConfig) -> DeathknightCharge:
	var charge := DeathknightCharge.new()
	charge._config = config
	return charge


func get_state() -> State:
	return _state


## Bestimmt der Sturm gerade, wo der Boss steht (Warnung, Sturm, Erholung)?
func is_busy() -> bool:
	return _state != State.IDLE


## Wo der Streifen beginnt (der Boss beim Beginn der Warnung).
func get_origin() -> Vector2:
	return _origin


## Wo der Streifen endet.
func get_end() -> Vector2:
	return _end


## Wie weit die Warnung ist (0 bis 1); außerhalb der Warnung 0.
func get_windup_progress() -> float:
	if _state != State.WINDUP:
		return 0.0
	return clampf(1.0 - _state_ms / (_config.windup_s * 1000.0), 0.0, 1.0)


## Wo der Sturm den Boss hingebracht hat (im Sturm und in der Erholung danach).
func get_position() -> Vector2:
	return _position


## Ein Schritt. `boss_position` und `boss_radius` sind die des Bosses, `margin` sein Abstand zum
## Rand der Arena (Radius plus Randabstand der Bewegung), `player` die Hitbox der Figur.
## `may_start` ist falsch, solange eine andere Fähigkeit läuft: Ein fälliger Sturm wartet. Gibt den
## Schaden an der Figur zurück.
func advance(
	delta_ms: float,
	boss_position: Vector2,
	boss_radius: float,
	margin: float,
	player: CircleHitbox,
	arena_size: Vector2,
	phase: BossPhase.Phase,
	may_start: bool
) -> float:
	match _state:
		State.WINDUP:
			_state_ms -= delta_ms
			if _state_ms <= 0.0:
				_state = State.DASHING
				_position = _origin
			return 0.0
		State.DASHING:
			return _dash(delta_ms, boss_radius, player)
		State.RECOVERY:
			_state_ms -= delta_ms
			if _state_ms <= 0.0:
				_state = State.IDLE
				_ms_until_next = _config.cooldown_s * 1000.0
			return 0.0
	if not _config.is_available_in(phase):
		return 0.0
	if _ms_until_next < 0.0:
		_ms_until_next = _config.first_charge_s * 1000.0
	_ms_until_next = maxf(0.0, _ms_until_next - delta_ms)
	if _ms_until_next <= 0.0 and may_start:
		_start(boss_position, margin, player, arena_size)
	return 0.0


## Die Warnung beginnt: Richtung zur Figur (liegt sie genau auf dem Boss, nach rechts), Ende nach
## `max_distance` oder am Rand.
func _start(
	boss_position: Vector2, margin: float, player: CircleHitbox, arena_size: Vector2
) -> void:
	_direction = (player.center - boss_position).normalized()
	if _direction.is_zero_approx():
		_direction = Vector2.RIGHT
	_origin = boss_position
	var min_point := Vector2(margin, margin)
	var reach := _reach(_origin, _direction, min_point, arena_size - min_point)
	_end = _origin + _direction * reach
	_state = State.WINDUP
	_state_ms = _config.windup_s * 1000.0
	_has_hit = false


## Ein Schritt des Sturms bis höchstens ans Ende. Berührt der Weg dieses Schritts die Figur, trifft
## er (einmal je Sturm).
func _dash(delta_ms: float, boss_radius: float, player: CircleHitbox) -> float:
	var remaining := _position.distance_to(_end)
	var travel := minf(_config.speed * delta_ms / 1000.0, remaining)
	var next_position := _position + _direction * travel
	var damage := 0.0
	if not _has_hit:
		var closest := Geometry2D.get_closest_point_to_segment(
			player.center, _position, next_position
		)
		if closest.distance_to(player.center) <= boss_radius + player.radius:
			_has_hit = true
			damage = _config.damage
	_position = next_position
	if travel >= remaining:
		_state = State.RECOVERY
		_state_ms = _config.recovery_s * 1000.0
	return damage


## So weit reicht der Streifen von `origin` in Richtung `direction`, bis `max_distance` oder bis die
## Mitte des Bosses den Rand (`min_point` bis `max_point`) erreicht.
func _reach(origin: Vector2, direction: Vector2, min_point: Vector2, max_point: Vector2) -> float:
	var reach := _config.max_distance
	if direction.x > 0.0:
		reach = minf(reach, (max_point.x - origin.x) / direction.x)
	elif direction.x < 0.0:
		reach = minf(reach, (min_point.x - origin.x) / direction.x)
	if direction.y > 0.0:
		reach = minf(reach, (max_point.y - origin.y) / direction.y)
	elif direction.y < 0.0:
		reach = minf(reach, (min_point.y - origin.y) / direction.y)
	return maxf(0.0, reach)
