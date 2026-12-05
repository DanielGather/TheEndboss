class_name RuneMineView
extends Node2D
## Die Optik und die Töne der Runenmine (PRD Zauber, Auslöser, Runenwörter 4.10, Etappe 5), im
## Dungeon (`DungeonSpellcaster`) und im Boss-Kampf (`PlayerSpellcaster`): je liegender Mine ein
## Runenzeichen am Boden, das sich blass und vergrößert dreht, bis sie scharf ist, dann mit einem
## Aufblitzen einrastet und ruhig atmet; im Boss-Kampf blinkt es vor dem Ende der Zündschnur. Je
## Explosion ein Blitz, ein Feuerring, Glut, ein kurzes Licht und ein Bodenriss, der verglimmt und
## verblasst. Zünden mehrere Minen im selben Bild (Kettenzündung), läuft eine Zündschnur von der
## vorigen zur nächsten. Töne: Legen, Einrasten, Explosion (je Bild höchstens einer je Art).
## Zeichen und Risse liegen im Dungeon in eigener Tiefe unter den Gegnern (`put_ground_at`).
## „Blitzen verringern“ dämpft Blitze und Licht und halbiert das Blinken. Werte aus dem Look der
## `RuneMineConfig`. Nur Anzeige: Wen die Mine trifft, steht schon fest.
##
## Talente (PRD Talentbäume der Zauber 8, Etappe 13b; nur im Dungeon mit `RuneMinePicture`): Die
## kleinen Minen des Glyphenkreises haben ein kleineres Zeichen; Lockrune, Zeitbombe, Pechfalle,
## Springmine, Ring und Glyphenbann zeichnet das Kind `RuneMineFormFx` unter die Zeichen.

## Ecken der Kreise (reine Zeichen-Auflösung).
const ARC_POINTS: int = 32

## Ohne Töne (die Vorschau im Talente-Screen).
var is_muted: bool = false

var _config: RuneMineConfig = null
var _look: RuneMineLook = null
## Nach so vielen Millisekunden zündet eine Mine von selbst (Boss-Kampf); 0 = nie (Dungeon).
var _fuse_ms: float = 0.0
var _mines: Array[RuneMine] = []
var _known: Dictionary[RuneMine, bool] = {}
var _blasts: Array[Blast] = []
var _cracks: Array[Crack] = []
var _links: Array[Link] = []
var _sparks: FxSparks = null
var _lights: Array[PointLight2D] = []
var _ground: Node2D = null
var _time_s: float = 0.0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _form_fx: RuneMineFormFx = null


## Eine Explosion, die kurz zu sehen ist.
class Blast:
	extends RefCounted
	var center: Vector2
	var radius: float
	var age_ms: float = 0.0
	var light: PointLight2D = null


## Ein Bodenriss: Linienzüge von der Mitte nach außen.
class Crack:
	extends RefCounted
	## Die Strecken aller Äste als Paare (Anfang, Ende), für `draw_multiline`.
	var segments: PackedVector2Array = PackedVector2Array()
	var age_ms: float = 0.0


## Die Zündschnur zwischen zwei Minen einer Kette.
class Link:
	extends RefCounted
	var from: Vector2
	var to: Vector2
	var age_ms: float = 0.0


## `fuse_ms`: nach so vielen Millisekunden zündet eine Mine von selbst (Boss-Kampf, die Mine blinkt
## davor); 0 = nie.
static func create(config: RuneMineConfig, fuse_ms: float = 0.0) -> RuneMineView:
	var view := RuneMineView.new()
	view.name = "RuneMineView"
	view._config = config
	view._look = config.look if config.look != null else RuneMineLook.new()
	view._fuse_ms = fuse_ms
	view._rng.randomize()
	view._sparks = FxSparks.create(view._look.ember_count * view._look.max_blasts)
	view._sparks.drag_per_s = 3.0
	view._sparks.rise_px_per_s2 = 90.0
	view.material = FireballEffectView.additive_material()
	view._ground = Node2D.new()
	view._ground.name = "Ground"
	view._ground.show_behind_parent = true
	view._ground.draw.connect(view._draw_ground)
	view.add_child(view._ground)
	view._form_fx = RuneMineFormFx.create(view._look)
	view._ground.add_child(view._form_fx)
	for _index in view._look.max_lights:
		var light := StartSpellFx.build_light(1.0, view._look.ring_color)
		view.add_child(light)
		view._lights.append(light)
	return view


