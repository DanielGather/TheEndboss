class_name BarrierShell
extends Node2D
## Die Hülle der Barriere um die Figur (PRD Barriere, Schwarzglut und Verderben 4.3): eine dünne,
## leuchtende Linie mit weichem Schein um die Körpermitte, deren Stärke (Dicke, Deckkraft) dem
## Füllstand folgt. Ein Treffer auf die Barriere schickt eine Welle über die Hülle hinaus; bricht
## sie, zerspringt sie in Scherben (mit Ton, kurzem Lichtblitz und Licht, gedämpft mit „Blitzen
## verringern“); lädt sie danach wieder auf, baut sie sich von unten auf (helle Kante oben).
##
## Kind der `PlayerCharacter` (Tiefe wie die Figur); was zu zeigen ist, sagt die Lebensleiste über
## `show_display` (`BarrierDisplay`). Zeichnet additiv und nur neu, wenn sich etwas ändert oder eine
## Welle bzw. Scherben laufen.

## Pixelgröße der Textur des Lichts (reine Zeichen-Auflösung).
const LIGHT_TEXTURE_SIZE_PX: int = 64

var _look: BarrierLook = null
var _accent_color: Color = Color.WHITE
var _is_shown: bool = false
var _fraction: float = 0.0
var _is_rebuilding: bool = false
var _wave_age_s: float = -1.0
var _break_age_s: float = -1.0
var _flash_factor: float = 1.0
var _shard_directions: PackedVector2Array = PackedVector2Array()
var _light: PointLight2D = null


func _ready() -> void:
	material = FireballEffectView.additive_material()
	visible = false
	set_process(false)


## Ein Bild: Füllstand und Aufbauen aus `display`, dazu Welle (`HIT`) oder Scherben (`BROKEN`).
func show_display(display: BarrierDisplay, cue: BarrierDisplay.Cue, config: BarrierConfig) -> void:
	if _look == null:
		_configure(config)
	if cue == BarrierDisplay.Cue.HIT:
		_wave_age_s = 0.0
	elif cue == BarrierDisplay.Cue.BROKEN:
		_start_break()
	var has_changed := (
		display.is_shown() != _is_shown
		or display.is_rebuilding() != _is_rebuilding
		or not is_equal_approx(display.get_fraction(), _fraction)
	)
	_is_shown = display.is_shown()
	_fraction = display.get_fraction()
	_is_rebuilding = display.is_rebuilding()
	_refresh_activity()
	if has_changed or cue != BarrierDisplay.Cue.NONE:
		queue_redraw()


## Lässt Welle, Scherben und Licht um `delta_s` Sekunden weiterlaufen.
func advance(delta_s: float) -> void:
	if is_waving():
		_wave_age_s += delta_s
		if _wave_age_s * 1000.0 >= _look.wave_duration_ms:
			_wave_age_s = -1.0
	if is_breaking():
		_break_age_s += delta_s
		if _break_age_s * 1000.0 >= _look.shard_duration_ms:
			_break_age_s = -1.0
	_update_light()
	_refresh_activity()
	queue_redraw()


func is_waving() -> bool:
	return _wave_age_s >= 0.0


func is_breaking() -> bool:
	return _break_age_s >= 0.0


func is_rebuilding() -> bool:
	return _is_shown and _is_rebuilding


## Wie viel der Hülle von unten schon steht (1 = ganz).
func get_built_share() -> float:
	return _fraction if is_rebuilding() else 1.0


## Die Scherben, die gerade fliegen (0 ohne Brechen).
func get_shard_count() -> int:
	return _shard_directions.size() if is_breaking() else 0


## Deckkraft der Linie beim jetzigen Füllstand.
func get_line_alpha() -> float:
	return lerpf(_look.shell_min_alpha, _look.shell_alpha, _fraction) if _look != null else 0.0


## Wie hell Lichtblitz und Licht sind: 1, mit „Blitzen verringern“ `reduced_flash_factor`.
func get_flash_factor_for(is_flashing_reduced: bool, look: BarrierLook) -> float:
	return look.reduced_flash_factor if is_flashing_reduced else 1.0


func _process(delta: float) -> void:
	advance(delta)


func _configure(config: BarrierConfig) -> void:
	_look = config.look
	_accent_color = config.accent_color
	for index in _look.shard_count:
		# Gleichmäßig verteilt, leicht versetzt (fest, ohne Zufall: dieselben Scherben jedes Mal).
		var angle := TAU * index / _look.shard_count + _look.shard_angle_jitter * sin(index * 1.7)
		_shard_directions.append(Vector2.from_angle(angle))
	if _look.break_light_energy > 0.0:
		_light = _build_light()
		add_child(_light)


