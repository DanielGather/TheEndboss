class_name SoulHarvest
extends RefCounted
## Eine Seelenernte als Entscheidung (PRD Boss3_Seelenhirte, Abschnitt 3.4): Teleport in die Mitte
## (verschwinden, Bodenkreis, auftauchen), dann Anker auf dem Kreis um die Mitte und der Zauber
## (`AreaCast`). Ist er fertig, trifft er die Figur tödlich und beginnt von vorn (Entscheidung mit
## Daniel: Überlebt sie mit Funkenschild oder Phönixfeder, läuft die Ernte weiter). Fällt der letzte
## Anker, bricht der Zauber ab und der Boss ist erschöpft; danach ist die Ernte vorbei (`DONE`).
## Zustand eines Echtzeit-Laufs; der `SoulShepherdState` startet und beendet sie.

## Wo die Ernte steht.
enum State {
	## Der Boss verschwindet (kein Ziel, kein Kontakt).
	TELEPORT_OUT,
	## Nur der Bodenkreis in der Mitte glüht.
	MARKER,
	## Der Boss taucht in der Mitte auf (ab hier immun).
	TELEPORT_IN,
	## Anker stehen, der Zauber läuft.
	CHANNELING,
	## Alle Anker sind zerstört: Der Boss steht, greift nicht an und nimmt mehr Schaden.
	EXHAUSTED,
	## Die Ernte ist vorbei.
	DONE,
}

var _config: SoulHarvestConfig
var _harvest_index: int
var _anchor_hp: float
var _bolt_config: WarlockArcaneOrbConfig
var _center: Vector2
var _ids: TargetIds
var _start_angle_rad: float
var _state: State = State.TELEPORT_OUT
var _ms_in_state: float = 0.0
var _anchors: Array[SoulAnchor] = []
var _cast: AreaCast = null
var _has_arrived: bool = false
var _regenerated: Array[int] = []
var _destroyed: Array[Vector2] = []
var _cast_completed: bool = false
var _cast_interrupted: bool = false


## Ernte Nummer `harvest_index` (0 = I, 1 = II) um `center`. Leben der Anker und Schaden der Blitze
## sind schon mit der Ausrüstung skaliert. Der Startwinkel der Anker wird jetzt gewürfelt.
static func create(
	config: SoulHarvestConfig,
	harvest_index: int,
	anchor_hp: float,
	bolt_config: WarlockArcaneOrbConfig,
	center: Vector2,
	ids: TargetIds,
	rng: RandomNumberGenerator
) -> SoulHarvest:
	var harvest := SoulHarvest.new()
	harvest._config = config
	harvest._harvest_index = harvest_index
	harvest._anchor_hp = anchor_hp
	harvest._bolt_config = bolt_config
	harvest._center = center
	harvest._ids = ids
	harvest._start_angle_rad = rng.randf() * TAU
	return harvest


func get_state() -> State:
	return _state


## Die Mitte der Arena, in der der Boss zaubert.
func get_center() -> Vector2:
	return _center


## Die Anker (auch zerstörte, solange ihre Blitze fliegen; nur lesen).
func get_anchors() -> Array[SoulAnchor]:
	return _anchors.duplicate()


## Der Schaden eines Seelenblitzes.
func get_bolt_damage() -> float:
	return _bolt_config.damage


## Ist der Boss ein Ziel (nicht beim Verschwinden und im Bodenkreis)?
func is_boss_targetable() -> bool:
	return _state != State.TELEPORT_OUT and _state != State.MARKER


## Ist der Boss immun (vom Auftauchen bis zum Abbruch des Zaubers)?
func is_boss_immune() -> bool:
	return _state == State.TELEPORT_IN or _state == State.CHANNELING


## Wie weit der Zauber ist (0 bis 1).
func get_cast_progress() -> float:
	return _cast.get_progress() if _cast != null else 0.0


## Wie lange der Zauber noch braucht, in Millisekunden.
func get_cast_remaining_ms() -> float:
	return (1.0 - get_cast_progress()) * _config.cast_s[_harvest_index] * 1000.0


## Wie lange es bis zur Fokus-Heilung dieses Ankers dauert, in Millisekunden.
func get_ms_until_regen(anchor: SoulAnchor) -> float:
	return maxf(0.0, _config.anchor_regen_delay_s * 1000.0 - anchor.ms_since_hit)


## Die lebenden Anker als Ziele des Feuerballs.
func get_targets() -> Array[CombatTarget]:
	var targets: Array[CombatTarget] = []
	if _state != State.CHANNELING:
		return targets
	for anchor in _anchors:
		if anchor.is_destroyed:
			continue
		var hitbox := CircleHitbox.create(anchor.position, _config.anchor_hitbox_radius)
		targets.append(CombatTarget.create(anchor.id, hitbox, CombatTarget.Kind.ANCHOR))
	return targets


## Schaden am Anker mit dieser Nummer: Er wurde getroffen (die Fokus-Zeit beginnt neu); bei 0 Leben
## zerspringt er. Fällt der letzte, bricht der Zauber ab und der Boss ist erschöpft.
func damage_anchor(anchor_id: int, amount: float) -> void:
	if _state != State.CHANNELING:
		return
	for anchor in _anchors:
		if anchor.id != anchor_id or anchor.is_destroyed:
			continue
		anchor.hp = maxf(0.0, anchor.hp - amount)
		anchor.ms_since_hit = 0.0
		if anchor.hp <= 0.0:
			anchor.is_destroyed = true
			_destroyed.append(anchor.position)
			_exhaust_if_all_destroyed()
		return


