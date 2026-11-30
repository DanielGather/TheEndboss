class_name SlimeView
extends Node2D
## Zeigt die Schleimklumpen, Spritzer und Giftpfützen der Spucker (Seuchen-Ghul, Wunsch von Daniel
## vom 29.11.2026) nur mit Godot-Mitteln: gezeichnete Pixel-Formen mit harten Kanten und wenigen
## flachen Farben (`SlimeVisualConfig`), auf ein Raster von `pixel_size_px` gelegt wie die Figur.
## Pfützen liegen in einer Ebene unter Figuren und Gegnern, fliegende Klumpen und Spritzer darüber.
## Die Form einer Pfütze würfelt ihre Nummer, sie bleibt also beim Nachzeichnen gleich. Was zu sehen
## ist, entscheidet die Domain (`SlimeField`); die Ansicht liest es in `sync`.

var _globs: Array[SlimeGlob] = []
var _puddles: Array[SlimePuddle] = []
var _puddle_layer: Node2D = Node2D.new()
var _glob_layer: Node2D = Node2D.new()


func _ready() -> void:
	for layer: Node2D in [_puddle_layer, _glob_layer]:
		layer.z_as_relative = false
		add_child(layer)
	_puddle_layer.draw.connect(_draw_puddles)
	_glob_layer.draw.connect(_draw_globs)


## Liest Klumpen und Pfützen der Horde.
func sync(field: SlimeField) -> void:
	_globs = field.get_globs()
	_puddles = field.get_puddles()
	var visuals := _find_visuals()
	if visuals != null:
		_puddle_layer.z_index = visuals.puddle_z_index
		_glob_layer.z_index = visuals.glob_z_index
	_puddle_layer.queue_redraw()
	_glob_layer.queue_redraw()


func get_shown_glob_count() -> int:
	return _globs.size()


func get_shown_puddle_count() -> int:
	return _puddles.size()


## Die Ebene der Pfützen (unter Figuren und Gegnern).
func get_puddle_layer() -> Node2D:
	return _puddle_layer


func _find_visuals() -> SlimeVisualConfig:
	if not _puddles.is_empty():
		return _puddles[0].spitter.slime_visuals
	if not _globs.is_empty():
		return _globs[0].spitter.slime_visuals
	return null


func _draw_puddles() -> void:
	for puddle in _puddles:
		_draw_puddle(puddle)


func _draw_globs() -> void:
	for glob in _globs:
		_draw_glob(glob)
	for puddle in _puddles:
		_draw_splash(puddle)


func _draw_puddle(puddle: SlimePuddle) -> void:
	var visuals := puddle.spitter.slime_visuals
	var pixel := visuals.pixel_size_px
	var age := puddle.get_age_ms()
	var grow := clampf(age / visuals.puddle_appear_ms, 0.0, 1.0)
	var remaining := puddle.spitter.puddle_duration_ms - age
	# Ausblenden in flachen Stufen statt weich.
	var alpha := snappedf(clampf(remaining / visuals.puddle_fade_ms, 0.0, 1.0), 0.25)
	if alpha <= 0.0:
		return
	var radius := puddle.spitter.puddle_radius_px * grow
	var center := _snap(puddle.center, pixel)
	var blobs := _puddle_blobs(puddle.id, center, radius, visuals)
	var rim := visuals.puddle_rim_pixels * pixel
	for blob in blobs:
		_draw_disc(
			_puddle_layer, blob.center, blob.radius, _faded(visuals.dark_color, alpha), pixel
		)
	for blob in blobs:
		_draw_disc(
			_puddle_layer, blob.center, blob.radius - rim, _faded(visuals.mid_color, alpha), pixel
		)
	var rng := RandomNumberGenerator.new()
	rng.seed = puddle.id * 7919 + 3
	for spot in 2:
		var spot_center := center + _random_offset(rng, radius * 0.45)
		_draw_disc(
			_puddle_layer, spot_center, radius * 0.16, _faded(visuals.light_color, alpha), pixel
		)
		var shine := _snap(spot_center - Vector2.ONE * radius * 0.08, pixel)
		_puddle_layer.draw_rect(
			Rect2(shine, Vector2.ONE * pixel), _faded(visuals.highlight_color, alpha)
		)
	_draw_bubbles(puddle, center, radius, alpha)


func _draw_bubbles(puddle: SlimePuddle, center: Vector2, radius: float, alpha: float) -> void:
	var visuals := puddle.spitter.slime_visuals
	var pixel := visuals.pixel_size_px
	for bubble in visuals.bubble_count:
		var shifted_ms := (
			puddle.get_age_ms() + bubble * visuals.bubble_period_ms / visuals.bubble_count
		)
		var cycle := floori(shifted_ms / visuals.bubble_period_ms)
		var phase := fmod(shifted_ms, visuals.bubble_period_ms) / visuals.bubble_period_ms
		var rng := RandomNumberGenerator.new()
		rng.seed = puddle.id * 104729 + bubble * 31 + cycle
		var bubble_center := center + _random_offset(rng, radius * 0.6)
		var bubble_radius := snappedf(visuals.bubble_radius_px * sin(phase * PI), pixel)
		if bubble_radius < pixel:
			continue
		_draw_disc(
			_puddle_layer, bubble_center, bubble_radius, _faded(visuals.dark_color, alpha), pixel
		)
		_draw_disc(
			_puddle_layer,
			bubble_center,
			bubble_radius - pixel,
			_faded(visuals.light_color, alpha),
			pixel
		)
		_puddle_layer.draw_rect(
			Rect2(_snap(bubble_center - Vector2.ONE * pixel, pixel), Vector2.ONE * pixel),
			_faded(visuals.highlight_color, alpha)
		)