func get_look() -> RuneMineLook:
	return _look


## Im Dungeon: Zeichen und Risse in eigener, absoluter Tiefe (unter den Gegnern).
func put_ground_at(z: int) -> void:
	_ground.z_as_relative = false
	_ground.z_index = z


## Im Boss-Kampf: Explosionen über dem Körper des Bosses.
func put_above_targets() -> void:
	z_index = _look.arena_z_index


## Zeigt die Minen `mines` nach diesem Bild (`delta_ms`) und neue Explosionen `explosions`;
## `picture` die Talente (`null`: ohne, wie im Boss-Kampf).
func show_mines(
	delta_ms: float,
	mines: Array[RuneMine],
	explosions: Array[AreaPulse],
	picture: RuneMinePicture = null
) -> void:
	var known: Dictionary[RuneMine, bool] = {}
	var laid := false
	var armed := false
	for mine in mines:
		known[mine] = true
		laid = laid or not _known.has(mine)
		var armed_ms := mine.age_ms - _config.arm_ms
		armed = armed or (armed_ms >= 0.0 and armed_ms < delta_ms)
	_known = known
	_mines = mines.duplicate()
	_form_fx.show_form(_mines, picture, _config.arm_ms, _get_flash_factor())
	if laid and not is_muted:
		AudioService.play(SoundEvent.Id.RUNE_MINE_LAID)
	if armed and not is_muted:
		AudioService.play(SoundEvent.Id.RUNE_MINE_ARMED)
	for index in explosions.size():
		_start_blast(explosions[index])
		if index > 0:
			_link(explosions, index)
	if not explosions.is_empty() and not is_muted:
		AudioService.play(SoundEvent.Id.RUNE_MINE_BLAST)
	_ground.queue_redraw()
	queue_redraw()


## Die Optik der Talente (Lockrune, Zündschnur, Pech, Sprungspur, Ring, Bann).
func get_form_fx() -> RuneMineFormFx:
	return _form_fx


## Wie viele Minen gerade zu sehen sind.
func get_visible_mine_count() -> int:
	return _mines.size()


## Größe des Zeichens dieser Mine als Vielfaches: vergrößert, bis sie scharf ist, beim Einrasten
## federnd auf 1.
func get_glyph_scale(mine: RuneMine) -> float:
	var armed_ms := mine.age_ms - _config.arm_ms
	if armed_ms < 0.0:
		return _look.unarmed_scale
	var share := clampf(armed_ms / _look.lock_ms, 0.0, 1.0)
	var settle := (_look.unarmed_scale - 1.0) * pow(1.0 - share, 2.0)
	return 1.0 + settle - 0.12 * sin(share * PI) * (1.0 - share)


## Wie hell das Aufblitzen beim Einrasten gerade ist (0 = keins).
func get_lock_flash(mine: RuneMine) -> float:
	var armed_ms := mine.age_ms - _config.arm_ms
	if armed_ms < 0.0 or armed_ms >= _look.lock_ms:
		return 0.0
	return _look.lock_flash_alpha * (1.0 - armed_ms / _look.lock_ms) * _get_flash_factor()


## Blinkt die Mine gerade vor dem Ende ihrer Zündschnur (nur Boss-Kampf)?
func is_warning(mine: RuneMine) -> bool:
	return _fuse_ms > 0.0 and _look.warn_ms > 0.0 and mine.age_ms >= _fuse_ms - _look.warn_ms


func get_blast_count() -> int:
	return _blasts.size()


func get_crack_count() -> int:
	return _cracks.size()


func get_link_count() -> int:
	return _links.size()


func get_spark_count() -> int:
	return _sparks.get_count()


func get_lit_count() -> int:
	var count := 0
	for light in _lights:
		if light.enabled:
			count += 1
	return count


