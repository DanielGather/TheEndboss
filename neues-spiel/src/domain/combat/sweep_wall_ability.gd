class_name SweepWallAbility
extends RefCounted
## Die Feuerwand als Fähigkeit des Warlock (PRD Warlock-Mechaniken, Abschnitt 3): Der Boss zaubert,
## am Rand einer zufällig gewählten Seite warnt ein Streifen (`TELEGRAPH`), dann fährt eine Wand
## über die volle Höhe einmal quer durch die Arena (`SWEEPING`) und verschwindet hinter der
## gegenüberliegenden Seite. Sie trifft die Figur höchstens einmal. Die Klasse entscheidet (Seite,
## Takt, Fahrt, Treffer); die Szene zeigt die Wand. Zustand eines Echtzeit-Laufs: Er gehört nie in
## den Spielstand.
##
## Treffer: Geprüft wird die *aktuelle* Position der Figur gegen den überstrichenen Bereich des
## Schritts (vom alten bis zum neuen Ort der Wand), damit eine schnelle Wand die Figur nicht
## überspringt. Der Weg der Figur zählt nicht: Ein Blink durch die Wand setzt die Figur sofort auf
## die andere Seite und löst keinen Treffer aus.

## Wo die Fähigkeit steht.
enum State {
	## Wartet auf den nächsten Zauber.
	IDLE,
	## Vorwarnung am Startrand; kein Schaden.
	TELEGRAPH,
	## Die Wand fährt.
	SWEEPING,
	## Pause zwischen der ersten und der zweiten Wand der Wut (die Mechanik läuft noch).
	GAP,
}

## Von welcher Seite die Wand kommt.
enum Origin {
	LEFT,
	RIGHT,
}

var _config: WarlockSweepWallConfig
var _state: State = State.IDLE
var _origin: Origin = Origin.LEFT
var _ms_until_next_cast: float
var _ms_in_state: float = 0.0
var _telegraph_ms: float = 0.0
var _center_x: float = 0.0
var _swept_box: ObbShape = null
var _has_hit_player: bool = false
var _is_cast_requested: bool = false
var _is_second_wall_pending: bool = false
var _telegraph_multiplier: float = 1.0
var _has_sweep_started: bool = false


## Die Fähigkeit mit ihrer vollen Abklingzeit vor dem ersten Zauber, oder bereit, wenn die Config es
## so will (`starts_ready`: Die erste Wand kommt, sobald die Phase sie freigibt).
static func create(config: WarlockSweepWallConfig) -> SweepWallAbility:
	var ability := SweepWallAbility.new()
	ability._config = config
	ability._ms_until_next_cast = 0.0 if config.starts_ready else config.cooldown_s * 1000.0
	return ability


## Die Seite, von der die Wand kommt: ein Wurf, kleiner als die Hälfte heißt links.
static func pick_origin(rng: RandomNumberGenerator) -> Origin:
	return Origin.LEFT if rng.randf() < 0.5 else Origin.RIGHT


func get_state() -> State:
	return _state


func get_origin() -> Origin:
	return _origin


## Läuft die Vorwarnung oder die Fahrt? Dann startet keine andere Fähigkeit.
func is_active() -> bool:
	return _state != State.IDLE


## Wie lange es bis zum nächsten Zauber dauert, in Millisekunden.
func get_ms_until_next_cast() -> float:
	return _ms_until_next_cast


## Wie weit die Vorwarnung ist (0 bis 1), sonst 0.
func get_telegraph_progress() -> float:
	if _state != State.TELEGRAPH or _telegraph_ms <= 0.0:
		return 0.0
	return clampf(_ms_in_state / _telegraph_ms, 0.0, 1.0)


## Die Mitte der Wand in x (nur während der Fahrt sinnvoll).
func get_center_x() -> float:
	return _center_x


## Die Wand jetzt als Rechteck über die volle Höhe (nur während der Fahrt), sonst `null`.
func get_wall_box(arena_size: Vector2) -> ObbShape:
	if _state != State.SWEEPING:
		return null
	return _build_box(
		_center_x - _config.width_px / 2.0, _center_x + _config.width_px / 2.0, arena_size
	)


## Der überstrichene Bereich des letzten Schritts (Debug-Overlay), sonst `null`.
func get_swept_box() -> ObbShape:
	return _swept_box


## Wünscht einen Zauber im nächsten Schritt, unabhängig von Abklingzeit und Phase (Debug-Taste); ein
## schon laufender Zauber bleibt, und gesperrter Start gilt weiter.
func request_cast() -> void:
	_is_cast_requested = true


## Hat die Fahrt seit dem letzten Aufruf begonnen (für das Kamerawackeln der Szene)? Danach falsch.
func consume_sweep_started() -> bool:
	var was_started := _has_sweep_started
	_has_sweep_started = false
	return was_started


