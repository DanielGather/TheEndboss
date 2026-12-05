class_name RuneCorruptionShow
extends Control
## Die Bühne im Fenster „Schwarzglut“ (PRD Barriere/Schwarzglut/Verderben 6.7, Etappe 9): Sie zeigt
## die gewählte Rune groß mit ihrer Stufe und spielt den Moment des Verderbens als kleines
## Schauspiel (rund 2 s): Schwarzglut fließt in die Rune, Risse laufen über das Bild (Shader), das
## Bild pulsiert, dann je Ausgang ein eigenes Ende – Bonus: die Risse füllen sich mit der Farbe des
## Bonus; Überladen: die Rune glüht weiß auf, die Stufenzahl springt; Umformung: das Zeichen
## zerfließt und setzt sich neu; Nichts: die Glut erlischt; Zerbricht: die Rune zerspringt, Scherben
## fallen aus dem Fenster. Ein Klick (oder `skip`) springt ans Ende; mit „Animationen reduzieren“
## steht sofort das Ergebnis da, mit „Blitzen verringern“ glüht das Überladen nur schwach.
##
## Sie kennt den `GameState` nicht: Das Fenster gibt ihr Rune und Wurf (`RuneCorruptionRoll`).
## Die Zeit läuft über `advance` (jedes Bild, in Tests von Hand). Werte aus der
## `RuneCorruptionUiConfig`.

## Das Schauspiel ist zu Ende (auch übersprungen); das Ergebnis steht da.
signal finished

## Abschnitte des Schauspiels.
enum Phase { IDLE, INFLOW, CRACK, PULSE, FINALE, DONE }

const SHARD_POINTS: int = 3

## Texte, Zeiten und Farben.
@export var ui_config: RuneCorruptionUiConfig

var _before_item: ItemDef = null
var _after_item: ItemDef = null
var _bonus: CorruptionBonusDef = null
var _roll: RuneCorruptionRoll = null
var _elapsed_s: float = 0.0
var _is_running: bool = false
var _has_sounded_finale: bool = false
var _before_icon: RuneIcon = RuneIcon.new()
var _after_icon: RuneIcon = RuneIcon.new()
var _cracks: ColorRect = ColorRect.new()
var _overlay: Control = Control.new()
var _level_label: Label = Label.new()


func _ready() -> void:
	custom_minimum_size = Vector2.ONE * ui_config.stage_size_px
	mouse_filter = Control.MOUSE_FILTER_STOP
	for icon: RuneIcon in [_before_icon, _after_icon]:
		add_child(icon)
	_cracks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cracks.color = Color.WHITE
	_cracks.material = CorruptedRuneMark.create_cracks_material(ui_config.ember_color, 0.0, false)
	add_child(_cracks)
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.draw.connect(_draw_overlay)
	add_child(_overlay)
	_level_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_level_label.theme_type_variation = &"SectionHeadingLabel"
	_level_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_level_label)
	_level_label.text = ui_config.stage_level_format.format({"level": "1"})
	custom_minimum_size.y += _level_label.get_combined_minimum_size().y
	resized.connect(_place_parts)
	set_process(false)
	_apply()


## Zeigt diese Rune ruhig (`null` = keine; eine verderbte mit dem Zeichen von `bonus`). Ein
## laufendes Schauspiel endet ohne Meldung.
func show_rune(item: ItemDef, bonus: CorruptionBonusDef = null) -> void:
	_is_running = false
	set_process(false)
	_roll = null
	_before_item = item
	_after_item = null
	_bonus = bonus
	_elapsed_s = 0.0
	_apply()


## Spielt das Verderben von `before_item` mit diesem Wurf: danach liegt `after_item` da (`null`,
## wenn sie zerbrach), `bonus` ist der gewürfelte Zusatzbonus (`null` = keiner).
func play(
	before_item: ItemDef, rolled: RuneCorruptionRoll, after_item: ItemDef, bonus: CorruptionBonusDef
) -> void:
	_before_item = before_item
	_after_item = after_item
	_bonus = bonus
	_roll = rolled
	_elapsed_s = 0.0
	_has_sounded_finale = false
	_is_running = true
	AudioService.play(SoundEvent.Id.RUNE_CORRUPTION_START)
	if InterfaceService.is_motion_reduced():
		skip()
		return
	set_process(true)
	_apply()


## Lässt die Zeit um `seconds` weiterlaufen.
func advance(seconds: float) -> void:
	if not _is_running:
		return
	_elapsed_s += seconds
	if get_phase() == Phase.FINALE:
		_sound_finale()
	if _elapsed_s >= ui_config.get_show_duration_s():
		skip()
		return
	_apply()


## Springt ans Ende: das Ergebnis steht da, `finished` meldet es.
func skip() -> void:
	if not _is_running:
		return
	_sound_finale()
	_is_running = false
	set_process(false)
	_elapsed_s = ui_config.get_show_duration_s()
	_apply()
	finished.emit()


func is_running() -> bool:
	return _is_running


