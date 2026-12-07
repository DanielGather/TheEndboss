class_name WorkbenchShow
extends Control
## Das Schauspiel der Werkbank (PRD Item-Umschmieden 7, Etappe 4), eine Ebene über dem Stück:
## - Neu würfeln: Die alten Affix-Zeilen lösen sich in Glut auf (Shader, Funken steigen), dann
##   setzen sich die neuen einzeln aus Glut zusammen, jede mit einem Lichtschein. Ein hohes Tier
##   bekommt Licht und Funken in der Farbe seines Tiers und einen eigenen Ton. Der Grundwert bleibt
##   stehen.
## - Sockel, Qualität: Licht und Funken um die geänderte Zeile; fällt die Qualität, rieselt Asche.
## Danach bleiben die geänderten Zeilen mit einem leisen Licht markiert, bis `clear_marks` kommt.
##
## Mit „Animationen reduzieren“ steht sofort das Ergebnis da (ohne Funken), mit „Blitzen
## verringern“ ist das Licht schwächer. Die Zeit läuft über `advance` (jedes Bild, in Tests von
## Hand); `skip` springt ans Ende. Die Ebene nimmt keine Maus an. Werte aus der `WorkbenchUiConfig`.

## Das Schauspiel ist zu Ende (auch übersprungen); das Ergebnis steht da.
signal finished
## Die alten Zeilen sind aufgelöst, die neuen beginnen zu erscheinen.
signal reveal_started

## Abschnitte des Schauspiels.
enum Phase { IDLE, DISSOLVE, REVEAL, PULSE, DONE }

const DissolveShader = preload("res://src/features/workbench/workbench_dissolve.gdshader")

## Größe eines Funkens als Anteil des Verlaufsbilds (`GlowTexture.SIZE_PX`).
const SPARK_SCALE: float = 0.14
## So weit reicht das Licht über eine Zeile hinaus (Pixel).
const GLOW_MARGIN_PX: float = 10.0

## Texte, Zeiten, Farben und Partikel.
@export var ui_config: WorkbenchUiConfig

var _phase: Phase = Phase.IDLE
var _elapsed_s: float = 0.0
var _block: GearAffixBlock = null
var _new_lines: Array[GearAffixLine] = []
var _highlights: Array[bool] = []
var _glow_colors: Array[Color] = []
var _pulse_target: Control = null
var _pulse_color: Color = Color.WHITE
var _is_pulse_good: bool = true
var _sounded_rows: Array[int] = []
var _has_sounded_high_tier: bool = false
var _spark_count: int = 0
## Die markierten Zeilen nach dem Ende: Control → Farbe des Lichts.
var _marks: Dictionary[Control, Color] = {}
var _glow_texture: GradientTexture2D = GlowTexture.build(Color.WHITE)
var _additive: CanvasItemMaterial = CanvasItemMaterial.new()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = _additive
	set_process(false)


## Spielt das Neu würfeln: `old_lines` lösen sich auf, `new_lines` erscheinen in `block`.
## `highlights[i]` sagt, ob die neue Zeile i ein hohes Tier ist (0 = Grundwert, nie).
func play_reroll(
	block: GearAffixBlock,
	old_lines: Array[GearAffixLine],
	new_lines: Array[GearAffixLine],
	highlights: Array[bool]
) -> void:
	_finish_silently()
	_block = block
	_pulse_target = null
	_new_lines = new_lines
	_highlights = highlights
	_glow_colors.clear()
	for line in new_lines:
		_glow_colors.append(line.tier_color if line.tier_color.a > 0.0 else ui_config.ember_color)
	_start(Phase.DISSOLVE)
	AudioService.play(SoundEvent.Id.REFORGE_REROLL)
	block.show_lines(old_lines)
	if InterfaceService.is_motion_reduced():
		skip()
		return
	_set_row_materials(1.0)
	_set_dissolve(0.0)
	_spawn_dissolve_sparks.call_deferred()
	set_process(true)


## Spielt ein Aufleuchten um `target` (Sockel, Qualität): Licht und Funken in `color`, oder
## rieselnde Asche, wenn `is_good` falsch ist.
func play_pulse(target: Control, color: Color, is_good: bool, sound: SoundEvent.Id) -> void:
	_finish_silently()
	_pulse_target = target
	_pulse_color = color
	_is_pulse_good = is_good
	_start(Phase.PULSE)
	AudioService.play(sound)
	if InterfaceService.is_motion_reduced():
		skip()
		return
	_spawn_pulse_sparks.call_deferred()
	set_process(true)


## Lässt die Zeit um `seconds` weiterlaufen.
func advance(seconds: float) -> void:
	if not is_running():
		return
	_elapsed_s += seconds
	if _elapsed_s >= get_duration_s():
		skip()
		return
	if _phase == Phase.DISSOLVE and _elapsed_s >= ui_config.dissolve_s:
		_phase = Phase.REVEAL
		_block.show_lines(_new_lines)
		_set_row_materials(1.0)
		reveal_started.emit()
	_apply()


