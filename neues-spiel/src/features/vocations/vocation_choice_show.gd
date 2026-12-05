class_name VocationChoiceShow
extends Control
## Der Wahl-Moment (PRD Berufungen und Passivbaum 4.5): Die gewählte Karte tritt vor und wächst, die
## anderen verblassen, hinter ihr flammt ein Licht in der Akzentfarbe auf, Funken in Akzent- und
## Zweitfarbe sprühen, der Hintergrund nimmt die Akzentfarbe an, ein Ton erklingt. Ein Klick (oder
## `skip`) springt ans Ende; mit „Animationen reduzieren“ steht sofort das Ende da, mit „Blitzen
## verringern“ ist das Licht schwach. Liegt als Schicht über dem ganzen Fenster.
##
## Kennt den `GameState` nicht. Die Zeit läuft über `advance` (jedes Bild, in Tests von Hand).
## Funken kommen aus einem eigenen Zufall mit festem Startwert (nur Optik). Sie starten am Rand
## der Karte und fliegen nach außen, über der Karte wird keiner gezeichnet: Name und Text bleiben
## frei. Die Karte wächst von ihrer Oberkante aus nach unten und zur Seite, so deckt sie die
## Unterzeile über ihr nicht zu (Nachbesserung 4).

## Der Moment ist zu Ende (auch übersprungen).
signal finished

const SPARK_SEED: int = 4711
## Drehpunkt der wachsenden Karte (Anteil ihrer Größe): Mitte der Oberkante.
const GROW_PIVOT_RATIO: Vector2 = Vector2(0.5, 0.0)

@export var ui_config: VocationUiConfig

var _card: Control = null
## Drehpunkt der Karte vor dem Moment (danach wieder gesetzt, für ihr Hover-Wachsen).
var _card_pivot_ratio: Vector2 = Vector2.ZERO
var _others: Array[Control] = []
var _vocation: VocationDef = null
var _backdrop: ShaderMaterial = null
var _elapsed_s: float = 0.0
var _is_running: bool = false
var _sparks: Array[Dictionary] = []
var _light: Texture2D = null
var _flash_strength: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(false)


## Spielt den Moment für diese Karte; `others` verblassen, `backdrop` (darf null sein) nimmt die
## Akzentfarbe an.
func play(
	card: Control, others: Array[Control], vocation: VocationDef, backdrop: ShaderMaterial
) -> void:
	_card = card
	_card_pivot_ratio = card.pivot_offset_ratio
	card.pivot_offset_ratio = GROW_PIVOT_RATIO
	_others = others
	_vocation = vocation
	_backdrop = backdrop
	_elapsed_s = 0.0
	_is_running = true
	_light = GlowTexture.build(vocation.accent_color)
	_flash_strength = (
		ui_config.reduced_flash_strength
		if InterfaceService.is_flashing_reduced()
		else ui_config.flash_strength
	)
	_spawn_sparks()
	mouse_filter = Control.MOUSE_FILTER_STOP
	AudioService.play(ui_config.chosen_sound)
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
	if _elapsed_s >= ui_config.show_duration_s:
		skip()
		return
	_apply()


## Springt ans Ende: Karte vorn, andere verblasst, Hintergrund in der Akzentfarbe; `finished`.
func skip() -> void:
	if not _is_running:
		return
	_is_running = false
	set_process(false)
	_elapsed_s = ui_config.show_duration_s
	_apply()
	if is_instance_valid(_card):
		_card.pivot_offset_ratio = _card_pivot_ratio
	_sparks.clear()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	queue_redraw()
	finished.emit()


func is_running() -> bool:
	return _is_running


func _process(delta: float) -> void:
	advance(delta)


func _gui_input(event: InputEvent) -> void:
	var mouse_event := event as InputEventMouseButton
	if _is_running and mouse_event != null and mouse_event.pressed:
		accept_event()
		skip()


