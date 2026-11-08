class_name RotatingBeamsAbility
extends RefCounted
## Das Strahlenkreuz als Fähigkeit des Warlock (PRD Warlock-Mechaniken, Abschnitt 4): Der Boss
## blendet aus (`TELEPORT_OUT`), in der Mitte glüht ein Kreis (`MARKER`), der Boss erscheint dort
## (`TELEPORT_IN`), dünne Linien zeigen Startrichtungen und Drehrichtung (`TELEGRAPH`), dann drehen
## sich die Strahlen (`ACTIVE`) und verblassen (`FADE_OUT`). Ein Strahl ist ein gedrehtes Rechteck
## vom Boss nach außen; er trifft die Figur nur in `ACTIVE`, außerhalb des inneren Schutzradius und
## höchstens alle `hit_cooldown_sec`. Die Klasse entscheidet (Takt, Winkel, Treffer, Sichtbarkeit
## des Boss); die Szene zeigt sie. Zustand eines Echtzeit-Laufs: Er gehört nie in den Spielstand.
##
## Winkel im Bogenmaß wie überall in der Arena: 0 zeigt nach rechts, positiv dreht im Uhrzeigersinn
## (die y-Achse zeigt nach unten).

## Wo die Fähigkeit steht.
enum State {
	## Wartet auf den nächsten Zauber.
	IDLE,
	## Der Boss blendet am alten Ort aus (nicht treffbar).
	TELEPORT_OUT,
	## Der Bodenkreis glüht in der Mitte, der Boss ist unsichtbar (nicht treffbar).
	MARKER,
	## Der Boss erscheint in der Mitte und zaubert.
	TELEPORT_IN,
	## Dünne Linien zeigen Startrichtungen und Drehrichtung; kein Schaden.
	TELEGRAPH,
	## Die Strahlen drehen sich und treffen.
	ACTIVE,
	## Die Strahlen verblassen; kein Schaden.
	FADE_OUT,
}

var _config: WarlockRotatingBeamsConfig
var _state: State = State.IDLE
var _ms_until_next_cast: float
var _ms_in_state: float = 0.0
var _telegraph_ms: float = 0.0
var _start_angle_rad: float = 0.0
var _rotation_direction: float = 1.0
var _direction_change_s: float = INF
var _rotation_speed_multiplier: float = 1.0
var _hit_cooldown_remaining_ms: float = 0.0
var _is_cast_requested: bool = false
var _has_arrived: bool = false


## Die Fähigkeit mit ihrer vollen Abklingzeit vor dem ersten Zauber.
static func create(config: WarlockRotatingBeamsConfig) -> RotatingBeamsAbility:
	var ability := RotatingBeamsAbility.new()
	ability._config = config
	ability._ms_until_next_cast = config.cooldown_s * 1000.0
	return ability


func get_state() -> State:
	return _state


## Läuft die Mechanik, vom Ausblenden bis zum Verblassen? Dann startet keine andere Fähigkeit, und
## der Boss bewegt sich nicht.
func is_active() -> bool:
	return _state != State.IDLE


## Wie lange es bis zum nächsten Zauber dauert, in Millisekunden.
func get_ms_until_next_cast() -> float:
	return _ms_until_next_cast


## Wie weit der laufende Abschnitt ist (0 bis 1); ohne Abschnitt (wartend) 0.
func get_state_progress() -> float:
	var duration_ms := _get_duration_ms(_state)
	if duration_ms <= 0.0:
		return 0.0
	return clampf(_ms_in_state / duration_ms, 0.0, 1.0)


## Der Startwinkel des ersten Strahls.
func get_start_angle() -> float:
	return _start_angle_rad


## Wann die Drehrichtung wechselt, in Sekunden nach Beginn der Drehung (`INF` = nie).
func get_direction_change_s() -> float:
	return _direction_change_s


## Die Drehrichtung zu Beginn: +1 im Uhrzeigersinn, -1 dagegen.
func get_rotation_direction() -> float:
	return _rotation_direction


## Ist der Boss treffbar? Beim Ausblenden und solange der Bodenkreis allein glüht nicht.
func is_boss_targetable() -> bool:
	return _state != State.TELEPORT_OUT and _state != State.MARKER


## Die Deckkraft des Boss: ausblenden, unsichtbar, einblenden, dann voll.
func get_boss_opacity() -> float:
	match _state:
		State.TELEPORT_OUT:
			return 1.0 - get_state_progress()
		State.MARKER:
			return 0.0
		State.TELEPORT_IN:
			return get_state_progress()
		_:
			return 1.0


## Mit welchem Faktor trifft Schaden den Boss jetzt (`boss_damage_taken_multiplier`, solange er in
## der Mitte steht und treffbar ist; sonst 1)?
func get_damage_taken_multiplier() -> float:
	if _state >= State.TELEPORT_IN:
		return _config.boss_damage_taken_multiplier
	return 1.0


