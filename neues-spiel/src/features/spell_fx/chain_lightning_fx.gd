class_name ChainLightningFx
extends StartSpellFx
## Die Optik und die Töne des Kettenblitzes (PRD Kettenblitz/Pulsschlag 7) im Dungeon und im
## Boss-Kampf: je Wurf ein Blitz aus dem Pool (`ChainLightningBolt`, höchstens `max_bolts`
## gleichzeitig; ein weiterer fällt weg). Das erste Glied läuft von der Stabspitze zum ersten
## Einschlag, jedes weitere vom vorigen Einschlag zum nächsten; ein erneuter Einschlag im selben
## Ziel (Boss-Kampf) kommt als Blitz von oben. Trifft ein Wurf in der Arena nichts, zuckt der
## Blitz ins Leere bis zum Zielpunkt (höchstens `arena_range_px`), ohne Funken. Lichter (nur bei
## Krits) höchstens `max_highlight_lights` gleichzeitig. Explosionen des Runenworts Kugelblitz
## (`SpellImpact.blast_radius_px`) sind keine Glieder: Je Explosion wächst eine Blitzkugel mit Ring
## und zuckenden Armen in den Farben des Blitzes (höchstens `max_ball_blasts`). Die Gewitterwand
## (`SpellImpact.wall_width_px`, Kettenblitz-Talent) ist eine leuchtende Bahn so breit wie die Wand
## mit einem zuckenden Blitz darin, die schnell aufflammt und verblasst (zählt mit den Blitzkugeln).


## Eine Blitzkugel: Mitte, Umkreis, Alter, Farben und die Knicke ihrer Arme (Anteile des Radius).
class BallBlast:
	extends RefCounted
	var center: Vector2
	var radius: float
	var age_ms: float = 0.0
	var core: Color
	var halo: Color
	var arms: Array[PackedVector2Array] = []


var _config: ChainLightningConfig = null
var _look: ChainLightningLook = null
var _bolts: Array[ChainLightningBolt] = []
var _blasts: Array[BallBlast] = []
var _walls: Array[WallSweep] = []


## Eine Gewitterwand: Anfang, Ende, Breite, Alter, Farben und der Zickzack des Blitzes darin.
class WallSweep:
	extends RefCounted
	var from: Vector2
	var to: Vector2
	var width: float
	var age_ms: float = 0.0
	var core: Color
	var halo: Color
	var bolt: PackedVector2Array


static func create(config: ChainLightningConfig, elements: ElementConfig) -> ChainLightningFx:
	var fx := ChainLightningFx.new()
	fx.name = "ChainLightningFx"
	fx._config = config
	fx._look = config.look
	fx._setup_base(config.traits.get_element(), elements, config.look.arena_z_index)
	fx._ground.draw.connect(fx._draw_ground)
	return fx


func show_strike(
	origin: Vector2,
	aim_point: Vector2,
	impacts: Array[SpellImpact],
	_radius: float,
	element: Element.Kind,
	_pull_px: float = 0.0
) -> void:
	StartSpellFx._play_strike_sounds(
		impacts,
		SoundEvent.Id.CHAIN_LIGHTNING_CAST,
		SoundEvent.Id.CHAIN_LIGHTNING_HIT,
		SoundEvent.Id.CHAIN_LIGHTNING_CRIT
	)
	var core := _look.core_color
	var halo := _look.halo_color
	var element_look := get_element_look(element)
	if element_look != null:
		core = element_look.condition_highlight_color
		halo = element_look.condition_color
	_start_blasts(impacts, core, halo)
	_start_walls(impacts, core, halo)
	var links := build_links(origin, aim_point, impacts, _look, _config.arena_range_px, _rng)
	if links.is_empty():
		return
	var bolt := _take_free()
	if bolt == null:
		return
	var flicker_rate := _look.flicker_per_s
	var reroll_interval_ms := 0.0
	if _elements != null and InterfaceService.is_flashing_reduced():
		flicker_rate = minf(flicker_rate, _elements.reduced_flicker_max_per_s)
		reroll_interval_ms = 1000.0 / _elements.reduced_flicker_max_per_s
	bolt.play(
		links,
		core,
		halo,
		get_flash_factor(),
		reroll_interval_ms,
		flicker_rate,
		get_lit_count() < _max_lights()
	)
	_ground.queue_redraw()


