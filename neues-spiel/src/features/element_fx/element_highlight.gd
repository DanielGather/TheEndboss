class_name ElementHighlight
extends Node2D
## Ein Höhepunkt eines Elements (PRD Elemente und Zustände 6.5, Etappe 7a), vorgebaut im Pool
## (`ElementHighlightPool`) und immer wieder verwendet: Feuer – eine Flammenzunge springt im Bogen
## vom gestorbenen Gegner zum Nachbarn (Lauffeuer); Frost – der Eisblock zerspringt in Scherben, die
## auseinanderfliegen und fallen (Auftauen oder Tod); Blitz – ein gezackter Blitz schlägt von oben
## ein, mit Seitenästen und hellem Fleck am Boden (Krit auf einen geschockten Gegner). Form und
## Bewegung zeichnet `_draw` (additiv); dazu einmalige Partikel (`GPUParticles2D`: Glut, Eisstaub,
## Funken) und für Zerspringen und Blitzeinschlag ein kurzes Licht (`PointLight2D`), beides nur,
## wenn der Pool es erlaubt. Er läuft über sein eigenes Alter (nicht über Signale der Partikel) und
## ist danach unsichtbar und frei. Werte aus `ElementLook` (Gruppe „Höhepunkt“).

## Seitenäste des Blitzes je Teil (`highlight_piece_count`): jeder zweite Knick bekommt einen.
const BRANCH_EVERY: int = 2
## So oft je Sekunde zuckt der Blitz in eine neue Form (ohne „Blitzen verringern“).
const BOLT_FLICKER_PER_S: float = 20.0
## Pixelgröße der Textur für Partikel und Licht (reine Zeichen-Auflösung).
const GLOW_TEXTURE_SIZE_PX: int = 64

static var _glow_texture: GradientTexture2D = null
## Ein additives Material für alle Höhepunkte (hält die Zeichen-Aufrufe gebündelt).
static var _shared_material: CanvasItemMaterial = null

var _element: Element.Kind = Element.Kind.NONE
var _look: ElementLook = null
var _age_s: float = -1.0
var _size_scale: float = 1.0
var _flash_factor: float = 1.0
## Wo die Flammenzunge herkommt, relativ zur eigenen Lage (dem Ziel).
var _from: Vector2 = Vector2.ZERO
var _has_particles: bool = false
var _has_light: bool = false
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _particles: GPUParticles2D = null
var _light: PointLight2D = null
var _shard_directions: PackedVector2Array = PackedVector2Array()
var _shard_spins: PackedFloat32Array = PackedFloat32Array()
var _bolt: PackedVector2Array = PackedVector2Array()
## Seitenäste als Strecken-Paare (`draw_multiline`).
var _branches: PackedVector2Array = PackedVector2Array()
var _until_flicker_s: float = 0.0


## Ein freier Höhepunkt dieses Elements; Partikel und Licht entstehen einmal hier und werden bei
## jedem `play` neu gestartet.
static func create(element: Element.Kind, look: ElementLook) -> ElementHighlight:
	var highlight := ElementHighlight.new()
	highlight._element = element
	highlight._look = look
	highlight.visible = false
	if _shared_material == null:
		_shared_material = FireballEffectView.additive_material()
	highlight.material = _shared_material
	highlight._rng.randomize()
	highlight.set_process(false)
	if look.highlight_particle_count > 0:
		highlight._particles = highlight._build_particles()
		highlight.add_child(highlight._particles)
	if look.highlight_light_energy > 0.0:
		highlight._light = highlight._build_light()
		highlight.add_child(highlight._light)
	return highlight


## Spielt den Höhepunkt am Ziel `to` (die Flammenzunge kommt von `from`). `flash_factor` dämpft
## Lichtblitz und Licht („Blitzen verringern“), `size_scale` verkleinert ihn (Splitter am Boss).
func play(
	from: Vector2,
	to: Vector2,
	flash_factor: float,
	with_particles: bool,
	with_light: bool,
	size_scale: float = 1.0
) -> void:
	position = to
	_from = from - to
	_flash_factor = flash_factor
	_size_scale = size_scale
	_has_particles = with_particles and _particles != null
	_has_light = with_light and _light != null
	_age_s = 0.0
	_until_flicker_s = 0.0
	visible = true
	set_process(true)
	_build_shape()
	if _particles != null:
		_particles.emitting = false
		if _has_particles:
			_particles.restart()
	if _light != null:
		_light.enabled = _has_light
		_light.energy = get_light_energy()
	queue_redraw()


func is_active() -> bool:
	return _age_s >= 0.0


func get_element() -> Element.Kind:
	return _element


func has_light() -> bool:
	return is_active() and _has_light and _age_s < _look.highlight_light_duration_s


func has_particles() -> bool:
	return is_active() and _has_particles


func get_flash_factor() -> float:
	return _flash_factor


