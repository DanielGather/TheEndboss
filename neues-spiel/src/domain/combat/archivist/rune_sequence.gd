class_name RuneSequence
extends RefCounted
## Eine Runenfolge (PRD Boss4_Archivar, Abschnitt 5.3): Felder leuchten der Reihe nach, dann
## explodiert bei jeder Welle alles außer dem nächsten Feld der Folge (rückwärts: von hinten). Ein
## Feld ist seine Nummer im Raster, zeilenweise ab links oben. Reine Entscheidung mit Zeit und
## Zufall als Parametern.

enum Step { ANNOUNCE, SHOW, GATHER, WAVES, BURN, DONE }

var _phase: ArchivistRunePhaseConfig
var _config: ArchivistRuneSequenceConfig
var _grid: Rect2
var _field_size: float
## Die Felder in der Reihenfolge, in der sie leuchten.
var _shown: Array[int] = []
var _is_reversed: bool = false
var _elapsed_ms: float = 0.0
var _waves_done: int = 0
## Die sicheren Felder der Wellen seit dem letzten Abholen.
var _new_waves: Array[int] = []


## Eine neue Folge. Felder, unter denen Boden fehlt, kommen nicht hinein; `null`, wenn zu wenige
## heil sind, um zwei Schritte zu gehen.
static func create(
	phase: ArchivistRunePhaseConfig,
	config: ArchivistRuneSequenceConfig,
	arena_floor: ArenaFloor,
	rng: RandomNumberGenerator
) -> RuneSequence:
	var runes := RuneSequence.new()
	runes._phase = phase
	runes._config = config
	runes._field_size = config.field_tiles * arena_floor.cell_size
	runes._grid = Rect2(
		arena_floor.origin + Vector2(phase.origin_tile) * arena_floor.cell_size,
		Vector2.ONE * runes._field_size * phase.grid_size
	)
	runes._is_reversed = rng.randf() < phase.reverse_chance
	var intact := runes._find_intact_fields(arena_floor)
	var missing := maxi(0, config.min_intact_fields - intact.size())
	var length := maxi(mini(config.min_length, phase.length), phase.length - missing)
	runes._shown = runes._choose_fields(intact, length, arena_floor, rng)
	return runes if runes._shown.size() > 1 else null


## Lässt Zeit vergehen. `true`, wenn eine Welle die Figur trifft: Ihre Mitte liegt nicht auf dem
## sicheren Feld.
func advance(delta_ms: float, player_center: Vector2) -> bool:
	_elapsed_ms += delta_ms
	var is_hit := false
	while _waves_done < _shown.size() and _elapsed_ms >= _get_wave_ms(_waves_done):
		var safe_field := get_safe_field(_waves_done)
		_new_waves.append(safe_field)
		_waves_done += 1
		if not is_on_field(player_center, safe_field):
			is_hit = true
	return is_hit


func get_step() -> Step:
	if _elapsed_ms < _get_show_ms():
		return Step.ANNOUNCE
	if _elapsed_ms < _get_gather_ms():
		return Step.SHOW
	if _elapsed_ms < _get_wave_ms(0):
		return Step.GATHER
	if _waves_done < _shown.size():
		return Step.WAVES
	if _elapsed_ms < _get_wave_ms(_shown.size() - 1) + _config.burn_s * 1000.0:
		return Step.BURN
	return Step.DONE


func is_done() -> bool:
	return get_step() == Step.DONE


func is_reversed() -> bool:
	return _is_reversed


## Die Felder in der Reihenfolge, in der sie leuchten.
func get_shown_fields() -> Array[int]:
	return _shown.duplicate()


## Das Feld, das gerade leuchtet; -1 = keines.
func get_lit_field() -> int:
	if get_step() != Step.SHOW:
		return -1
	var light_ms := _phase.light_s * 1000.0
	return _shown[mini(floori((_elapsed_ms - _get_show_ms()) / light_ms), _shown.size() - 1)]


## Das sichere Feld einer Welle (0 = die erste).
func get_safe_field(wave: int) -> int:
	return _shown[_shown.size() - 1 - wave] if _is_reversed else _shown[wave]


## Das Feld, auf dem sich der Ring zusammenzieht; -1 = keines.
func get_ring_field() -> int:
	return get_safe_field(_waves_done) if get_ring_progress() > 0.0 else -1


