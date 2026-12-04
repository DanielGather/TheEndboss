class_name ChainLightningFx
extends StartSpellFx
## Die Optik und die Töne des Kettenblitzes (PRD Kettenblitz/Pulsschlag 7) im Dungeon und im
## Boss-Kampf: je Wurf ein Blitz aus dem Pool (`ChainLightningBolt`, höchstens `max_bolts`
## gleichzeitig; ein weiterer fällt weg). Das erste Glied läuft von der Stabspitze zum ersten
## Einschlag, jedes weitere vom vorigen Einschlag zum nächsten; ein erneuter Einschlag im selben
## Ziel (Boss-Kampf) kommt als Blitz von oben. Trifft ein Wurf in der Arena nichts, zuckt der
## Blitz ins Leere bis zum Zielpunkt (höchstens `arena_range_px`), ohne Funken. Lichter (nur bei
## Krits) höchstens `max_highlight_lights` gleichzeitig.

var _config: ChainLightningConfig = null
var _look: ChainLightningLook = null
var _bolts: Array[ChainLightningBolt] = []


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
	var bolt := _take_free()
	if bolt == null:
		return
	var links := build_links(origin, aim_point, impacts, _look, _config.arena_range_px, _rng)
	var core := _look.core_color
	var halo := _look.halo_color
	var element_look := get_element_look(element)
	if element_look != null:
		core = element_look.condition_highlight_color
		halo = element_look.condition_color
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
	if any_active:
		_ground.queue_redraw()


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