## Der Abschnitt, in dem das Schauspiel gerade steht.
func get_phase() -> Phase:
	if _roll == null:
		return Phase.IDLE
	if not _is_running:
		return Phase.DONE
	var edges: Array[float] = [
		ui_config.inflow_s,
		ui_config.inflow_s + ui_config.crack_s,
		ui_config.inflow_s + ui_config.crack_s + ui_config.pulse_s,
	]
	var phases: Array[Phase] = [Phase.INFLOW, Phase.CRACK, Phase.PULSE]
	for index in edges.size():
		if _elapsed_s < edges[index]:
			return phases[index]
	return Phase.FINALE


## Die Rune, die gerade zu sehen ist (für Tests): vor dem Ende die alte, danach die neue (`null`
## nach dem Zerbrechen).
func get_shown_item() -> ItemDef:
	if get_phase() == Phase.DONE:
		return _after_item
	return _before_item


## Der Text unter der Rune (Stufe).
func get_level_text() -> String:
	return _level_label.text


func _process(delta: float) -> void:
	advance(delta)


func _gui_input(event: InputEvent) -> void:
	var mouse_event := event as InputEventMouseButton
	if _is_running and mouse_event != null and mouse_event.pressed:
		accept_event()
		skip()


func _sound_finale() -> void:
	if _has_sounded_finale or _roll == null:
		return
	_has_sounded_finale = true
	var sounds: Dictionary[RuneCorruption.Result, SoundEvent.Id] = {
		RuneCorruption.Result.BONUS: SoundEvent.Id.RUNE_CORRUPTION_BONUS,
		RuneCorruption.Result.OVERLOAD: SoundEvent.Id.RUNE_CORRUPTION_OVERLOAD,
		RuneCorruption.Result.TRANSFORM: SoundEvent.Id.RUNE_CORRUPTION_TRANSFORM,
		RuneCorruption.Result.NOTHING: SoundEvent.Id.RUNE_CORRUPTION_NOTHING,
		RuneCorruption.Result.SHATTER: SoundEvent.Id.RUNE_CORRUPTION_SHATTER,
	}
	AudioService.play(sounds[_roll.result])


## Der Platz der Rune: ein Quadrat oben in der Mitte, darunter die Stufe.
func _rune_rect() -> Rect2:
	var edge := minf(size.x, ui_config.stage_size_px)
	return Rect2(Vector2((size.x - edge) / 2.0, 0.0), Vector2(edge, edge))


func _place_parts() -> void:
	var rune_rect := _rune_rect()
	for icon: RuneIcon in [_before_icon, _after_icon]:
		icon.position = rune_rect.position
		icon.pivot_offset = rune_rect.size / 2.0
	_cracks.position = rune_rect.position
	_cracks.size = rune_rect.size
	_cracks.pivot_offset = rune_rect.size / 2.0
	_overlay.position = Vector2.ZERO
	_overlay.size = size
	_level_label.position = Vector2(0.0, rune_rect.end.y)
	_level_label.size = Vector2(size.x, _level_label.get_combined_minimum_size().y)
	_apply()


## Stellt alles auf den Stand von `_elapsed_s`.
func _apply() -> void:
	if not is_node_ready():
		return
	var edge := _rune_rect().size.x
	var phase := get_phase()
	var is_done := phase == Phase.DONE or phase == Phase.IDLE
	var shown_before := _before_item if not is_done or _roll == null else _after_item
	var before_bonus := _bonus if _roll == null or is_done else null
	_before_icon.visible = shown_before != null
	if shown_before != null:
		_before_icon.show_rune(shown_before, edge, before_bonus)
	_after_icon.visible = false
	_before_icon.scale = Vector2.ONE
	_before_icon.modulate = Color.WHITE
	_level_label.scale = Vector2.ONE
	_cracks.visible = false
	_level_label.text = _describe_level(shown_before)
	if not is_done:
		_apply_running(edge)
	_overlay.queue_redraw()


func _describe_level(item: ItemDef) -> String:
	if item == null:
		return ""
	var level := 0
	if item is CorruptedRuneItemDef:
		level = (item as CorruptedRuneItemDef).level
	elif item is RuneItemDef:
		level = (item as RuneItemDef).level
	return ui_config.stage_level_format.format({"level": str(level)})


## Die Teile während des Schauspiels.
func _apply_running(edge: float) -> void:
	var crack_progress := clampf((_elapsed_s - ui_config.inflow_s) / ui_config.crack_s, 0.0, 1.0)
	var pulse_start := ui_config.inflow_s + ui_config.crack_s
	var pulse_progress := clampf((_elapsed_s - pulse_start) / ui_config.pulse_s, 0.0, 1.0)
	var finale := _finale_progress()
	var pulse := 1.0 + (ui_config.pulse_scale - 1.0) * sin(PI * pulse_progress)
	_before_icon.scale = Vector2.ONE * pulse
	_cracks.scale = _before_icon.scale
	_cracks.visible = crack_progress > 0.0
	var cracks := _cracks.material as ShaderMaterial
	cracks.set_shader_parameter(&"progress", crack_progress)
	cracks.set_shader_parameter(&"intensity", 1.0)
	cracks.set_shader_parameter(&"crack_color", ui_config.ember_color)
	if finale > 0.0:
		_apply_finale(finale, edge, cracks)