## Die Stärke des Lichts jetzt: voll am Anfang, nach `highlight_light_duration_s` aus; 0 ohne Licht.
func get_light_energy() -> float:
	if not _has_light:
		return 0.0
	var light_share := clampf(_age_s / _look.highlight_light_duration_s, 0.0, 1.0)
	return _look.highlight_light_energy * _flash_factor * (1.0 - light_share)


func _process(delta: float) -> void:
	_age_s += delta
	if _age_s >= _look.highlight_duration_s:
		_finish()
		return
	if _light != null and _has_light:
		_light.energy = get_light_energy()
		_light.enabled = _age_s < _look.highlight_light_duration_s
	if _element == Element.Kind.LIGHTNING and _flash_factor >= 1.0:
		_until_flicker_s -= delta
		if _until_flicker_s <= 0.0:
			_build_bolt()
			_until_flicker_s = 1.0 / BOLT_FLICKER_PER_S
	queue_redraw()


func _finish() -> void:
	_age_s = -1.0
	visible = false
	set_process(false)
	if _light != null:
		_light.enabled = false
	if _particles != null:
		_particles.emitting = false


func _get_progress() -> float:
	return clampf(_age_s / _look.highlight_duration_s, 0.0, 1.0) if is_active() else 1.0


func _draw() -> void:
	if not is_active():
		return
	var progress := _get_progress()
	match _element:
		Element.Kind.FIRE:
			_draw_flame_tongue(progress)
		Element.Kind.FROST:
			_draw_shatter(progress)
		Element.Kind.LIGHTNING:
			_draw_strike(progress)


## Die Flammenzunge: ein Band im Bogen von `_from` zum Ziel, an der Spitze breit und flackernd,
## innen ein heller Kern; die Spitze läuft voraus, der Schweif holt auf und verglüht. Zwei Polygone
## je Bild (Leistung).
func _draw_flame_tongue(progress: float) -> void:
	var head := ease(minf(progress / 0.6, 1.0), 0.5)
	var tail := maxf(0.0, (progress - 0.3) / 0.7)
	var arc_top := (_from / 2.0) + Vector2(0.0, -_look.highlight_size * _size_scale)
	var flicker := 1.0 + 0.25 * sin(_age_s * 40.0)
	var outer := _flame_band(arc_top, tail, head, 6.0 * flicker * _size_scale)
	var inner := _flame_band(arc_top, tail, head, 2.5 * flicker * _size_scale)
	var flame := _look.condition_color
	flame.a *= 1.0 - tail * 0.8
	var core := _look.condition_highlight_color
	core.a *= 1.0 - tail * 0.8
	draw_colored_polygon(outer, flame)
	draw_colored_polygon(inner, core)


## Ein Band entlang des Bogens von `tail` bis `head` (Anteile des Wegs), zur Spitze hin bis
## `width` breit.
func _flame_band(arc_top: Vector2, tail: float, head: float, width: float) -> PackedVector2Array:
	var pieces := _look.highlight_piece_count
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	for index in pieces + 1:
		var share := float(index) / pieces
		var along := lerpf(tail, head, share)
		var point := _bezier(_from, arc_top, Vector2.ZERO, along)
		var ahead := _bezier(_from, arc_top, Vector2.ZERO, minf(along + 0.02, 1.0))
		var across := (ahead - point).normalized().orthogonal() * width * share
		left.append(point + across)
		right.append(point - across)
	right.reverse()
	left.append_array(right)
	return left


## Zerspringen: kurzer Lichtblitz, dann fliegen kantige Scherben nach außen, drehen sich, fallen und
## verblassen.
func _draw_shatter(progress: float) -> void:
	var reach := _look.highlight_size * _size_scale
	var flash := _look.condition_highlight_color
	flash.a *= pow(1.0 - progress, 3.0) * 0.6 * _flash_factor
	draw_circle(Vector2.ZERO, reach * (0.3 + 0.4 * progress), flash)
	var fly := ease(progress, 0.4)
	var shards := PackedVector2Array()
	var edges := PackedVector2Array()
	var length := reach * 0.22
	for index in _shard_directions.size():
		var direction := _shard_directions[index]
		var center := direction * reach * fly + Vector2(0.0, reach * 0.8 * progress * progress)
		var spin := Vector2.from_angle(_shard_spins[index] * progress + direction.angle())
		shards.append(center - spin * length * 0.5)
		shards.append(center + spin * length * 0.5)
		edges.append(center - spin * length * 0.3)
		edges.append(center + spin * length * 0.6)
	# Alle Scherben in einem Aufruf: dicke Striche, darauf eine helle Kante.
	var ice := _look.condition_color
	ice.a *= 1.0 - progress
	draw_multiline(shards, ice, length * 0.45 * _size_scale)
	var edge := _look.condition_highlight_color
	edge.a *= 1.0 - progress
	draw_multiline(edges, edge, 1.5)