## Lässt Explosionen, Risse, Zündschnüre und Glut um `delta_s` Sekunden altern.
func advance(delta_s: float) -> void:
	_time_s += delta_s
	var delta_ms := delta_s * 1000.0
	_sparks.advance(delta_ms)
	_form_fx.advance(delta_s)
	var blasts: Array[Blast] = []
	for blast in _blasts:
		blast.age_ms += delta_ms
		if blast.age_ms < _look.explosion_ms:
			blasts.append(blast)
		elif blast.light != null:
			blast.light.enabled = false
	_blasts = blasts
	var cracks: Array[Crack] = []
	for crack in _cracks:
		crack.age_ms += delta_ms
		if crack.age_ms < _look.crack_ms:
			cracks.append(crack)
	_cracks = cracks
	var links: Array[Link] = []
	for link in _links:
		link.age_ms += delta_ms
		if link.age_ms < _look.chain_ms:
			links.append(link)
	_links = links
	if not _mines.is_empty() or not _cracks.is_empty():
		_ground.queue_redraw()
	queue_redraw()


func _process(delta: float) -> void:
	advance(delta)


func _start_blast(explosion: AreaPulse) -> void:
	_add_crack(explosion.center, explosion.radius)
	if _blasts.size() >= _look.max_blasts:
		return
	var blast := Blast.new()
	blast.center = explosion.center
	blast.radius = explosion.radius
	_blasts.append(blast)
	for _ember in _look.ember_count:
		var velocity := Vector2.from_angle(_rng.randf() * TAU) * _look.ember_speed_px_per_s
		_sparks.emit(
			explosion.center,
			velocity * _rng.randf_range(0.4, 1.0),
			_look.ember_life_ms * _rng.randf_range(0.6, 1.0),
			_look.ember_color,
			2.5
		)
	var energy := _look.light_energy * _get_flash_factor()
	if energy <= 0.0:
		return
	for light in _lights:
		if light.enabled:
			continue
		light.position = explosion.center
		light.texture_scale = (
			explosion.radius * _look.light_radius_factor * 2.0 / StartSpellFx.GLOW_TEXTURE_SIZE_PX
		)
		light.energy = energy
		light.enabled = true
		blast.light = light
		return


## Ein Riss: `crack_count` Linienzüge mit Knicken von der Mitte nach außen; über `max_cracks`
## weicht der älteste.
func _add_crack(center: Vector2, radius: float) -> void:
	if _look.crack_count <= 0 or _look.max_cracks <= 0:
		return
	var crack := Crack.new()
	var turn := _rng.randf() * TAU
	for line_index in _look.crack_count:
		var angle := turn + TAU * line_index / _look.crack_count
		var length := radius * _look.crack_length_share * _rng.randf_range(0.6, 1.0)
		var from := center
		for segment in _look.crack_segments:
			angle += _rng.randf_range(-0.5, 0.5)
			var reach := length * (segment + 1) / _look.crack_segments
			var to := center + Vector2.from_angle(angle) * reach
			crack.segments.append_array(PackedVector2Array([from, to]))
			from = to
	_cracks.append(crack)
	while _cracks.size() > _look.max_cracks:
		_cracks.pop_front()


## Die Zündschnur zur Explosion `index` von der nächsten früheren desselben Bilds.
func _link(explosions: Array[AreaPulse], index: int) -> void:
	var to := explosions[index].center
	var from := explosions[0].center
	for earlier in index:
		if explosions[earlier].center.distance_to(to) < from.distance_to(to):
			from = explosions[earlier].center
	var link := Link.new()
	link.from = from
	link.to = to
	_links.append(link)


func _draw() -> void:
	var flash_factor := _get_flash_factor()
	for blast in _blasts:
		var share := blast.age_ms / _look.explosion_ms
		var fade := 1.0 - share
		var reach := 1.0 - pow(1.0 - share, 3.0)
		var fire := _look.fire_color
		fire.a *= fade
		StartSpellFx.draw_glow(self, blast.center, blast.radius * (0.6 + 0.5 * reach), fire)
		var flash := _look.flash_color
		flash.a = _look.flash_alpha * flash_factor * fade * fade * fade
		StartSpellFx.draw_glow(self, blast.center, blast.radius * 0.55, flash)
		var ring := _look.ring_color
		ring.a *= fade
		draw_arc(
			blast.center,
			blast.radius * (0.3 + 0.7 * reach),
			0.0,
			TAU,
			ARC_POINTS,
			ring,
			maxf(1.0, 7.0 * fade),
			true
		)
	for link in _links:
		var share := link.age_ms / _look.chain_ms
		var color := _look.chain_color
		color.a *= 1.0 - share
		draw_line(link.from, link.to, color, _look.chain_width_px, true)
		StartSpellFx.draw_glow(self, link.from.lerp(link.to, minf(1.0, share * 2.0)), 10.0, color)
	_sparks.draw(self)