## Soll der Zauber des Boss im Freisetzungsbild gehalten werden (von der Ankunft bis das
## Verblassen vorbei ist)?
func is_holding_the_cast() -> bool:
	return _state >= State.TELEPORT_IN


## Die Winkel aller Strahlen jetzt: der Startwinkel plus die Drehung, gleichmäßig verteilt.
func get_beam_angles() -> Array[float]:
	var angles: Array[float] = []
	var rotation_rad := _get_rotation_rad()
	for beam_index in _config.beam_count:
		angles.append(_start_angle_rad + rotation_rad + TAU * beam_index / _config.beam_count)
	return angles


## Die Rechtecke der Strahlen jetzt, vom inneren Schutzradius bis über den Rand der Arena (halbe
## Diagonale plus Puffer). Kollision und Debug-Overlay benutzen dieselben Formen.
func get_beam_boxes(origin: Vector2, arena_size: Vector2) -> Array[ObbShape]:
	var boxes: Array[ObbShape] = []
	var half_length := (get_beam_length(arena_size) - _config.inner_safe_radius_px) / 2.0
	for angle in get_beam_angles():
		var direction := Vector2(cos(angle), sin(angle))
		var box_center := origin + direction * (_config.inner_safe_radius_px + half_length)
		# Die lange Achse des Rechtecks (lokal y) zeigt in Richtung des Strahls.
		boxes.append(
			ObbShape.create(box_center, angle - PI / 2.0, _config.beam_width_px / 2.0, half_length)
		)
	return boxes


## Der innere Schutzradius um den Boss: Dort machen die Strahlen keinen Schaden.
func get_inner_safe_radius() -> float:
	return _config.inner_safe_radius_px


## Die Länge eines Strahls vom Boss aus: halbe Diagonale der Arena plus Puffer.
func get_beam_length(arena_size: Vector2) -> float:
	return arena_size.length() / 2.0 + _config.beam_length_buffer_px


## Wünscht einen Zauber im nächsten Schritt, unabhängig von Abklingzeit und Phase (Debug-Taste); ein
## schon laufender Zauber bleibt, und gesperrter Start gilt weiter.
func request_cast() -> void:
	_is_cast_requested = true


## Ist der Boss seit dem letzten Aufruf in der Mitte angekommen (er springt dorthin)? Danach falsch.
func consume_arrival() -> bool:
	var has_arrived := _has_arrived
	_has_arrived = false
	return has_arrived


## Ein Schritt. `boss_position` ist die Mitte des Boss in diesem Frame (dort stehen die Strahlen),
## `cooldown_multiplier` und `telegraph_multiplier` sind die Faktoren der Wut (1 ohne), `can_start`
## sagt, ob eine Fähigkeit starten darf, und `is_available`, ob die Phase das Strahlenkreuz
## freigibt. Gibt den Schaden an der Figur und zurück, ob der Boss in diesem Schritt zu zaubern
## beginnt (bei der Ankunft in der Mitte).
func advance(
	delta_ms: float,
	boss_position: Vector2,
	player: CircleHitbox,
	arena_size: Vector2,
	cooldown_multiplier: float,
	telegraph_multiplier: float,
	can_start: bool,
	is_available: bool,
	rng: RandomNumberGenerator,
	rotation_speed_multiplier: float = 1.0
) -> WarlockAbilityTick:
	_hit_cooldown_remaining_ms = maxf(0.0, _hit_cooldown_remaining_ms - delta_ms)
	var did_cast := false
	var damage := 0.0
	if _state == State.IDLE:
		_wait(
			delta_ms,
			cooldown_multiplier,
			telegraph_multiplier,
			can_start,
			is_available,
			rng,
			rotation_speed_multiplier
		)
	else:
		did_cast = _advance_sequence(delta_ms)
		if _state == State.ACTIVE:
			damage = _hit_player(boss_position, player, arena_size)
	_is_cast_requested = false
	return WarlockAbilityTick.create(damage, did_cast)


## Wartet: Die Uhr läuft nur, solange die Phase das Strahlenkreuz freigibt. Ist der Zauber fällig
## (oder gewünscht) und der Start erlaubt, beginnt das Ausblenden; Startwinkel und Drehrichtung
## werden dabei gewürfelt.
func _wait(
	delta_ms: float,
	cooldown_multiplier: float,
	telegraph_multiplier: float,
	can_start: bool,
	is_available: bool,
	rng: RandomNumberGenerator,
	rotation_speed_multiplier: float
) -> void:
	if is_available:
		_ms_until_next_cast = maxf(0.0, _ms_until_next_cast - delta_ms)
	var is_due := is_available and _ms_until_next_cast <= 0.0
	if not can_start or not (is_due or _is_cast_requested):
		return

	_start_angle_rad = rng.randf() * TAU if _config.randomize_start_angle else 0.0
	_rotation_direction = (1.0 if rng.randf() < 0.5 else -1.0) if _config.random_direction else 1.0
	_rotation_speed_multiplier = rotation_speed_multiplier
	_direction_change_s = INF
	if _config.change_direction:
		_direction_change_s = (
			_config.direction_change_min_sec
			+ rng.randf() * (_config.direction_change_max_sec - _config.direction_change_min_sec)
		)
	_telegraph_ms = _config.telegraph_sec * 1000.0 * telegraph_multiplier
	_ms_until_next_cast = _config.cooldown_s * 1000.0 * cooldown_multiplier
	_hit_cooldown_remaining_ms = 0.0
	_enter(State.TELEPORT_OUT)