## Setzt Karte, andere Karten und Hintergrund auf den Stand der Zeit.
func _apply() -> void:
	var rise := clampf(_elapsed_s / ui_config.rise_s, 0.0, 1.0)
	var eased := ease(rise, -2.0)
	if is_instance_valid(_card):
		_card.scale = Vector2.ONE * lerpf(1.0, ui_config.chosen_card_scale, eased)
	for other in _others:
		if is_instance_valid(other):
			other.modulate.a = lerpf(1.0, ui_config.faded_alpha, eased)
	if _backdrop != null:
		_backdrop.set_shader_parameter(&"tint_color", _vocation.accent_color)
		_backdrop.set_shader_parameter(&"glow_color", _vocation.glow_color)
		_backdrop.set_shader_parameter(
			&"tint_strength", clampf(_elapsed_s / ui_config.show_duration_s * 1.6, 0.0, 1.0)
		)
	queue_redraw()


func _spawn_sparks() -> void:
	_sparks.clear()
	var random := RandomNumberGenerator.new()
	random.seed = SPARK_SEED
	for index in ui_config.spark_count:
		var angle := random.randf_range(-PI, PI)
		var speed := ui_config.spark_speed_px * random.randf_range(0.35, 1.0)
		(
			_sparks
			. append(
				{
					"direction": Vector2(cos(angle), sin(angle)),
					"speed": speed,
					"delay": random.randf_range(0.0, 0.35),
					"size": random.randf_range(1.5, 4.5),
					"glow": random.randf() < 0.5,
				}
			)
		)


## Wo die Funken gerade sind (in eigenen Koordinaten), ohne die über der Karte. Leer, solange der
## Moment nicht läuft.
func get_spark_places() -> Array[Vector2]:
	var places: Array[Vector2] = []
	if not _is_running or not is_instance_valid(_card):
		return places
	var card_rect := _card_rect()
	for spark in _sparks:
		var age := _spark_age(spark)
		if age <= 0.0 or age >= ui_config.spark_life_s:
			continue
		var place := _spark_place(spark, age, card_rect)
		if not card_rect.has_point(place):
			places.append(place)
	return places


## Ein Funke startet am Rand der Karte in seiner Richtung und fliegt nach außen, mit leichtem
## Auftrieb.
func _spark_place(spark: Dictionary, age: float, card_rect: Rect2) -> Vector2:
	var direction: Vector2 = spark["direction"]
	var half := card_rect.size / 2.0
	var to_edge := minf(
		half.x / maxf(absf(direction.x), 0.001), half.y / maxf(absf(direction.y), 0.001)
	)
	var start := card_rect.get_center() + direction * to_edge
	return start + direction * float(spark["speed"]) * age + Vector2(0.0, -40.0) * age * age


## Die Karte in eigenen Koordinaten, mit ihrer Vergrößerung.
func _card_rect() -> Rect2:
	var card_rect := _card.get_global_rect()
	card_rect.position -= get_global_rect().position
	return card_rect


func _spark_age(spark: Dictionary) -> float:
	return _elapsed_s - ui_config.rise_s * 0.5 - float(spark["delay"])


## Licht hinter der Karte und die Funken (keiner über der Karte).
func _draw() -> void:
	if not _is_running or not is_instance_valid(_card):
		return
	var card_rect := _card_rect()
	var origin := card_rect.get_center()
	var after_rise := maxf(_elapsed_s - ui_config.rise_s * 0.6, 0.0)
	var flash := _flash_strength * clampf(1.0 - after_rise / ui_config.show_duration_s, 0.0, 1.0)
	flash *= clampf(_elapsed_s / (ui_config.rise_s * 0.6), 0.0, 1.0)
	var light_size := Vector2.ONE * ui_config.light_radius_px * 2.0
	draw_texture_rect(
		_light, Rect2(origin - light_size / 2.0, light_size), false, Color(1, 1, 1, flash)
	)
	for spark in _sparks:
		var age := _spark_age(spark)
		if age <= 0.0 or age >= ui_config.spark_life_s:
			continue
		var place := _spark_place(spark, age, card_rect)
		if card_rect.has_point(place):
			continue
		var fade := 1.0 - age / ui_config.spark_life_s
		var color := _vocation.glow_color if bool(spark["glow"]) else _vocation.accent_color
		draw_circle(place, float(spark["size"]), Color(color, fade))
