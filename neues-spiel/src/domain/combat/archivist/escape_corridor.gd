class_name EscapeCorridor
extends RefCounted
## Der Flucht-Korridor (PRD Boss4_Archivar, Abschnitt 5.8): Der Ausschnitt läuft nach rechts, links
## folgt die Leere, der Archivar wirft seine Muster nacheinander. Reine Entscheidung mit Zeit und
## Zufall als Parametern; Schaden meldet er als Anzahl.

var _config: ArchivistCorridorConfig
var _tile_size: float
var _view_size: Vector2
var _elapsed_ms: float = 0.0
var _pattern: int = 0
## Zeit seit Beginn des Musters und die Zahl seiner Würfe.
var _pattern_ms: float = 0.0
var _throws: int = 0
## Oberste Kachel der letzten Lücke; -1 = noch keine.
var _gap_tile: int = -1
var _shots: Array[CorridorShot] = []
var _books: Array[CorridorBook] = []
var _void_ms: float = 0.0
var _new_hits: int = 0
var _new_void_ticks: int = 0
var _new_casts: int = 0


static func create(
	config: ArchivistCorridorConfig, tile_size: float, view_size: Vector2
) -> EscapeCorridor:
	var corridor := EscapeCorridor.new()
	corridor._config = config
	corridor._tile_size = tile_size
	corridor._view_size = view_size
	return corridor


func advance(delta_ms: float, player: CircleHitbox, rng: RandomNumberGenerator) -> void:
	_elapsed_ms += delta_ms
	_fly(delta_ms / 1000.0, player)
	_fall(delta_ms, player)
	_advance_pattern(delta_ms, player, rng)
	_touch_void(delta_ms, player.center)


## Der ganze Boden des Korridors.
func get_area() -> Rect2:
	return get_area_of(_config, _tile_size)


static func get_area_of(config: ArchivistCorridorConfig, tile_size: float) -> Rect2:
	return Rect2(Vector2(0.0, config.top_y), Vector2(config.size_tiles) * tile_size)


## Der sichtbare Ausschnitt; er bleibt am Ende des Korridors stehen.
func get_view() -> Rect2:
	var area := get_area()
	var x := minf(_config.scroll_speed * _elapsed_ms / 1000.0, area.end.x - _view_size.x)
	return Rect2(Vector2(x, area.get_center().y - _view_size.y / 2.0), _view_size)


## Wo sich die Figur bewegen darf.
func get_play_rect() -> Rect2:
	return get_area().intersection(get_view())


func get_start_position() -> Vector2:
	return Vector2(_config.start_x, get_area().get_center().y)


## Der Archivar schwebt am rechten Rand voraus.
func get_boss_position() -> Vector2:
	var sway := sin(TAU * _elapsed_ms / 1000.0 / _config.boss_sway_s) * _config.boss_sway
	var view := get_view()
	return Vector2(view.end.x - _config.boss_margin, view.get_center().y + sway)


## Die Leere am linken Bildrand.
func get_void_rect() -> Rect2:
	var play_rect := get_play_rect()
	return Rect2(play_rect.position, Vector2(_config.void_width, play_rect.size.y))


## Das laufende Muster (0 = das erste).
func get_pattern_index() -> int:
	return _pattern


func get_shots() -> Array[CorridorShot]:
	return _shots


func get_books() -> Array[CorridorBook]:
	return _books


## Treffer von Seiten, Runen und Büchern seit dem letzten Aufruf.
func consume_hits() -> int:
	var hits := _new_hits
	_new_hits = 0
	return hits


## Schadenstakte der Leere seit dem letzten Aufruf.
func consume_void_ticks() -> int:
	var ticks := _new_void_ticks
	_new_void_ticks = 0
	return ticks


## Wie oft der Archivar seit dem letzten Aufruf geworfen hat.
func consume_casts() -> int:
	var casts := _new_casts
	_new_casts = 0
	return casts


func _fly(delta_s: float, player: CircleHitbox) -> void:
	var kept: Array[CorridorShot] = []
	var bounds := get_play_rect().grow(_tile_size)
	for shot in _shots:
		shot.position += shot.velocity * delta_s
		if shot.position.distance_to(player.center) <= shot.radius + player.radius:
			_new_hits += 1
			continue
		if bounds.has_point(shot.position):
			kept.append(shot)
	_shots = kept