## Ist der Boss seit dem letzten Aufruf in der Mitte angekommen? Nur einmal wahr.
func consume_arrival() -> bool:
	var has_arrived := _has_arrived
	_has_arrived = false
	return has_arrived


## Die Nummern der Anker, die sich seit dem letzten Aufruf voll geheilt haben; danach leer.
func consume_regenerated() -> Array[int]:
	var regenerated := _regenerated
	_regenerated = []
	return regenerated


## Die Orte der Anker, die seit dem letzten Aufruf zersprungen sind; danach leer.
func consume_destroyed() -> Array[Vector2]:
	var destroyed := _destroyed
	_destroyed = []
	return destroyed


## Ist der Zauber seit dem letzten Aufruf fertig geworden? Nur einmal wahr.
func consume_cast_completed() -> bool:
	var completed := _cast_completed
	_cast_completed = false
	return completed


## Ist der Zauber seit dem letzten Aufruf abgebrochen? Nur einmal wahr.
func consume_cast_interrupted() -> bool:
	var interrupted := _cast_interrupted
	_cast_interrupted = false
	return interrupted


## Ein Schritt. Gibt den Schaden an der Figur zurück (Seelenblitze, tödlicher Zauber).
func advance(delta_ms: float, player: CircleHitbox, arena_size: Vector2) -> float:
	_ms_in_state += delta_ms
	var damage := 0.0
	if _state == State.CHANNELING:
		_heal_untouched_anchors(delta_ms)
	damage += _advance_bolts(delta_ms, player, arena_size)
	if _state == State.CHANNELING and _cast.advance(delta_ms, true):
		damage += AreaCast.LETHAL_DAMAGE
		_cast_completed = true
		_cast = AreaCast.create(_cast_config())
	if _ms_in_state >= _get_duration_ms(_state):
		_enter(_get_next_state(_state))
	return damage


func _heal_untouched_anchors(delta_ms: float) -> void:
	var regen_delay_ms := _config.anchor_regen_delay_s * 1000.0
	for anchor in _anchors:
		if anchor.is_destroyed:
			continue
		anchor.ms_since_hit += delta_ms
		if anchor.ms_since_hit >= regen_delay_ms and anchor.hp < anchor.max_hp:
			anchor.hp = anchor.max_hp
			_regenerated.append(anchor.id)


## Lebende Anker schießen nur während des Zaubers; Blitze in der Luft fliegen immer weiter.
func _advance_bolts(delta_ms: float, player: CircleHitbox, arena_size: Vector2) -> float:
	var damage := 0.0
	for anchor in _anchors:
		var can_shoot := not anchor.is_destroyed and _state == State.CHANNELING
		var tick := anchor.bolts.advance(
			delta_ms, anchor.position, player, arena_size, 1.0, 0.0, can_shoot, true
		)
		damage += tick.damage_to_player
	return damage


func _exhaust_if_all_destroyed() -> void:
	for anchor in _anchors:
		if not anchor.is_destroyed:
			return
	_cast.interrupt()
	_cast_interrupted = true
	_enter(State.EXHAUSTED)


func _enter(next_state: State) -> void:
	_state = next_state
	_ms_in_state = 0.0
	match next_state:
		State.TELEPORT_IN:
			_has_arrived = true
		State.CHANNELING:
			_spawn_anchors()
			_cast = AreaCast.create(_cast_config())


## Die Anker gleichmäßig auf dem Kreis um die Mitte, ab dem gewürfelten Startwinkel.
func _spawn_anchors() -> void:
	var count := _config.anchor_count[_harvest_index]
	for index in count:
		var angle := _start_angle_rad + TAU * index / count
		var anchor_position := (
			_center + Vector2(cos(angle), sin(angle)) * _config.anchor_ring_radius
		)
		_anchors.append(SoulAnchor.create(_ids.take(), anchor_position, _anchor_hp, _bolt_config))


func _cast_config() -> AreaCastConfig:
	var cast_config := AreaCastConfig.new()
	cast_config.cast_duration_ms = _config.cast_s[_harvest_index] * 1000.0
	return cast_config


## Wie lange ein Zustand dauert; der Zauber endet nicht von selbst, sondern mit dem letzten Anker.
func _get_duration_ms(state: State) -> float:
	var duration_s := INF
	match state:
		State.TELEPORT_OUT:
			duration_s = _config.teleport_out_s
		State.MARKER:
			duration_s = _config.teleport_marker_s
		State.TELEPORT_IN:
			duration_s = _config.teleport_in_s
		State.EXHAUSTED:
			duration_s = _config.exhausted_s
	return duration_s * 1000.0


func _get_next_state(state: State) -> State:
	var next_state := State.DONE
	match state:
		State.TELEPORT_OUT:
			next_state = State.MARKER
		State.MARKER:
			next_state = State.TELEPORT_IN
		State.TELEPORT_IN:
			next_state = State.CHANNELING
		State.CHANNELING:
			next_state = State.CHANNELING
	return next_state