## Die Abschnitte nacheinander: Ist die Zeit eines Abschnitts um, beginnt der nächste (die Zeit, die
## darüber hinausgeht, verfällt nicht, sondern zählt im nächsten mit). Gibt zurück, ob der Boss in
## diesem Schritt in der Mitte ankommt (und zu zaubern beginnt).
func _advance_sequence(delta_ms: float) -> bool:
	_ms_in_state += delta_ms
	var did_arrive := false
	while _state != State.IDLE and _ms_in_state >= _get_duration_ms(_state):
		var overflow_ms := _ms_in_state - _get_duration_ms(_state)
		var next_state := _get_next_state(_state)
		_enter(next_state)
		_ms_in_state = overflow_ms
		if next_state == State.TELEPORT_IN:
			did_arrive = true
			_has_arrived = true
	return did_arrive


func _enter(next_state: State) -> void:
	_state = next_state
	_ms_in_state = 0.0


func _get_next_state(state: State) -> State:
	var next_state := State.IDLE
	match state:
		State.TELEPORT_OUT:
			next_state = State.MARKER
		State.MARKER:
			next_state = State.TELEPORT_IN
		State.TELEPORT_IN:
			next_state = State.TELEGRAPH
		State.TELEGRAPH:
			next_state = State.ACTIVE
		State.ACTIVE:
			next_state = State.FADE_OUT
		State.FADE_OUT:
			next_state = State.IDLE
		_:
			assert(false, "Kein Folgezustand für %d" % state)
	return next_state


## Die Dauer eines Abschnitts in Millisekunden (0 für das Warten).
func _get_duration_ms(state: State) -> float:
	var duration_s := 0.0
	match state:
		State.TELEPORT_OUT:
			duration_s = _config.teleport_out_sec
		State.MARKER:
			duration_s = _config.teleport_marker_sec
		State.TELEPORT_IN:
			duration_s = _config.teleport_in_sec
		State.ACTIVE:
			duration_s = _config.active_sec
		State.FADE_OUT:
			duration_s = _config.fade_out_sec
		State.TELEGRAPH:
			return _telegraph_ms
		_:
			duration_s = 0.0
	return duration_s * 1000.0


## Wie weit die Strahlen sich seit dem Start gedreht haben (Bogenmaß, mit Vorzeichen der
## Drehrichtung): Das Tempo wächst gleichmäßig von `rotation_deg_per_sec` auf
## `rotation_deg_per_sec_max`, die Drehung ist sein Integral. In der Vorwarnung stehen die Strahlen
## still, nach `ACTIVE` bleiben sie stehen.
func _get_rotation_rad() -> float:
	var elapsed_s := 0.0
	if _state == State.ACTIVE:
		elapsed_s = _ms_in_state / 1000.0
	elif _state == State.FADE_OUT:
		elapsed_s = _config.active_sec
	var growth_per_s := (
		(_config.rotation_deg_per_sec_max - _config.rotation_deg_per_sec) / _config.active_sec
	)
	var turned_deg := _get_turned_deg(elapsed_s, growth_per_s)
	if elapsed_s > _direction_change_s:
		# Nach dem Wechsel läuft das Tempo weiter wie bisher, nur die Drehung geht zurück.
		var turned_at_change := _get_turned_deg(_direction_change_s, growth_per_s)
		turned_deg = 2.0 * turned_at_change - turned_deg
	return deg_to_rad(turned_deg) * _rotation_direction


## Wie viele Grad die Strahlen nach dieser Zeit ohne Richtungswechsel gedreht wären.
func _get_turned_deg(elapsed_s: float, growth_per_s: float) -> float:
	var base_deg := (
		_config.rotation_deg_per_sec * elapsed_s + 0.5 * growth_per_s * elapsed_s * elapsed_s
	)
	return base_deg * _rotation_speed_multiplier


## Trifft einer der Strahlen die Figur und ist kein Schutz mehr nach dem letzten Treffer da? Mehrere
## Strahlen zugleich zählen als ein Treffer.
func _hit_player(boss_position: Vector2, player: CircleHitbox, arena_size: Vector2) -> float:
	if _hit_cooldown_remaining_ms > 0.0:
		return 0.0
	for box in get_beam_boxes(boss_position, arena_size):
		if ObbCollision.circle_intersects_obb(player, box):
			_hit_cooldown_remaining_ms = _config.hit_cooldown_sec * 1000.0
			return _config.damage_per_hit
	return 0.0