func _start_break() -> void:
	_break_age_s = 0.0
	_wave_age_s = -1.0
	_flash_factor = get_flash_factor_for(InterfaceService.is_flashing_reduced(), _look)
	AudioService.play(SoundEvent.Id.BARRIER_BROKEN)
	_update_light()


func _refresh_activity() -> void:
	visible = _is_shown or is_breaking()
	set_process(is_waving() or is_breaking())


func _get_flash_share() -> float:
	if not is_breaking():
		return 0.0
	return maxf(0.0, 1.0 - _break_age_s * 1000.0 / _look.break_flash_ms)


func _update_light() -> void:
	if _light == null:
		return
	var flash_share := _get_flash_share()
	_light.enabled = flash_share > 0.0
	_light.energy = _look.break_light_energy * _flash_factor * flash_share


func _draw() -> void:
	if _look == null:
		return
	if _is_shown:
		_draw_shell()
	if is_waving():
		_draw_wave()
	if is_breaking():
		_draw_break()


## Schein und Linie; beim Aufbauen nur der untere Teil bis zum Füllstand und eine helle Kante.
func _draw_shell() -> void:
	var radius := _look.shell_radius
	var width := lerpf(_look.shell_min_width, _look.shell_width, _fraction)
	var line_color := Color(_accent_color, get_line_alpha())
	var glow_color := Color(_accent_color, _look.shell_glow_alpha * _fraction)
	var points := _look.shell_point_count
	if not is_rebuilding():
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, points, glow_color, _look.shell_glow_width)
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, points, line_color, width)
		return
	if _fraction <= 0.0:
		return
	# Unten (Winkel PI/2) beginnt sie; ein Füllstand s hebt die Kante auf y = r * (1 - 2s).
	var edge_level := 1.0 - 2.0 * _fraction
	var half_angle := acos(clampf(edge_level, -1.0, 1.0))
	var start := PI / 2.0 - half_angle
	var end := PI / 2.0 + half_angle
	draw_arc(Vector2.ZERO, radius, start, end, points, glow_color, _look.shell_glow_width)
	draw_arc(Vector2.ZERO, radius, start, end, points, line_color, width)
	var edge_x := radius * sin(half_angle)
	var edge_y := radius * edge_level
	var edge_color := Color(_accent_color, _look.rebuild_edge_alpha)
	draw_line(Vector2(-edge_x, edge_y), Vector2(edge_x, edge_y), edge_color, _look.shell_min_width)


## Ein Ring läuft von der Hülle nach außen und verblasst.
func _draw_wave() -> void:
	var progress := clampf(_wave_age_s * 1000.0 / _look.wave_duration_ms, 0.0, 1.0)
	var radius := _look.shell_radius + _look.wave_spread * ease(progress, 0.5)
	var wave_color := Color(_accent_color, _look.wave_alpha * (1.0 - progress))
	var width := _look.shell_width * (_look.wave_start_width_factor - progress)
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, _look.shell_point_count, wave_color, width)


## Lichtblitz in der Hülle und Scherben, die sich drehend nach außen fliegen und verblassen.
func _draw_break() -> void:
	var progress := clampf(_break_age_s * 1000.0 / _look.shard_duration_ms, 0.0, 1.0)
	var flash_share := _get_flash_share()
	if flash_share > 0.0:
		var flash_alpha := _look.break_flash_alpha * _flash_factor * flash_share
		draw_circle(Vector2.ZERO, _look.shell_radius, Color(_accent_color, flash_alpha))
	var shard_color := Color(_accent_color, 1.0 - progress)
	var distance := _look.shell_radius + _look.shard_speed * _break_age_s
	var length := _look.shard_size * (1.0 - 0.5 * progress)
	for index in _shard_directions.size():
		var direction := _shard_directions[index]
		var center := direction * distance
		var spin := TAU * _look.shard_spin_per_s * _break_age_s + index
		var along := Vector2.from_angle(spin) * length / 2.0
		var across := along.orthogonal() * _look.shard_width_share
		draw_colored_polygon(
			PackedVector2Array([center - along, center + across, center + along, center - across]),
			shard_color
		)


func _build_light() -> PointLight2D:
	var gradient := Gradient.new()
	gradient.set_color(0, Color.WHITE)
	gradient.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(0.5, 0.0)
	texture.width = LIGHT_TEXTURE_SIZE_PX
	texture.height = LIGHT_TEXTURE_SIZE_PX
	var light := PointLight2D.new()
	light.texture = texture
	light.texture_scale = _look.break_light_size / LIGHT_TEXTURE_SIZE_PX
	light.color = _accent_color
	light.enabled = false
	return light
