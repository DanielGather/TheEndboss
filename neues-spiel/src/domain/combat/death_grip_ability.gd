class_name DeathGripAbility
extends RefCounted
## Der Todesgriff des Deathknight als Entscheidung (PRD Boss2_Deathknight 3.3, neu nach Daniels
## Probelauf 19.11.2026): Ist er fällig, zielt eine Linie `aim_s` lang auf die Figur (sie folgt
## ihr). Dann hängt die Kette an ihr, garantiert. Die Figur bleibt in einem kleinen Kreis
## (`get_constraint`, wie im Knochengefängnis), und dessen Mitte wandert mit `pull_speed` zum Boss:
## Die Arena nimmt die Figur darin mit. Erreicht die Mitte den Boss (die Figur berührt ihn), ist es
## tödlich. Wer draußen steht (Blink), hat die Kette zerrissen; Feuerbälle auf das Kettenglied
## (`get_targets`, in der Mitte zwischen Boss und Figur) zerstören sie. Danach beginnt die Pause.
##
## In der Simulation entscheidet der Filter beim Anlegen der Kette, ob die Figur hinausblinkt
## (`DEATH_GRIP`, mit Blink abwendbar): Sie kann nicht selbst blinken. Zustand eines
## Echtzeit-Laufs; reine Mathematik, kein Node (Regel 5).

## Was der Todesgriff gerade tut.
enum State {
	## Wartet auf den nächsten Griff.
	IDLE,
	## Die Linie zielt auf die Figur.
	AIMING,
	## Die Kette hängt an der Figur und zieht sie zum Boss.
	BOUND,
}

## Der Schaden, wenn die Figur beim Boss ankommt: tödlich, und kein Filter weicht ihm aus.
const LETHAL_DAMAGE: float = INF

var _config: DeathGripConfig
var _max_chain_hp: float
var _state: State = State.IDLE
## Bis zum nächsten Zielen, in Millisekunden; negativ, solange der Griff in keiner Phase verfügbar
## war (dann beginnt die Uhr mit `first_cast_s`).
var _ms_until_next: float = -1.0
var _aim_ms: float = 0.0
var _direction: Vector2 = Vector2.RIGHT
var _center: Vector2
var _bound_radius: float = 0.0
var _boss_center: Vector2
var _chain_hp: float = 0.0
## Das Tempo dieses Zugs: höchstens `pull_speed`, langsamer, wenn die Figur nah steht
## (`min_pull_s`).
var _pull_speed: float = 0.0
## Bis der Zug tödlich sein darf, in Millisekunden.
var _pull_left_ms: float = 0.0
## Die Nummer der laufenden Kette als Ziel (ab 1; der Boss hat 0).
var _chain_id: int = 0


## Der Griff mit dem Leben des Kettenglieds mal dem Faktor der Stufe.
static func create(config: DeathGripConfig, chain_hp_multiplier: float = 1.0) -> DeathGripAbility:
	var grip := DeathGripAbility.new()
	grip._config = config
	grip._max_chain_hp = config.chain_hp * chain_hp_multiplier
	return grip


func get_state() -> State:
	return _state


## Läuft gerade ein Griff (Zielen oder Kette)? Dann steht der Boss.
func is_busy() -> bool:
	return _state != State.IDLE


## Die Richtung, in die die Linie zielt.
func get_direction() -> Vector2:
	return _direction


## Wie weit das Zielen ist (0 bis 1); außerhalb 0.
func get_aim_progress() -> float:
	if _state != State.AIMING:
		return 0.0
	return clampf(1.0 - _aim_ms / (_config.aim_s * 1000.0), 0.0, 1.0)


## Wo die Kette die Figur gerade hält (die Mitte des Kreises).
func get_bound_center() -> Vector2:
	return _center


## Wo das Kettenglied hängt: in der Mitte zwischen Boss und Figur.
func get_link_center() -> Vector2:
	return _boss_center.lerp(_center, 0.5)


## Das Leben des Kettenglieds als Bruchteil (0 bis 1); ohne Kette 0.
func get_chain_fraction() -> float:
	if _state != State.BOUND:
		return 0.0
	return _chain_hp / _max_chain_hp


## Hält die Kette die Figur gerade fest?
func is_player_bound() -> bool:
	return _state == State.BOUND