func _fall(delta_ms: float, player: CircleHitbox) -> void:
	var kept: Array[CorridorBook] = []
	for book in _books:
		book.remaining_ms -= delta_ms
		if book.remaining_ms > 0.0:
			kept.append(book)
		elif book.center.distance_to(player.center) <= book.radius + player.radius:
			_new_hits += 1
	_books = kept


func _advance_pattern(delta_ms: float, player: CircleHitbox, rng: RandomNumberGenerator) -> void:
	_pattern_ms += delta_ms
	while _pattern < _config.patterns.size():
		var pattern := _config.patterns[_pattern]
		var end_ms := pattern.duration_s * 1000.0
		while _throws * pattern.get_interval_s() * 1000.0 <= minf(_pattern_ms, end_ms - 1.0):
			_throw(pattern, player, rng)
			_throws += 1
		if _pattern_ms < end_ms:
			return
		_pattern_ms -= end_ms
		_pattern += 1
		_throws = 0


func _throw(pattern: CorridorPatternDef, player: CircleHitbox, rng: RandomNumberGenerator) -> void:
	match pattern.kind:
		CorridorPatternDef.Kind.SIDE_STORM:
			_throw_row(pattern, rng)
		CorridorPatternDef.Kind.RUNE_SPIRAL:
			_throw_rune(pattern)
		CorridorPatternDef.Kind.BOOK_AVALANCHE:
			_drop_book(pattern, player, rng)


## Eine Seite je Kachel außer in der Lücke, die höchstens ein Stück wandert.
func _throw_row(pattern: CorridorPatternDef, rng: RandomNumberGenerator) -> void:
	var last := _config.size_tiles.y - pattern.gap_tiles
	var lowest := 0
	var highest := last
	if _gap_tile >= 0:
		lowest = maxi(0, _gap_tile - pattern.max_gap_shift_tiles)
		highest = mini(last, _gap_tile + pattern.max_gap_shift_tiles)
	_gap_tile = rng.randi_range(lowest, highest)
	var play_rect := get_play_rect()
	for tile in _config.size_tiles.y:
		if tile >= _gap_tile and tile < _gap_tile + pattern.gap_tiles:
			continue
		var start := Vector2(play_rect.end.x, play_rect.position.y + (tile + 0.5) * _tile_size)
		var velocity := Vector2.LEFT * pattern.shot_speed
		_shots.append(CorridorShot.create(start, velocity, pattern.hit_radius, false))
	_new_casts += 1


## Ein Geschoss der Spirale; jede zweite Spirale dreht andersherum.
func _throw_rune(pattern: CorridorPatternDef) -> void:
	var index := _throws % pattern.spiral_projectiles
	var turn := float(index) / maxi(1, pattern.spiral_projectiles - 1) - 0.5
	if floori(float(_throws) / pattern.spiral_projectiles) % 2 == 1:
		turn = -turn
	var direction := Vector2.LEFT.rotated(deg_to_rad(pattern.spiral_spread_deg) * turn)
	var velocity := direction * pattern.shot_speed
	_shots.append(CorridorShot.create(get_boss_position(), velocity, pattern.hit_radius, true))
	if index == 0:
		_new_casts += 1


## Jedes zweite Buch fällt dorthin, wo die Figur sein wird, die anderen irgendwo vor die Leere.
func _drop_book(
	pattern: CorridorPatternDef, player: CircleHitbox, rng: RandomNumberGenerator
) -> void:
	var play_rect := get_play_rect()
	var drift := _config.scroll_speed * pattern.shadow_s
	var target := player.center + Vector2(drift, 0.0)
	if _throws % 2 == 1:
		target = Vector2(
			rng.randf_range(play_rect.position.x + _config.void_width, play_rect.end.x) + drift,
			rng.randf_range(play_rect.position.y, play_rect.end.y)
		)
	_books.append(CorridorBook.create(target, pattern.book_radius, pattern.shadow_s))
	if _throws == 0:
		_new_casts += 1


func _touch_void(delta_ms: float, player_center: Vector2) -> void:
	if player_center.x > get_void_rect().end.x:
		return
	_void_ms += delta_ms
	var tick_ms := _config.void_tick_s * 1000.0
	while _void_ms >= tick_ms:
		_void_ms -= tick_ms
		_new_void_ticks += 1