## Blitzeinschlag: gezackter Blitz von oben mit Seitenästen, darunter ein heller Fleck und ein
## Ring, der sich ausbreitet.
func _draw_strike(progress: float) -> void:
	var fade := 1.0 - ease(progress, 2.0)
	var glow := _look.condition_color
	glow.a *= fade
	var core := _look.condition_highlight_color
	core.a *= fade
	var width := 6.0 * _size_scale * fade + 1.0
	draw_polyline(_bolt, glow, width)
	draw_polyline(_bolt, core, width * 0.35)
	draw_multiline(_branches, glow, width * 0.5)
	var spot := _look.condition_highlight_color
	spot.a *= pow(1.0 - progress, 2.0) * 0.7 * _flash_factor
	var reach := _look.highlight_size * _size_scale
	draw_circle(Vector2.ZERO, reach * 0.18, spot)
	draw_arc(Vector2.ZERO, reach * (0.1 + 0.3 * progress), 0.0, TAU, 24, glow, 2.0)


func _build_shape() -> void:
	match _element:
		Element.Kind.FROST:
			_shard_directions.clear()
			_shard_spins.clear()
			for index in _look.highlight_piece_count:
				var angle := TAU * index / _look.highlight_piece_count + _rng.randf_range(-0.3, 0.3)
				_shard_directions.append(Vector2.from_angle(angle) * _rng.randf_range(0.6, 1.0))
				_shard_spins.append(_rng.randf_range(-TAU, TAU))
		Element.Kind.LIGHTNING:
			_build_bolt()


## Ein neuer gezackter Blitz von oben bis zum Ziel, mit Seitenästen.
func _build_bolt() -> void:
	var height := _look.highlight_size * _size_scale
	var steps := _look.highlight_piece_count + 2
	_bolt = PackedVector2Array()
	_branches.clear()
	for index in steps + 1:
		var along := float(index) / steps
		var sway := 0.0 if index == steps else _rng.randf_range(-0.12, 0.12) * height
		var point := Vector2(sway, -height * (1.0 - along))
		_bolt.append(point)
		if index > 0 and index < steps and index % BRANCH_EVERY == 0:
			var side := 1.0 if _rng.randf() < 0.5 else -1.0
			var branch_end := point + Vector2(side * height * 0.18, height * 0.12)
			var bend := (point + branch_end) / 2.0 + Vector2(0.0, -height * 0.03)
			_branches.append_array(PackedVector2Array([point, bend, bend, branch_end]))


func _bezier(start: Vector2, control: Vector2, end: Vector2, along: float) -> Vector2:
	return start.lerp(control, along).lerp(control.lerp(end, along), along)


## Partikel je Element: Glut steigt auf, Eisstaub fällt, Funken spritzen.
func _build_particles() -> GPUParticles2D:
	var particles := GPUParticles2D.new()
	particles.amount = _look.highlight_particle_count
	particles.lifetime = _look.highlight_duration_s
	particles.one_shot = true
	particles.explosiveness = 0.85
	particles.emitting = false
	particles.texture = _get_glow_texture()
	particles.material = FireballEffectView.additive_material()
	var process := ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	process.emission_sphere_radius = _look.highlight_size * 0.15
	process.spread = 180.0
	var speed := _look.highlight_size * 2.0
	process.initial_velocity_min = speed * 0.4
	process.initial_velocity_max = speed
	process.gravity = Vector3(0.0, speed * 1.5, 0.0)
	if _element == Element.Kind.FIRE:
		process.direction = Vector3(0.0, -1.0, 0.0)
		process.spread = 35.0
		process.gravity = Vector3(0.0, -speed * 0.5, 0.0)
	var dot_scale := 6.0 / GLOW_TEXTURE_SIZE_PX
	process.scale_min = dot_scale * 0.5
	process.scale_max = dot_scale
	var ramp := Gradient.new()
	ramp.set_color(0, _look.condition_highlight_color)
	var faded := _look.condition_color
	faded.a = 0.0
	ramp.set_color(1, faded)
	var ramp_texture := GradientTexture1D.new()
	ramp_texture.gradient = ramp
	process.color_ramp = ramp_texture
	particles.process_material = process
	return particles


func _build_light() -> PointLight2D:
	var light := PointLight2D.new()
	light.texture = _get_glow_texture()
	light.texture_scale = _look.highlight_light_radius * 2.0 / GLOW_TEXTURE_SIZE_PX
	light.color = _look.condition_highlight_color
	light.enabled = false
	return light


## Ein weicher runder Fleck (weiß in der Mitte, durchsichtig am Rand) für Partikel und Licht.
static func _get_glow_texture() -> GradientTexture2D:
	if _glow_texture != null:
		return _glow_texture
	var gradient := Gradient.new()
	gradient.set_color(0, Color.WHITE)
	gradient.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
	_glow_texture = GradientTexture2D.new()
	_glow_texture.gradient = gradient
	_glow_texture.fill = GradientTexture2D.FILL_RADIAL
	_glow_texture.fill_from = Vector2(0.5, 0.5)
	_glow_texture.fill_to = Vector2(0.5, 0.0)
	_glow_texture.width = GLOW_TEXTURE_SIZE_PX
	_glow_texture.height = GLOW_TEXTURE_SIZE_PX
	return _glow_texture