func _finale_progress() -> float:
	var start := ui_config.inflow_s + ui_config.crack_s + ui_config.pulse_s
	return clampf((_elapsed_s - start) / ui_config.finale_s, 0.0, 1.0)


## Das Ende je Ausgang (`progress` 0 bis 1).
func _apply_finale(progress: float, edge: float, cracks: ShaderMaterial) -> void:
	match _roll.result:
		RuneCorruption.Result.BONUS:
			var bonus_color := _bonus.accent_color if _bonus != null else ui_config.crack_color
			cracks.set_shader_parameter(
				&"crack_color", ui_config.ember_color.lerp(bonus_color, progress)
			)
			cracks.set_shader_parameter(&"intensity", 1.0 + 0.8 * sin(PI * progress))
		RuneCorruption.Result.OVERLOAD:
			var glow := 0.35 if InterfaceService.is_flashing_reduced() else 1.0
			_before_icon.modulate = Color.WHITE.lerp(
				ui_config.overload_glow_color * (1.0 + glow), sin(PI * progress)
			)
			cracks.set_shader_parameter(
				&"crack_color", ui_config.ember_color.lerp(ui_config.overload_glow_color, progress)
			)
			if progress >= 0.5:
				# Die Stufenzahl springt: neue Zahl, kurz groß.
				_level_label.text = _describe_level(_after_item)
				_level_label.pivot_offset = _level_label.size / 2.0
				_level_label.scale = Vector2.ONE * (1.0 + 0.45 * sin(PI * (progress - 0.5) * 2.0))
		RuneCorruption.Result.TRANSFORM:
			_before_icon.modulate.a = 1.0 - minf(1.0, progress * 2.0)
			_before_icon.scale = Vector2.ONE * (1.0 + 0.25 * progress)
			cracks.set_shader_parameter(&"intensity", 1.0 - progress)
			_after_icon.visible = _after_item != null and progress > 0.4
			if _after_icon.visible:
				_after_icon.show_rune(_after_item, edge, null)
				_after_icon.modulate.a = (progress - 0.4) / 0.6
				_after_icon.scale = Vector2.ONE * (0.8 + 0.2 * progress)
		RuneCorruption.Result.NOTHING:
			cracks.set_shader_parameter(
				&"crack_color", ui_config.ember_color.lerp(ui_config.ash_color, progress)
			)
			cracks.set_shader_parameter(&"intensity", 1.0 - 0.75 * progress)
		RuneCorruption.Result.SHATTER:
			_before_icon.visible = false
			_cracks.visible = false


## Fließende Glut (vor den Rissen) und fallende Scherben (beim Zerbrechen), ohne Zufall.
func _draw_overlay() -> void:
	if not _is_running:
		return
	var rune_rect := _rune_rect()
	var center := rune_rect.get_center()
	var edge := rune_rect.size.x
	var inflow := clampf(_elapsed_s / ui_config.inflow_s, 0.0, 1.0)
	if inflow < 1.0:
		for spark_index in ui_config.inflow_spark_count:
			var share := float(spark_index) / ui_config.inflow_spark_count
			var angle := TAU * share + inflow * 2.2
			var travel := ease(clampf(inflow * 1.3 - share * 0.3, 0.0, 1.0), 2.2)
			var radius := edge * (0.95 - 0.95 * travel)
			var spark_color := ui_config.ember_color
			spark_color.a = 0.9 * (1.0 - travel * 0.6)
			_overlay.draw_circle(
				center + Vector2.from_angle(angle) * radius, edge * 0.035, spark_color
			)
	if _roll.result != RuneCorruption.Result.SHATTER or _finale_progress() <= 0.0:
		return
	var fall := _finale_progress()
	for shard_index in ui_config.shard_count:
		var angle := TAU * shard_index / ui_config.shard_count + 0.3
		var direction := Vector2.from_angle(angle)
		var start := center + direction * edge * 0.2
		var drift := direction * edge * 0.6 * fall
		var drop := Vector2(0.0, ui_config.shard_fall_px * fall * fall)
		var piece_center := start + drift + drop
		var spin := angle + fall * (3.0 + shard_index % 3)
		var piece := PackedVector2Array()
		for point_index in SHARD_POINTS:
			var corner := Vector2.from_angle(spin + TAU * point_index / SHARD_POINTS)
			piece.append(piece_center + corner * edge * (0.08 + 0.03 * (shard_index % 3)))
		var shard_color := _before_item.color if _before_item != null else ui_config.frame_color
		shard_color.a = 1.0 - fall * 0.7
		_overlay.draw_colored_polygon(piece, shard_color)
		_overlay.draw_polyline(piece + PackedVector2Array([piece[0]]), ui_config.ember_color, 1.5)