## Der Kreis, in dem die gefesselte Figur bleiben muss (`null`, wenn sie nicht gefesselt ist).
func get_constraint() -> PlayerConstraint:
	if not is_player_bound():
		return null
	return PlayerConstraint.create(_center, _bound_radius)


## Das Kettenglied als Ziel des Feuerballs (leer ohne Kette).
func get_targets() -> Array[CombatTarget]:
	var targets: Array[CombatTarget] = []
	if not is_player_bound():
		return targets
	var hitbox := CircleHitbox.create(get_link_center(), _config.chain_hitbox_radius)
	targets.append(CombatTarget.create(_chain_id, hitbox, CombatTarget.Kind.CHAIN))
	return targets


## Schaden am Kettenglied mit dieser Nummer; bei 0 Leben ist die Kette zerstört. Eine andere
## Nummer ändert nichts.
func damage_chain(chain_id: int, amount: float) -> void:
	if not is_player_bound() or chain_id != _chain_id:
		return
	_chain_hp = maxf(0.0, _chain_hp - amount)
	if _chain_hp <= 0.0:
		_finish()


## Ein Schritt mit der Hitbox des Bosses, der Figur und der Phase. `may_start` ist falsch, solange
## eine andere Fähigkeit läuft: Ein fälliger Griff wartet. Gibt den Schaden an der Figur zurück
## (tödlich, wenn sie ankommt).
func advance(
	delta_ms: float,
	boss: CircleHitbox,
	player: CircleHitbox,
	phase: BossPhase.Phase,
	may_start: bool,
	hit_filter: PlayerHitFilter
) -> float:
	_boss_center = boss.center
	match _state:
		State.AIMING:
			_aim(delta_ms, boss, player, hit_filter)
			return 0.0
		State.BOUND:
			return _pull(delta_ms, boss, player)
	if not _config.is_available_in(phase):
		return 0.0
	if _ms_until_next < 0.0:
		_ms_until_next = _config.first_cast_s * 1000.0
	_ms_until_next = maxf(0.0, _ms_until_next - delta_ms)
	if _ms_until_next <= 0.0 and may_start:
		_state = State.AIMING
		_aim_ms = _config.aim_s * 1000.0
		_aim(0.0, boss, player, hit_filter)
	return 0.0


## Die Linie folgt der Figur; ist das Zielen vorbei, hängt die Kette (in der Simulation blinkt die
## Figur dabei vielleicht hinaus).
func _aim(
	delta_ms: float, boss: CircleHitbox, player: CircleHitbox, hit_filter: PlayerHitFilter
) -> void:
	var toward := (player.center - _boss_center).normalized()
	if not toward.is_zero_approx():
		_direction = toward
	_aim_ms -= delta_ms
	if _aim_ms > 0.0:
		return
	if PlayerHitFilter.apply(hit_filter, CombatMechanic.Kind.DEATH_GRIP, 1.0) <= 0.0:
		_finish()
		return
	_state = State.BOUND
	_center = player.center
	_bound_radius = player.radius + _config.hold_slack
	_chain_hp = _max_chain_hp
	var way := maxf(0.0, _center.distance_to(boss.center) - (boss.radius + player.radius))
	_pull_speed = minf(_config.pull_speed, way / _config.min_pull_s)
	_pull_left_ms = _config.min_pull_s * 1000.0
	_chain_id += 1


## Die Kette zieht einen Schritt; wer draußen steht, hat sie zerrissen. Berührt die Figur den Boss
## und ist `min_pull_s` vorbei, ist es tödlich.
func _pull(delta_ms: float, boss: CircleHitbox, player: CircleHitbox) -> float:
	if not get_constraint().contains(player.center):
		_finish()
		return 0.0
	var to_boss := boss.center - _center
	var remaining := to_boss.length() - (boss.radius + player.radius)
	_pull_left_ms -= delta_ms
	var travel := minf(_pull_speed * delta_ms / 1000.0, maxf(0.0, remaining))
	if remaining - travel <= 0.0 and _pull_left_ms <= 0.0:
		_finish()
		return LETHAL_DAMAGE
	_center += to_boss.normalized() * travel
	return 0.0


## Der Griff ist vorbei; die Pause beginnt.
func _finish() -> void:
	_state = State.IDLE
	_ms_until_next = _config.cooldown_s * 1000.0
