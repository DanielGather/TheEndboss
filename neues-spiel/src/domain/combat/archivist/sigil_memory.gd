class_name SigilMemory
extends RefCounted
## Zeichen merken (PRD Boss4_Archivar, Abschnitt 5.4): Ein Zeichen ist kurz zu sehen, viel später
## wachsen Kristalle mit verschiedenen Zeichen, und der richtige muss zerbrechen. Es zählen Treffer,
## nicht Schaden. Reine Entscheidung mit Zeit und Zufall als Parametern.

enum Step { ANNOUNCE, SHOW, WAIT, CRYSTALS, DONE }

## Was ein Treffer bewirkt hat.
enum HitResult { IGNORED, HIT, SOLVED, WRONG }

## Wie oft die Plätze der Kristalle neu gewürfelt werden, bevor ihr Abstand sinkt.
const PLACE_ATTEMPTS: int = 20

var _config: ArchivistSigilConfig
var _sign: int
var _elapsed_ms: float = 0.0
var _has_crystals: bool = false
var _is_finished: bool = false
var _is_solved: bool = false
var _centers: Array[Vector2] = []
var _signs: Array[int] = []
var _hits: Array[int] = []


static func create(config: ArchivistSigilConfig, rng: RandomNumberGenerator) -> SigilMemory:
	var sigil := SigilMemory.new()
	sigil._config = config
	sigil._sign = rng.randi_range(0, config.sign_count - 1)
	return sigil


## Lässt Zeit vergehen; `places` sind die möglichen Plätze der Kristalle. `true`, wenn die Zeit für
## den richtigen Kristall verstrichen ist.
func advance(
	delta_ms: float, places: Array[Vector2], player_center: Vector2, rng: RandomNumberGenerator
) -> bool:
	if _is_finished:
		return false
	_elapsed_ms += delta_ms
	if not _has_crystals and _elapsed_ms >= get_window_start_ms():
		_grow_crystals(places, player_center, rng)
	if _elapsed_ms < get_window_end_ms():
		return false
	_is_finished = true
	return true


## Ein Feuerball hat diesen Kristall getroffen.
func register_hit(crystal: int) -> HitResult:
	if get_step() != Step.CRYSTALS:
		return HitResult.IGNORED
	_hits[crystal] += 1
	if _hits[crystal] < _config.hits:
		return HitResult.HIT
	_is_finished = true
	_is_solved = _signs[crystal] == _sign
	return HitResult.SOLVED if _is_solved else HitResult.WRONG


func get_step() -> Step:
	if _is_finished:
		return Step.DONE
	if _elapsed_ms < _config.announce_s * 1000.0:
		return Step.ANNOUNCE
	if _elapsed_ms < (_config.announce_s + _config.show_s) * 1000.0:
		return Step.SHOW
	return Step.CRYSTALS if _has_crystals else Step.WAIT


## Wann die Kristalle wachsen und wann die Zeit um ist (Millisekunden seit dem Beginn).
func get_window_start_ms() -> float:
	return (_config.announce_s + _config.show_s + _config.delay_s) * 1000.0


func get_window_end_ms() -> float:
	return get_window_start_ms() + _config.window_s * 1000.0


## Ist der richtige Kristall zerbrochen?
func is_solved() -> bool:
	return _is_solved


## Das gezeigte Zeichen (0 = das erste).
func get_sign() -> int:
	return _sign


func get_crystal_count() -> int:
	return _centers.size()


func get_crystal_center(crystal: int) -> Vector2:
	return _centers[crystal]


func get_crystal_sign(crystal: int) -> int:
	return _signs[crystal]


func get_hits(crystal: int) -> int:
	return _hits[crystal]


## Der richtige Kristall; -1 = noch keiner.
func get_right_crystal() -> int:
	return _signs.find(_sign)


## Zeit, seit die Kristalle wachsen, in Millisekunden.
func get_crystal_age_ms() -> float:
	return maxf(0.0, _elapsed_ms - get_window_start_ms())


## Anteil der Zeit, der noch bleibt (0 bis 1).
func get_window_share() -> float:
	return clampf((get_window_end_ms() - _elapsed_ms) / (_config.window_s * 1000.0), 0.0, 1.0)


## Die Kristalle als Ziele (Nummer des ersten: `first_target_id`).
func get_targets(first_target_id: int) -> Array[CombatTarget]:
	var targets: Array[CombatTarget] = []
	if get_step() != Step.CRYSTALS:
		return targets
	for crystal in _centers.size():
		var hitbox := CircleHitbox.create(_centers[crystal], _config.hit_radius)
		targets.append(
			CombatTarget.create(first_target_id + crystal, hitbox, CombatTarget.Kind.CRYSTAL)
		)
	return targets


func _grow_crystals(
	places: Array[Vector2], player_center: Vector2, rng: RandomNumberGenerator
) -> void:
	_has_crystals = true
	var distance_share := 1.0
	var attempt := 0
	while _centers.size() < mini(_config.crystal_count, places.size()):
		_centers = _choose_places(places, player_center, distance_share, rng)
		attempt += 1
		if attempt % PLACE_ATTEMPTS == 0:
			distance_share = distance_share / 2.0 if attempt < PLACE_ATTEMPTS * 4 else 0.0
	var other_signs: Array[int] = []
	for index in _config.sign_count:
		if index != _sign:
			other_signs.insert(rng.randi_range(0, other_signs.size()), index)
	_signs = other_signs.slice(0, maxi(0, _centers.size() - 1))
	_signs.insert(rng.randi_range(0, _signs.size()), _sign)
	_hits.resize(_centers.size())
	_hits.fill(0)


func _choose_places(
	places: Array[Vector2],
	player_center: Vector2,
	distance_share: float,
	rng: RandomNumberGenerator
) -> Array[Vector2]:
	var shuffled: Array[Vector2] = []
	for place in places:
		shuffled.insert(rng.randi_range(0, shuffled.size()), place)
	var chosen: Array[Vector2] = []
	for place in shuffled:
		if chosen.size() >= _config.crystal_count:
			break
		if place.distance_to(player_center) < _config.min_player_distance * distance_share:
			continue
		var is_free := true
		for other in chosen:
			if place.distance_to(other) < _config.min_crystal_distance * distance_share:
				is_free = false
		if is_free:
			chosen.append(place)
	return chosen