## Springt ans Ende: das Ergebnis steht da, `finished` meldet es.
func skip() -> void:
	if not is_running():
		return
	if _phase == Phase.DISSOLVE or _phase == Phase.REVEAL:
		_block.show_lines(_new_lines)
		_clear_row_materials()
		for row_index in _highlights.size():
			if _highlights[row_index]:
				_sound_high_tier()
		_mark_new_rows()
	elif _pulse_target != null:
		_marks[_pulse_target] = _pulse_color if _is_pulse_good else ui_config.ash_color
	_phase = Phase.DONE
	_elapsed_s = get_duration_s()
	queue_redraw()
	finished.emit()


func is_running() -> bool:
	return _phase in [Phase.DISSOLVE, Phase.REVEAL, Phase.PULSE]


func get_phase() -> Phase:
	return _phase


## Wie lange das laufende Schauspiel dauert (Sekunden).
func get_duration_s() -> float:
	if _phase == Phase.PULSE or (_phase == Phase.DONE and _pulse_target != null):
		return ui_config.pulse_s
	var affix_rows := maxi(_new_lines.size() - 1, 1)
	return (
		ui_config.dissolve_s + ui_config.row_stagger_s * (affix_rows - 1) + ui_config.row_appear_s
	)


## Nimmt die Markierungen der letzten Änderung weg (anderes Stück, neuer Schritt).
func clear_marks() -> void:
	_marks.clear()
	queue_redraw()


## Wie viele Funken das letzte Schauspiel gestreut hat (für Tests).
func get_spark_count() -> int:
	return _spark_count


## Die Stärke von Licht und Glut: 1, mit „Blitzen verringern“ `reduced_flash_factor`.
func get_light_strength() -> float:
	if InterfaceService.is_flashing_reduced():
		return ui_config.reduced_flash_factor
	return 1.0


func _process(delta: float) -> void:
	if is_running():
		advance(delta)
	queue_redraw()
	if not is_running() and _marks.is_empty():
		set_process(false)


func _start(phase: Phase) -> void:
	_phase = phase
	_elapsed_s = 0.0
	_spark_count = 0
	_sounded_rows.clear()
	_has_sounded_high_tier = false
	_marks.clear()


## Beendet ein laufendes Schauspiel ohne Meldung (ein neuer Schritt kommt).
func _finish_silently() -> void:
	if not is_running():
		return
	_phase = Phase.IDLE
	if _block != null:
		_clear_row_materials()
	_pulse_target = null


## Stellt die Zeilen auf den Stand von `_elapsed_s`.
func _apply() -> void:
	if _phase == Phase.DISSOLVE:
		_set_dissolve(_elapsed_s / ui_config.dissolve_s)
	elif _phase == Phase.REVEAL:
		var rows := _block.get_rows()
		for row_index in range(1, rows.size()):
			var appear := _row_appear(row_index)
			_dissolve_of(rows[row_index]).set_shader_parameter(&"progress", 1.0 - appear)
			if appear >= 0.5 and not _sounded_rows.has(row_index):
				_sounded_rows.append(row_index)
				_on_row_peak(row_index, rows[row_index])
	queue_redraw()


## Wie weit die Zeile `row_index` erschienen ist (0 bis 1).
func _row_appear(row_index: int) -> float:
	var start := ui_config.dissolve_s + ui_config.row_stagger_s * (row_index - 1)
	return clampf((_elapsed_s - start) / ui_config.row_appear_s, 0.0, 1.0)


func _on_row_peak(row_index: int, row: Control) -> void:
	if row_index >= _highlights.size() or not _highlights[row_index]:
		return
	_sound_high_tier()
	_spawn_sparks(
		_local_rect(row), _glow_colors[row_index], ui_config.burst_spark_count, 180.0, false
	)


func _sound_high_tier() -> void:
	if _has_sounded_high_tier:
		return
	_has_sounded_high_tier = true
	AudioService.play(SoundEvent.Id.REFORGE_HIGH_TIER)


func _mark_new_rows() -> void:
	var rows := _block.get_rows()
	for row_index in range(1, rows.size()):
		var color := ui_config.ember_color
		if row_index < _highlights.size() and _highlights[row_index]:
			color = _glow_colors[row_index]
		_marks[rows[row_index]] = color
	set_process(true)


func _set_row_materials(start_progress: float) -> void:
	var rows := _block.get_rows()
	for row_index in range(1, rows.size()):
		var dissolve := ShaderMaterial.new()
		dissolve.shader = DissolveShader
		dissolve.set_shader_parameter(&"progress", start_progress)
		dissolve.set_shader_parameter(&"edge_color", ui_config.ember_color)
		dissolve.set_shader_parameter(&"glow", get_light_strength())
		rows[row_index].material = dissolve
		for part in rows[row_index].get_children():
			(part as CanvasItem).use_parent_material = true