## Wie viele Blitzkugeln des Kugelblitzes gerade zu sehen sind.
func get_blast_count() -> int:
	return _blasts.size()


## Wie viele Gewitterwände gerade zu sehen sind.
func get_wall_count() -> int:
	return _walls.size()


func get_active_count() -> int:
	var count := 0
	for bolt in _bolts:
		if bolt.is_active():
			count += 1
	return count


## Wie viele laufende Blitze gerade ein Licht haben.
func get_lit_count() -> int:
	var count := 0
	for bolt in _bolts:
		if bolt.has_light():
			count += 1
	return count


## Die Blitze des Pools (laufende und freie).
func get_bolts() -> Array[ChainLightningBolt]:
	return _bolts


func advance(delta_s: float) -> void:
	var any_active := false
	for bolt in _bolts:
		if bolt.is_active():
			bolt.advance(delta_s * 1000.0)
			any_active = true
	for blast in _blasts:
		blast.age_ms += delta_s * 1000.0
	_blasts.assign(
		_blasts.filter(func(blast: BallBlast) -> bool: return blast.age_ms < _look.ball_blast_ms)
	)
	for wall in _walls:
		wall.age_ms += delta_s * 1000.0
	_walls.assign(
		_walls.filter(func(wall: WallSweep) -> bool: return wall.age_ms < _look.ball_blast_ms)
	)
	if any_active or not _blasts.is_empty() or not _walls.is_empty():
		_ground.queue_redraw()


## Kettenblitz: zeigt die Sprünge von Wanderfunke und Kettenreaktion, die in diesem Bild gelandet
## sind, je vom vorigen Einschlag aus (Dungeon, Haupt- und gebundener Zauber). Ohne Kettenblitz oder
## Optik nichts.
static func show_late_strikes(
	fx: StartSpellFx, chain: ChainLightningStartSpell, element: Element.Kind
) -> void:
	if chain == null or fx == null:
		return
	for late in chain.get_late_strikes():
		fx.show_strike(late.origin, late.origin, late.impacts, 0.0, element)


## Die Glieder eines Wurfs: von `origin` zum ersten Einschlag, dann von Einschlag zu Einschlag; ein
## erneuter Einschlag kommt von oben (`strike_height_px` über dem Ziel, leicht seitlich), eine Gabel
## (Rune Gabelblitz, `SpellImpact.from_first`) vom ersten Einschlag. Ohne Einschlag ein Glied ins
## Leere bis zum Zielpunkt, höchstens `range_px` weit.
static func build_links(
	origin: Vector2,
	aim_point: Vector2,
	impacts: Array[SpellImpact],
	look: ChainLightningLook,
	range_px: float,
	rng: RandomNumberGenerator
) -> Array[ChainLightningBolt.Link]:
	var links: Array[ChainLightningBolt.Link] = []
	if impacts.is_empty():
		var end := origin + (aim_point - origin).limit_length(range_px)
		links.append(ChainLightningBolt.Link.create(origin, end, false, false))
		return links
	var from := origin
	for impact in impacts:
		if impact.blast_radius_px > 0.0 or impact.wall_width_px > 0.0:
			continue
		var start := impacts[0].position if impact.from_first else from
		if impact.is_repeat:
			var sway := rng.randf_range(-0.15, 0.15) * look.strike_height_px
			start = impact.position + Vector2(sway, -look.strike_height_px)
		links.append(
			ChainLightningBolt.Link.create(start, impact.position, true, impact.damage_roll.is_crit)
		)
		from = impact.position
	return links


func _take_free() -> ChainLightningBolt:
	for bolt in _bolts:
		if not bolt.is_active():
			return bolt
	if _bolts.size() >= _look.max_bolts:
		return null
	var bolt := ChainLightningBolt.create(_look)
	add_child(bolt)
	_bolts.append(bolt)
	return bolt


func _draw_ground() -> void:
	for bolt in _bolts:
		bolt.draw_ground(_ground)
	for blast in _blasts:
		_draw_blast(blast)
	for wall in _walls:
		_draw_wall(wall)