func _draw_ground() -> void:
	for crack in _cracks:
		var share := crack.age_ms / _look.crack_ms
		var color := _look.crack_color
		color.a *= 1.0 - maxf(0.0, (share - 0.5) * 2.0)
		var glow := _look.crack_glow_color
		glow.a *= maxf(0.0, 1.0 - share * 3.0)
		# Ein Zeichenaufruf je Riss und Farbe (ohne Kantenglättung): Bildzeit bei vielen Minen.
		_ground.draw_multiline(crack.segments, color, _look.crack_width_px)
		if glow.a > 0.0:
			_ground.draw_multiline(crack.segments, glow, _look.crack_width_px * 0.5)
	for mine in _mines:
		_draw_glyph(mine)


## Das Runenzeichen: Kreis, ein Dreieck darin, drei Kerben außen und ein Punkt in der Mitte.
func _draw_glyph(mine: RuneMine) -> void:
	var is_armed := mine.is_armed(_config.arm_ms)
	var radius := _look.glyph_radius_px * get_glyph_scale(mine)
	if mine.group == RuneMineTalentState.GROUP_RING:
		radius *= _look.small_glyph_scale
	var color := _look.armed_color if is_armed else _look.unarmed_color
	var turn := _glyph_turn(mine)
	if is_armed:
		var breathe := 1.0 + sin(_time_s * _look.breathe_per_s * TAU) * _look.breathe_amount
		var glow := _look.glow_color
		glow.a *= breathe
		if is_warning(mine) and _is_blink_on():
			glow = _look.flash_color
			glow.a = _look.flash_alpha * _get_flash_factor()
			color = _look.flash_color
		StartSpellFx.draw_glow(_ground, mine.position, _look.glow_radius_px * breathe, glow)
	var lock := get_lock_flash(mine)
	if lock > 0.0:
		StartSpellFx.draw_glow(
			_ground, mine.position, _look.glow_radius_px * 1.3, Color(_look.flash_color, lock)
		)
	var stroke := _look.stroke_width_px
	_ground.draw_arc(mine.position, radius, 0.0, TAU, ARC_POINTS, color, stroke, true)
	var corners := PackedVector2Array()
	for corner in 3:
		corners.append(mine.position + Vector2.from_angle(turn + TAU * corner / 3.0) * radius * 0.7)
	corners.append(corners[0])
	_ground.draw_polyline(corners, color, stroke, true)
	for notch in 3:
		var direction := Vector2.from_angle(turn + PI / 3.0 + TAU * notch / 3.0)
		_ground.draw_line(
			mine.position + direction * radius,
			mine.position + direction * radius * 1.3,
			color,
			stroke
		)
	_ground.draw_circle(mine.position, stroke * 1.2, color)


## Die Drehung des Zeichens: Es dreht sich, bis die Mine scharf ist, und rastet dann in der nächsten
## Dritteldrehung ein.
func _glyph_turn(mine: RuneMine) -> float:
	var spin := _look.unarmed_turns_per_s * TAU / 1000.0
	if mine.age_ms < _config.arm_ms:
		return mine.age_ms * spin
	var at_arming := _config.arm_ms * spin
	var locked := ceilf(at_arming / (TAU / 3.0)) * (TAU / 3.0)
	var share := clampf((mine.age_ms - _config.arm_ms) / _look.lock_ms, 0.0, 1.0)
	return lerpf(at_arming, locked, 1.0 - pow(1.0 - share, 3.0))


func _is_blink_on() -> bool:
	var per_s := _look.warn_blinks_per_s
	if InterfaceService.is_flashing_reduced():
		per_s /= 2.0
	return sin(_time_s * per_s * TAU) > 0.0


func _get_flash_factor() -> float:
	var content := GameState.game_content
	return ElementFireballLooks.get_flash_factor(
		content.element_config if content != null else null
	)
