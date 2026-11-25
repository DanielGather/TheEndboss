class_name SealOrder
extends RefCounted
## Die Siegel der Zwischenphase 1 (PRD Boss4_Archivar, Abschnitt 5.7): Sie leuchten einmal in ihrer
## Reihenfolge, danach müssen sie in ihr gebrochen werden. Es zählen Treffer, nicht Schaden. Ein
## Treffer auf ein falsches macht alle wieder ganz. Reine Entscheidung; das Zeitlimit führt die
## Phase.

enum Step { ANNOUNCE, SHOW, BREAK, DONE }

## Was ein Treffer bewirkt hat.
enum HitResult {
	## Zählt nicht (noch nicht dran, schon gebrochen, kurz nach einem Rückschlag).
	IGNORED,
	## Zählt.
	HIT,
	## Das Siegel ist gebrochen.
	BROKEN,
	## Falsches Siegel: Alle sind wieder ganz.
	BACKLASH,
}

var _config: ArchivistSealsConfig
var _centers: Array[Vector2] = []
## Die Nummern der Siegel in ihrer Reihenfolge.
var _order: Array[int] = []
var _elapsed_ms: float = 0.0
var _broken_count: int = 0
## Treffer am nächsten Siegel.
var _hits: int = 0
var _pause_remaining_ms: float = 0.0


## `centers` sind die Mitten der Siegel in Arena-Einheiten.
static func create(
	config: ArchivistSealsConfig, centers: Array[Vector2], rng: RandomNumberGenerator
) -> SealOrder:
	var seals := SealOrder.new()
	seals._config = config
	seals._centers = centers.duplicate()
	for seal in centers.size():
		seals._order.insert(rng.randi_range(0, seal), seal)
	return seals


func advance(delta_ms: float) -> void:
	_elapsed_ms += delta_ms
	_pause_remaining_ms = maxf(0.0, _pause_remaining_ms - delta_ms)


## Ein Feuerball hat dieses Siegel getroffen.
func register_hit(seal: int) -> HitResult:
	if get_step() != Step.BREAK or _pause_remaining_ms > 0.0 or is_broken(seal):
		return HitResult.IGNORED
	if seal != get_next_seal():
		_broken_count = 0
		_hits = 0
		_pause_remaining_ms = _config.backlash_pause_s * 1000.0
		return HitResult.BACKLASH
	_hits += 1
	if _hits < _config.hits:
		return HitResult.HIT
	_hits = 0
	_broken_count += 1
	return HitResult.BROKEN


func get_step() -> Step:
	if is_done():
		return Step.DONE
	if _elapsed_ms < _config.announce_s * 1000.0:
		return Step.ANNOUNCE
	if _elapsed_ms < _config.announce_s * 1000.0 + _order.size() * _config.order_step_s * 1000.0:
		return Step.SHOW
	return Step.BREAK


func is_done() -> bool:
	return _broken_count >= _order.size()


## Das Siegel, das beim Zeigen gerade leuchtet; -1 = keines.
func get_lit_seal() -> int:
	if get_step() != Step.SHOW:
		return -1
	var shown_ms := _elapsed_ms - _config.announce_s * 1000.0
	return _order[mini(floori(shown_ms / (_config.order_step_s * 1000.0)), _order.size() - 1)]


## Das Siegel, das als nächstes brechen muss; -1 = keines mehr.
func get_next_seal() -> int:
	return -1 if is_done() else _order[_broken_count]


## Der Platz des Siegels in der Reihenfolge (1 = das erste).
func get_number(seal: int) -> int:
	return _order.find(seal) + 1


func is_broken(seal: int) -> bool:
	return _order.find(seal) < _broken_count


## Treffer am nächsten Siegel.
func get_hits() -> int:
	return _hits


func get_count() -> int:
	return _order.size()


func get_center(seal: int) -> Vector2:
	return _centers[seal]


## Die Siegel, die gerade getroffen werden können (Nummer der ersten: `first_target_id`).
func get_targets(first_target_id: int) -> Array[CombatTarget]:
	var targets: Array[CombatTarget] = []
	if get_step() != Step.BREAK:
		return targets
	for seal in _centers.size():
		if is_broken(seal):
			continue
		var hitbox := CircleHitbox.create(_centers[seal], _config.hit_radius)
		targets.append(CombatTarget.create(first_target_id + seal, hitbox, CombatTarget.Kind.SEAL))
	return targets