## Je Gewitterwand eine Bahn (höchstens `max_ball_blasts` zugleich, wie die Blitzkugeln).
func _start_walls(impacts: Array[SpellImpact], core: Color, halo: Color) -> void:
	for impact in impacts:
		if impact.wall_width_px <= 0.0 or _walls.size() >= _look.max_ball_blasts:
			continue
		var wall := WallSweep.new()
		wall.from = impact.wall_from
		wall.to = impact.position
		wall.width = impact.wall_width_px
		wall.core = core
		wall.halo = halo
		wall.bolt = ChainLightningBolt.jag(impact.wall_from, impact.position, _look, _rng)
		_walls.append(wall)
	if not _walls.is_empty():
		_ground.queue_redraw()


## Die Wand flammt schnell über ihre ganze Länge auf (von der Figur aus) und verblasst: eine weiche
## Bahn in der Breite der Wand, darüber zwei Randlinien und der Blitz in der Mitte.
func _draw_wall(wall: WallSweep) -> void:
	var share := clampf(wall.age_ms / _look.ball_blast_ms, 0.0, 1.0)
	var reach := minf(1.0, share * 4.0)
	var fade := (1.0 - share) * get_flash_factor()
	var end := wall.from.lerp(wall.to, reach)
	var across := (wall.to - wall.from).orthogonal().normalized() * wall.width / 2.0
	_ground.draw_line(wall.from, end, Color(wall.halo, 0.28 * fade), wall.width, true)
	_ground.draw_line(wall.from + across, end + across, Color(wall.core, 0.5 * fade), 1.5, true)
	_ground.draw_line(wall.from - across, end - across, Color(wall.core, 0.5 * fade), 1.5, true)
	var shown := maxi(2, ceili(wall.bolt.size() * reach))
	_ground.draw_polyline(
		wall.bolt.slice(0, shown), Color(wall.core, fade), _look.ball_ring_width_px, true
	)


## Je Explosion (gleiche Mitte nur einmal) eine Blitzkugel.
func _start_blasts(impacts: Array[SpellImpact], core: Color, halo: Color) -> void:
	for impact in impacts:
		if impact.blast_radius_px <= 0.0 or _blasts.size() >= _look.max_ball_blasts:
			continue
		var known := _blasts.any(
			func(blast: BallBlast) -> bool:
				return blast.age_ms == 0.0 and blast.center.is_equal_approx(impact.blast_center)
		)
		if known:
			continue
		var blast := BallBlast.new()
		blast.center = impact.blast_center
		blast.radius = impact.blast_radius_px
		blast.core = core
		blast.halo = halo
		for arm_index in _look.ball_arm_count:
			var angle := TAU * arm_index / maxf(1.0, _look.ball_arm_count)
			angle += _rng.randf_range(-0.3, 0.3)
			var arm := PackedVector2Array([Vector2.ZERO])
			for step in range(1, 4):
				var bend := angle + _rng.randf_range(-0.45, 0.45)
				arm.append(Vector2.from_angle(bend) * (step / 3.0))
			blast.arms.append(arm)
		_blasts.append(blast)
	if not _blasts.is_empty():
		_ground.queue_redraw()


## Die Kugel wächst schnell auf ihren Umkreis und verblasst: Schein, Ring, Arme von der Mitte.
func _draw_blast(blast: BallBlast) -> void:
	var share := clampf(blast.age_ms / _look.ball_blast_ms, 0.0, 1.0)
	var grow := 1.0 - pow(1.0 - share, 3.0)
	var radius := blast.radius * (0.35 + 0.65 * grow)
	var fade := (1.0 - share) * get_flash_factor()
	StartSpellFx.draw_glow(_ground, blast.center, radius, Color(blast.halo, 0.45 * fade))
	_ground.draw_arc(
		blast.center, radius, 0.0, TAU, 48, Color(blast.core, fade), _look.ball_ring_width_px, true
	)
	for arm in blast.arms:
		var points := PackedVector2Array()
		for point in arm:
			points.append(blast.center + point * radius)
		_ground.draw_polyline(points, Color(blast.core, fade), _look.ball_ring_width_px * 0.6, true)