func _draw_splash(puddle: SlimePuddle) -> void:
	var visuals := puddle.spitter.slime_visuals
	var progress := puddle.get_age_ms() / visuals.splash_duration_ms
	if progress >= 1.0:
		return
	var pixel := visuals.pixel_size_px
	var rng := RandomNumberGenerator.new()
	rng.seed = puddle.id * 6151 + 11
	var reach := visuals.splash_distance_px * (1.0 - pow(1.0 - progress, 2.0))
	var lift := visuals.splash_distance_px * 0.5 * sin(progress * PI)
	for drop in visuals.splash_drop_count:
		var angle := TAU * drop / maxf(1.0, visuals.splash_drop_count) + rng.randf_range(-0.3, 0.3)
		var spread := Vector2(cos(angle), sin(angle) * 0.6) * reach * rng.randf_range(0.6, 1.0)
		var place := _snap(puddle.center + spread - Vector2(0.0, lift), pixel)
		var color := visuals.light_color if drop % 2 == 0 else visuals.mid_color
		_glob_layer.draw_rect(Rect2(place, Vector2.ONE * pixel * visuals.splash_drop_pixels), color)


func _draw_glob(glob: SlimeGlob) -> void:
	var visuals := glob.spitter.slime_visuals
	var pixel := visuals.pixel_size_px
	var radius := visuals.glob_radius_px
	var shadow := visuals.dark_color
	shadow.a = visuals.glob_shadow_alpha
	_draw_ellipse(_glob_layer, glob.get_ground_position(), radius, radius * 0.45, shadow, pixel)
	for trail in range(visuals.trail_count, 0, -1):
		var trail_center := glob.get_drawn_position_before(trail * visuals.trail_spacing_ms)
		var trail_radius := radius * (1.0 - float(trail) / (visuals.trail_count + 1))
		var color := visuals.mid_color if trail == 1 else visuals.dark_color
		_draw_disc(_glob_layer, trail_center, trail_radius, color, pixel)
	var center := glob.get_ground_position() - Vector2(0.0, glob.get_height())
	_draw_disc(_glob_layer, center, radius, visuals.dark_color, pixel)
	_draw_disc(_glob_layer, center, radius - pixel, visuals.mid_color, pixel)
	_draw_disc(_glob_layer, center - Vector2.ONE * pixel, radius * 0.5, visuals.light_color, pixel)
	_glob_layer.draw_rect(
		Rect2(_snap(center - Vector2.ONE * radius * 0.45, pixel), Vector2.ONE * pixel * 2.0),
		visuals.highlight_color
	)


## Kern und Ausbuchtungen der Pfütze (aus ihrer Nummer gewürfelt).
func _puddle_blobs(
	puddle_id: int, center: Vector2, radius: float, visuals: SlimeVisualConfig
) -> Array[PuddleBlob]:
	var rng := RandomNumberGenerator.new()
	rng.seed = puddle_id * 2654435761
	var blobs: Array[PuddleBlob] = [PuddleBlob.create(center, radius * visuals.puddle_core_scale)]
	for lobe in visuals.puddle_lobe_count:
		var angle := TAU * lobe / maxf(1.0, visuals.puddle_lobe_count) + rng.randf_range(-0.5, 0.5)
		var distance := radius * rng.randf_range(0.45, 0.62)
		var lobe_radius := radius * visuals.puddle_lobe_scale * rng.randf_range(0.75, 1.0)
		# Flacher in y: Die Pfütze liegt am Boden.
		var offset := Vector2(cos(angle), sin(angle) * 0.7) * distance
		blobs.append(PuddleBlob.create(center + offset, lobe_radius))
	return blobs


## Ein gefüllter Kreis aus Zeilen ganzer Pixel.
static func _draw_disc(
	canvas: CanvasItem, center: Vector2, radius: float, color: Color, pixel: float
) -> void:
	_draw_ellipse(canvas, center, radius, radius, color, pixel)


## Eine gefüllte Ellipse aus Zeilen ganzer Pixel (harte Kanten).
static func _draw_ellipse(
	canvas: CanvasItem,
	center: Vector2,
	radius_x: float,
	radius_y: float,
	color: Color,
	pixel: float
) -> void:
	if radius_x < pixel * 0.5 or radius_y < pixel * 0.5:
		return
	var snapped_center := _snap(center, pixel)
	var rows := ceili(radius_y / pixel)
	for row in range(-rows, rows):
		var row_middle := (row + 0.5) * pixel
		var share := 1.0 - pow(row_middle / radius_y, 2.0)
		if share <= 0.0:
			continue
		var half := snappedf(radius_x * sqrt(share), pixel)
		if half <= 0.0:
			continue
		canvas.draw_rect(
			Rect2(snapped_center + Vector2(-half, row * pixel), Vector2(half * 2.0, pixel)), color
		)


static func _snap(point: Vector2, pixel: float) -> Vector2:
	return (point / pixel).floor() * pixel


static func _random_offset(rng: RandomNumberGenerator, max_distance: float) -> Vector2:
	var angle := rng.randf() * TAU
	return Vector2(cos(angle), sin(angle) * 0.7) * max_distance * sqrt(rng.randf())


static func _faded(color: Color, alpha: float) -> Color:
	return Color(color, color.a * alpha)


## Ein Kreis der Pfützenform.
class PuddleBlob:
	extends RefCounted
	var center: Vector2
	var radius: float

	static func create(blob_center: Vector2, blob_radius: float) -> PuddleBlob:
		var blob := PuddleBlob.new()
		blob.center = blob_center
		blob.radius = blob_radius
		return blob