## Wie weit der Ring zusammengezogen ist (0 = kein Ring, 1 = die Welle kommt).
func get_ring_progress() -> float:
	if _waves_done >= _shown.size():
		return 0.0
	var remaining_ms := _get_wave_ms(_waves_done) - _elapsed_ms
	return clampf(1.0 - remaining_ms / (_config.ring_s * 1000.0), 0.0, 1.0)


## Die sicheren Felder der Wellen seit dem letzten Aufruf.
func consume_waves() -> Array[int]:
	var waves := _new_waves
	_new_waves = []
	return waves


func get_field_count() -> int:
	return _phase.grid_size * _phase.grid_size


## Das ganze Raster in Arena-Einheiten.
func get_grid() -> Rect2:
	return _grid


func get_field_rect(field: int) -> Rect2:
	var cell := _get_cell(field)
	return Rect2(_grid.position + Vector2(cell) * _field_size, Vector2.ONE * _field_size)


func is_on_field(point: Vector2, field: int) -> bool:
	return get_field_rect(field).has_point(point)


func _find_intact_fields(arena_floor: ArenaFloor) -> Array[int]:
	var intact: Array[int] = []
	for field in get_field_count():
		var first := _phase.origin_tile + _get_cell(field) * _config.field_tiles
		var is_intact := true
		for tile in _config.field_tiles * _config.field_tiles:
			var offset := Vector2i(
				tile % _config.field_tiles, floori(float(tile) / _config.field_tiles)
			)
			if arena_floor.get_cell(first + offset) != ArenaFloor.CellKind.FLOOR:
				is_intact = false
		if is_intact:
			intact.append(field)
	return intact


## Ein zufälliger Weg über heile Felder: jeder Schritt höchstens `max_step_fields` weit, nie auf der
## Stelle. Beginnt auf einem Feld mit Nachbarn; ohne eines ist der Weg leer.
func _choose_fields(
	intact: Array[int], length: int, arena_floor: ArenaFloor, rng: RandomNumberGenerator
) -> Array[int]:
	var reachable: Dictionary[int, Array] = {}
	for field in intact:
		reachable[field] = _get_reachable(field, intact, arena_floor)
	var path: Array[int] = []
	var candidates: Array[int] = []
	candidates.assign(
		intact.filter(func(field: int) -> bool: return not reachable[field].is_empty())
	)
	while path.size() < length and not candidates.is_empty():
		path.append(candidates[rng.randi_range(0, candidates.size() - 1)])
		candidates.assign(reachable[path[-1]])
	return path


func _get_reachable(from: int, intact: Array[int], arena_floor: ArenaFloor) -> Array[int]:
	var reachable: Array[int] = []
	for field in intact:
		var offset := (_get_cell(field) - _get_cell(from)).abs()
		if field == from or maxi(offset.x, offset.y) > _phase.max_step_fields:
			continue
		if _is_way_clear(from, field, arena_floor):
			reachable.append(field)
	return reachable


## Ist der gerade Weg zwischen den Mitten zweier Felder heil? Ein Umweg um den Abgrund dauerte
## länger als der Abstand der Wellen.
func _is_way_clear(from: int, to: int, arena_floor: ArenaFloor) -> bool:
	var start := get_field_rect(from).get_center()
	var end := get_field_rect(to).get_center()
	var side := (end - start).normalized().orthogonal() * _config.walk_clearance
	var steps := ceili(start.distance_to(end) / _config.walk_clearance)
	for step in steps + 1:
		var point := start.lerp(end, float(step) / steps)
		for offset: Vector2 in [Vector2.ZERO, side, -side]:
			if not arena_floor.is_walkable_at(point + offset):
				return false
	return true


func _get_cell(field: int) -> Vector2i:
	return Vector2i(field % _phase.grid_size, floori(float(field) / _phase.grid_size))


func _get_show_ms() -> float:
	return _config.announce_s * 1000.0


func _get_gather_ms() -> float:
	return _get_show_ms() + _shown.size() * _phase.light_s * 1000.0


func _get_wave_ms(wave: int) -> float:
	return _get_gather_ms() + (_config.gather_s + wave * _phase.wave_gap_s) * 1000.0