## Ein Schritt. `cooldown_multiplier` und `telegraph_multiplier` sind die Faktoren der Wut (1 ohne),
## `can_start` sagt, ob eine Fähigkeit starten darf, und `is_available`, ob die Phase die Wand
## freigibt. `is_double` sagt, ob diese Wand von einer zweiten von der Gegenseite gefolgt wird (die
## Wut). Gibt den Schaden an der Figur und zurück, ob ein Zauber begann (der Boss zaubert dann).
func advance(
	delta_ms: float,
	player: CircleHitbox,
	arena_size: Vector2,
	cooldown_multiplier: float,
	telegraph_multiplier: float,
	can_start: bool,
	is_available: bool,
	rng: RandomNumberGenerator,
	is_double: bool = false
) -> WarlockAbilityTick:
	_swept_box = null
	var did_cast := false
	var damage := 0.0
	match _state:
		State.IDLE:
			did_cast = _advance_idle(
				delta_ms,
				cooldown_multiplier,
				telegraph_multiplier,
				can_start,
				is_available,
				rng,
				is_double
			)
		State.GAP:
			did_cast = _advance_gap(delta_ms)
		State.TELEGRAPH:
			_advance_telegraph(delta_ms, arena_size)
		State.SWEEPING:
			damage = _advance_sweep(delta_ms, player, arena_size)
	_is_cast_requested = false
	return WarlockAbilityTick.create(damage, did_cast)


## Wartet: Die Uhr läuft nur, solange die Phase die Wand freigibt. Ist der Zauber fällig (oder
## gewünscht) und der Start erlaubt, beginnt die Vorwarnung auf einer gewürfelten Seite.
func _advance_idle(
	delta_ms: float,
	cooldown_multiplier: float,
	telegraph_multiplier: float,
	can_start: bool,
	is_available: bool,
	rng: RandomNumberGenerator,
	is_double: bool
) -> bool:
	if is_available:
		_ms_until_next_cast = maxf(0.0, _ms_until_next_cast - delta_ms)
	var is_due := is_available and _ms_until_next_cast <= 0.0
	if not can_start or not (is_due or _is_cast_requested):
		return false

	_origin = pick_origin(rng)
	_state = State.TELEGRAPH
	_ms_in_state = 0.0
	_telegraph_multiplier = telegraph_multiplier
	_is_second_wall_pending = is_double
	_telegraph_ms = _config.telegraph_s * 1000.0 * telegraph_multiplier
	_ms_until_next_cast = _config.cooldown_s * 1000.0 * cooldown_multiplier
	_has_hit_player = false
	return true


## Die Pause nach der ersten Wand der Wut: Danach warnt der Gegenrand, und der Boss zaubert noch
## einmal. Gibt zurück, ob der Zauber in diesem Schritt begann.
func _advance_gap(delta_ms: float) -> bool:
	_ms_in_state += delta_ms
	if _ms_in_state < _config.second_wall_gap_s * 1000.0:
		return false
	_origin = Origin.RIGHT if _origin == Origin.LEFT else Origin.LEFT
	_state = State.TELEGRAPH
	_ms_in_state = 0.0
	_telegraph_ms = _config.telegraph_s * 1000.0 * _telegraph_multiplier
	_has_hit_player = false
	return true


## Die Vorwarnung läuft; danach erscheint die Wand außerhalb der Startseite und fährt im selben
## Schritt los.
func _advance_telegraph(delta_ms: float, arena_size: Vector2) -> void:
	_ms_in_state += delta_ms
	if _ms_in_state < _telegraph_ms:
		return
	_state = State.SWEEPING
	_center_x = (
		-_config.width_px / 2.0 if _origin == Origin.LEFT else arena_size.x + _config.width_px / 2.0
	)
	_has_sweep_started = true


## Die Wand fährt einen Schritt und prüft die Figur gegen den überstrichenen Bereich. Hinter der
## gegenüberliegenden Seite ist sie fertig.
func _advance_sweep(delta_ms: float, player: CircleHitbox, arena_size: Vector2) -> float:
	var half_width := _config.width_px / 2.0
	var previous_center_x := _center_x
	var direction := 1.0 if _origin == Origin.LEFT else -1.0
	_center_x += direction * _config.speed_px_per_sec * (delta_ms / 1000.0)

	_swept_box = _build_box(
		minf(previous_center_x, _center_x) - half_width,
		maxf(previous_center_x, _center_x) + half_width,
		arena_size
	)
	var damage := 0.0
	if not _has_hit_player and ObbCollision.circle_intersects_obb(player, _swept_box):
		_has_hit_player = true
		damage = _config.damage

	if _is_outside_on_far_origin(arena_size):
		_state = State.GAP if _is_second_wall_pending else State.IDLE
		_is_second_wall_pending = false
		_ms_in_state = 0.0
	return damage


func _is_outside_on_far_origin(arena_size: Vector2) -> bool:
	var half_width := _config.width_px / 2.0
	if _origin == Origin.LEFT:
		return _center_x - half_width > arena_size.x
	return _center_x + half_width < 0.0


## Ein Rechteck von `left_x` bis `right_x` über die volle Höhe der Arena (ohne Drehung: die lokale
## x-Achse ist die Breite, die lokale y-Achse die Höhe).
func _build_box(left_x: float, right_x: float, arena_size: Vector2) -> ObbShape:
	return ObbShape.create(
		Vector2((left_x + right_x) / 2.0, arena_size.y / 2.0),
		0.0,
		(right_x - left_x) / 2.0,
		arena_size.y / 2.0
	)
