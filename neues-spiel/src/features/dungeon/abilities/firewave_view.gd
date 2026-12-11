class_name FirewaveView
extends Node2D
## Die Flammenwelle der Feuerwelle (`spawnRing` und `advanceRings` in FirewaveController.ts in
## TheIdle): je Puls eine Welle, die in `expand_ms` von der Figur bis zum Radius des Pulses läuft.
## Hinter der Front liegt ein durchgehendes Flammenband, darin stoßen Flammenpartikel nach außen,
## dicht genug (`particle_spacing_px`), dass rundherum keine Lücke bleibt. Danach blendet sie über
## `fade_duration_ms` aus und wächst dabei um `ring_growth`. Nur Optik: Wen der Puls trifft,
## entscheidet `AreaPulseAbility`, schon im Moment des Pulses. Die Zeit gibt die Welt (`advance`,
## gedeckeltes Delta). Mit Blitz (Donnerwelle, `use_look`) ist die Front ein gezackter Blitzring,
## und mit ihr zucken Entladungen nach außen.

## Farbe, Dicke, Deckkraft, Ausblenden und Wachstum des Rings.
@export var config: FirewaveConfig

var _rings: Array[FirewaveRing] = []
var _look: FormElementLook = null


## Ab jetzt in diesem Element (`null` = Feuer, die Werte der Config).
func use_look(look: FormElementLook) -> void:
	_look = look
	queue_redraw()


## Ein neuer Ring für diesen Puls.
func show_pulse(pulse: AreaPulse) -> void:
	var ring := FirewaveRing.create(pulse.center, pulse.radius)
	ring.is_echo = pulse.is_echo
	ring.pushes = pulse.pushes
	ring.tint = pulse.tint
	_rings.append(ring)
	queue_redraw()


## Lässt die Ringe altern; ausgeblendete verschwinden.
func advance(delta_ms: float) -> void:
	if _rings.is_empty():
		return
	var remaining: Array[FirewaveRing] = []
	for ring in _rings:
		ring.age_ms += delta_ms
		if ring.age_ms < config.fade_duration_ms:
			remaining.append(ring)
	_rings = remaining
	queue_redraw()


func get_ring_count() -> int:
	return _rings.size()


## Fortschritt des Ausblendens eines Rings, 0 (neu) bis 1 (weg).
func get_ring_progress(ring_index: int) -> float:
	if config.fade_duration_ms <= 0:
		return 1.0
	return clampf(_rings[ring_index].age_ms / config.fade_duration_ms, 0.0, 1.0)


## Die Farbe eines Rings (Deckkraft: `ring_alpha` mal 1 minus Fortschritt).
func get_ring_color(ring_index: int) -> Color:
	var color := config.color if _look == null else _look.wave_color
	color.a = config.ring_alpha * (1.0 - get_ring_progress(ring_index))
	return color


## Der Faktor, um den ein Ring gewachsen ist (Radius und Strich).
func get_ring_scale(ring_index: int) -> float:
	return 1.0 + get_ring_progress(ring_index) * config.ring_growth


## Der Radius der Wellenfront eines Rings: läuft schnell an und wird langsamer (ease-out), danach
## wächst er mit dem Ausblenden. Ein Rücklauf (Nachhall) läuft umgekehrt von außen zur Mitte.
func get_front_radius(ring_index: int) -> float:
	var ring := _rings[ring_index]
	var travel := clampf(ring.age_ms / config.expand_ms, 0.0, 1.0)
	var eased := 1.0 - pow(1.0 - travel, 3.0)
	if ring.is_echo:
		# Langsam am Rand, dann immer schneller zur Mitte (sonst ist der Rücklauf kaum zu sehen).
		return ring.radius * (1.0 - pow(travel, 3.0))
	return ring.radius * eased * get_ring_scale(ring_index)


func _draw() -> void:
	for ring_index in _rings.size():
		_draw_wave(ring_index)


func _draw_wave(ring_index: int) -> void:
	var ring := _rings[ring_index]
	var front := get_front_radius(ring_index)
	if front <= 0.0:
		return
	var color := get_ring_color(ring_index)
	if ring.is_echo:
		color = Color(config.echo_color if _look == null else _look.wave_echo_color, color.a)
	if ring.tint.a > 0.0:
		color = Color(ring.tint if _look == null else _look.wave_quake_tint, color.a)
	var fade := 1.0 - get_ring_progress(ring_index)
	var band := minf(config.band_width_px, front)
	# Das Band ist ein einziger Bogen rundherum, damit nirgends eine Lücke bleibt.
	draw_arc(
		ring.center,
		front - band * 0.5,
		0.0,
		TAU,
		96,
		Color(get_ring_color(ring_index), config.band_alpha * fade),
		band,
		true
	)
	draw_arc(ring.center, front, 0.0, TAU, 96, color, config.ring_thickness_px, true)
	if _look != null and _look.style == FormElementLook.Style.LIGHTNING:
		_draw_thunder_front(ring, front, band, fade)
	elif _look != null:
		IceCrystalDrawing.draw_spike_ring(self, ring.center, front, _look, fade)
	if ring.pushes:
		var pressure := config.shockwave_ring_color if _look == null else _look.wave_shock_color
		pressure.a *= fade
		draw_arc(
			ring.center,
			front + config.shockwave_ring_lead_px,
			0.0,
			TAU,
			96,
			pressure,
			config.shockwave_ring_width_px,
			true
		)
	if _look == null:
		_draw_particles(ring, front, band, fade)


## Donnerwelle: Die Front ist ein gezackter Blitzring, Entladungen zucken aus dem Band nach außen.
func _draw_thunder_front(ring: FirewaveRing, front: float, band: float, fade: float) -> void:
	LightningArcDrawing.draw_jagged_ring(self, ring.center, front, ring.age_ms, _look, fade)
	LightningArcDrawing.draw_radial_arcs(
		self, ring.center, front - band, front, _look.wave_arc_count, ring.age_ms, _look, fade
	)


## Flammenpartikel in gleichmäßigem Abstand entlang der Front; Versatz nach hinten und Größe
## wechseln je Partikel (feste Rechnung statt Zufall, damit die Welle nicht flackert).
func _draw_particles(ring: FirewaveRing, front: float, band: float, fade: float) -> void:
	var count := maxi(int(ceilf(TAU * front / config.particle_spacing_px)), 12)
	for particle_index in count:
		var seed_value := fposmod(sin(particle_index * 12.9898) * 43758.5453, 1.0)
		var angle := TAU * (particle_index + seed_value * 0.5) / count
		var depth := band * seed_value
		var size := config.particle_size_px * (0.6 + 0.8 * seed_value)
		var particle_position := ring.center + Vector2.from_angle(angle) * (front - depth)
		var heat := config.particle_color.lerp(config.color, seed_value)
		draw_circle(particle_position, size, Color(heat, 0.85 * fade))
		draw_circle(particle_position, size * 0.45, Color(heat.lightened(0.5), 0.9 * fade))
