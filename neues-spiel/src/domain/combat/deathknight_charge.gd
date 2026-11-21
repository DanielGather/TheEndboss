class_name DeathknightCharge
extends RefCounted
## Der Sturmangriff des Deathknight als Entscheidung (PRD Boss2_Deathknight 3.2): Ist er fällig,
## steht der Boss, und ein Streifen von ihm in Richtung der Figur warnt `windup_s` lang. Die
## Richtung steht beim Beginn der Warnung fest, der Streifen endet nach `max_distance` oder am Rand
## der Arena. Dann stürmt der Boss mit `speed` bis ans Ende; berührt er die Figur dabei, nimmt sie
## `damage` (einmal je Sturm). Danach steht er `recovery_s` lang, und die Pause bis zum nächsten
## Sturm beginnt.
##
## In der Wut (unter `enrage_hp_ratio` Leben, Daniel 19.11.2026) wird daraus eine Serie von
## `enrage_min_count` bis `enrage_max_count` Stürmen: Nach jedem steht er nur
## `enrage_recovery_s`, der nächste zielt neu auf die Figur, warnt `enrage_windup_s` und ist um
## `enrage_speed_step` schneller als der erste. Zustand eines Echtzeit-Laufs; reine Mathematik, der
## Zufall (Länge der Serie) kommt von außen (Regel 5).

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
var _windup_ms: float = 0.0
var _origin: Vector2
var _end: Vector2
var _direction: Vector2
var _position: Vector2
var _has_hit: bool = false
## Der wievielte Sturm der laufenden Serie (0 = der erste); ohne Wut immer 0.
var _series_index: int = 0
## So viele Stürme kommen in dieser Serie noch nach dem laufenden.
var _series_left: int = 0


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
	return clampf(1.0 - _state_ms / _windup_ms, 0.0, 1.0)


## Wo der Sturm den Boss hingebracht hat (im Sturm und in der Erholung danach).
func get_position() -> Vector2:
	return _position


## Das Tempo des laufenden Sturms: in einer Serie je Sturm um `enrage_speed_step` schneller.
func get_speed() -> float:
	return _config.speed * (1.0 + _config.enrage_speed_step * _series_index)


## Ein Schritt. `boss_position` und `boss_radius` sind die des Bosses, `margin` sein Abstand zum
## Rand der Arena (Radius plus Randabstand der Bewegung), `player` die Hitbox der Figur.
## `may_start` ist falsch, solange eine andere Fähigkeit läuft: Ein fälliger Sturm wartet.
## `is_enraged` sagt, ob ein neuer Sturm eine Serie beginnt (`rng` würfelt ihre Länge). Gibt den
## Schaden an der Figur zurück.
func advance(
	delta_ms: float,
	boss_position: Vector2,
	boss_radius: float,
	margin: float,
	player: CircleHitbox,
	arena_size: Vector2,
	phase: BossPhase.Phase,
	may_start: bool,
	is_enraged: bool,
	rng: RandomNumberGenerator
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
			_recover(delta_ms, margin, player, arena_size)
			return 0.0
	if not _config.is_available_in(phase):
		return 0.0
	if _ms_until_next < 0.0:
		_ms_until_next = _config.first_charge_s * 1000.0
	_ms_until_next = maxf(0.0, _ms_until_next - delta_ms)
	if _ms_until_next <= 0.0 and may_start:
		_series_index = 0
		_series_left = 0
		if is_enraged:
			var count := rng.randi_range(_config.enrage_min_count, _config.enrage_max_count)
			_series_left = count - 1
		_start(boss_position, margin, player, arena_size, _config.windup_s)
	return 0.0


## Ein einzelner Sturm sofort, außerhalb des Takts (auf die gefesselte Figur in der Fessel der Wut,
## Wunsch von Daniel vom 21.11.2026): Er warnt `windup_s` lang in Richtung der Figur, danach
## beginnt die gewohnte Pause. Läuft schon ein Sturm, ändert sich nichts.
func start_forced(
	boss_position: Vector2,
	margin: float,
	player: CircleHitbox,
	arena_size: Vector2,
	windup_s: float
) -> void:
	if is_busy():
		return
	_series_index = 0
	_series_left = 0
	_start(boss_position, margin, player, arena_size, windup_s)


## Die Erholung läuft; ist sie vorbei, kommt der nächste Sturm der Serie oder die Pause.
func _recover(delta_ms: float, margin: float, player: CircleHitbox, arena_size: Vector2) -> void:
	_state_ms -= delta_ms
	if _state_ms > 0.0:
		return
	if _series_left > 0:
		_series_left -= 1
		_series_index += 1
		_start(_position, margin, player, arena_size, _config.enrage_windup_s)
		return
	_state = State.IDLE
	_ms_until_next = _config.cooldown_s * 1000.0


## Die Warnung beginnt (`windup_s` lang): Richtung zur Figur (liegt sie genau auf dem Boss, nach
## rechts), Ende nach `max_distance` oder am Rand.
func _start(
	boss_position: Vector2,
	margin: float,
	player: CircleHitbox,
	arena_size: Vector2,
	windup_s: float
) -> void:
	_direction = (player.center - boss_position).normalized()
	if _direction.is_zero_approx():
		_direction = Vector2.RIGHT
	_origin = boss_position
	var min_point := Vector2(margin, margin)
	var reach := _reach(_origin, _direction, min_point, arena_size - min_point)
	_end = _origin + _direction * reach
	_state = State.WINDUP
	_windup_ms = windup_s * 1000.0
	_state_ms = _windup_ms
	_has_hit = false


## Ein Schritt des Sturms bis höchstens ans Ende. Berührt der Weg dieses Schritts die Figur, trifft
## er (einmal je Sturm). Am Ende steht er: kurz, wenn die Serie weitergeht.
func _dash(delta_ms: float, boss_radius: float, player: CircleHitbox) -> float:
	var remaining := _position.distance_to(_end)
	var travel := minf(get_speed() * delta_ms / 1000.0, remaining)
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
		var recovery_s := _config.enrage_recovery_s if _series_left > 0 else _config.recovery_s
		_state_ms = recovery_s * 1000.0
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