func _set_dissolve(progress: float) -> void:
	var rows := _block.get_rows()
	for row_index in range(1, rows.size()):
		_dissolve_of(rows[row_index]).set_shader_parameter(&"progress", progress)


func _clear_row_materials() -> void:
	for row in _block.get_rows():
		row.material = null


func _dissolve_of(row: Control) -> ShaderMaterial:
	return row.material as ShaderMaterial


func _spawn_dissolve_sparks() -> void:
	if _block == null or _phase != Phase.DISSOLVE:
		return
	var rows := _block.get_rows()
	for row_index in range(1, rows.size()):
		_spawn_sparks(
			_local_rect(rows[row_index]),
			ui_config.ember_color,
			ui_config.dissolve_spark_count,
			50.0,
			false
		)


func _spawn_pulse_sparks() -> void:
	if _pulse_target == null or _phase != Phase.PULSE:
		return
	var color := _pulse_color if _is_pulse_good else ui_config.ash_color
	_spawn_sparks(
		_local_rect(_pulse_target),
		color,
		ui_config.burst_spark_count,
		180.0 if _is_pulse_good else 30.0,
		not _is_pulse_good
	)


## Streut Funken (oder Asche, `is_falling`) aus `rect`; nach oben in einem Fächer von `spread_deg`.
func _spawn_sparks(
	rect: Rect2, color: Color, amount: int, spread_deg: float, is_falling: bool
) -> void:
	if amount <= 0 or InterfaceService.is_motion_reduced():
		return
	var sparks := CPUParticles2D.new()
	sparks.one_shot = true
	sparks.explosiveness = 0.85
	sparks.amount = amount
	sparks.lifetime = ui_config.spark_lifetime_s
	sparks.texture = _glow_texture
	sparks.material = _additive if not is_falling else null
	sparks.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	sparks.emission_rect_extents = rect.size / 2.0
	sparks.position = rect.get_center()
	sparks.direction = Vector2.DOWN if is_falling else Vector2.UP
	sparks.spread = spread_deg / 2.0
	sparks.initial_velocity_min = ui_config.spark_speed_px * (0.15 if is_falling else 0.45)
	sparks.initial_velocity_max = ui_config.spark_speed_px * (0.35 if is_falling else 1.0)
	sparks.gravity = Vector2(0.0, ui_config.spark_gravity_px * (0.4 if is_falling else -0.2))
	sparks.scale_amount_min = SPARK_SCALE * 0.5
	sparks.scale_amount_max = SPARK_SCALE
	var fade := Gradient.new()
	var bright := color
	bright.a = get_light_strength() if not is_falling else 0.8
	var clear := color
	clear.a = 0.0
	fade.set_color(0, bright)
	fade.set_color(1, clear)
	sparks.color_ramp = fade
	sparks.finished.connect(sparks.queue_free)
	add_child(sparks)
	sparks.emitting = true
	_spark_count += amount


## Das Rechteck eines Controls in den Koordinaten dieser Ebene.
func _local_rect(control: Control) -> Rect2:
	return Rect2(control.global_position - global_position, control.size)


## Licht: ein weicher Schein hinter neuen oder geänderten Zeilen, beim Erscheinen hell.
func _draw() -> void:
	var strength := get_light_strength()
	for marked in _marks:
		if is_instance_valid(marked) and marked.is_visible_in_tree():
			_draw_glow(_local_rect(marked), _marks[marked], ui_config.new_row_glow_alpha * strength)
	if _phase == Phase.REVEAL:
		var rows := _block.get_rows()
		for row_index in range(1, mini(rows.size(), _glow_colors.size())):
			var appear := _row_appear(row_index)
			var is_high := row_index < _highlights.size() and _highlights[row_index]
			var peak := (0.9 if is_high else 0.5) * sin(PI * appear)
			var color := _glow_colors[row_index] if is_high else ui_config.ember_color
			_draw_glow(_local_rect(rows[row_index]), color, peak * strength)
	elif _phase == Phase.PULSE and _pulse_target != null:
		var share := clampf(_elapsed_s / ui_config.pulse_s, 0.0, 1.0)
		var color := _pulse_color if _is_pulse_good else ui_config.ash_color
		_draw_glow(_local_rect(_pulse_target), color, 0.9 * sin(PI * share) * strength)


func _draw_glow(rect: Rect2, color: Color, alpha: float) -> void:
	if alpha <= 0.0 or rect.size.x <= 0.0:
		return
	var glow_color := color
	glow_color.a = alpha
	draw_texture_rect(_glow_texture, rect.grow(GLOW_MARGIN_PX), false, glow_color)
