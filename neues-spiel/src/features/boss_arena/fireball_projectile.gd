class_name FireballProjectile
extends Node2D
## Ein fliegender Feuerball in der Szene (`FireballFlight` in wizardFireball.visuals.ts in TheIdle):
## ein `AnimatedSprite2D` mit dem Flug-Clip der `FireballSpriteConfig`, in Flugrichtung gedreht und
## nie gespiegelt (der Schweif zeigt immer nach hinten). `position` ist der Flugkopf; das Bild hängt
## mit seinem Drehpunkt daran.
##
## Die Szene führt nur aus: Wo der Feuerball ist und was er trifft, entscheidet die Domain
## (`FireballFlight`); das Geschoss folgt ihr (`sync_to_flight`). Gedreht wird die Wurzel, skaliert
## das Bild; der Trefferkreis des Debug-Overlays hängt an der Wurzel und bleibt deshalb unabhängig
## von der Größe des Sprites (Regel 8). Mit `FireballSpriteConfig.use_effect_look` zeigt statt des
## Sprites ein `FireballEffectView` den Feuerball (Kern, Glühen, Funkenspur; Sonnenfeuer mit
## Strahlenkranz). In Frost oder Blitz (PRD Elemente und Zustände 6.5) kommt die Form des Elements
## dazu (`ElementProjectileDetail`: Kristallsplitter bzw. Entladungen). Mit Abpraller oder
## Zielsuche zeigt es Funke und Schweif (`ProjectileCourseMarks`, Etappe 10). Eine Frostlanze zeigt
## statt des Feuerballs ihren Eiskristall (`FrostLanceShape`, PRD Zauber, Auslöser, Runenwörter).

## Wie fein der Trefferkreis gezeichnet wird (Zahl der Streckenstücke; reine Zeichen-Auflösung).
const ARC_POINT_COUNT: int = 32

## Der Feuerball der Domain, dem dieses Geschoss folgt (Position, Richtung, Schaden).
var flight: FireballFlight = null

var _sprite_frames: SpriteFrames = null
var _config: FireballSpriteConfig = null
var _hit_radius: float = 0.0
var _is_debug_visible: bool = false
## Das Aussehen des Elements (Frost, Blitz) für die Form um den Kern; `null` = Feuer wie heute.
var _element_look: ElementLook = null
## Funke am Abprallpunkt und Schweif der Zielsuche; `null` ohne diese Runen.
var _course_marks: ProjectileCourseMarks = null
## Ohne Funkenspur und Element-Verzierung (viele Geschosse in der Luft, PRD
## Barriere/Schwarzglut/Verderben 6.3)?
var _is_simple: bool = false
## Der Eiskristall der Frostlanze (PRD Zauber, Auslöser, Runenwörter 4.10); `null` beim Feuerball.
var _lance: FrostLanceShape = null
var _lance_look: FrostLanceLook = null

@onready var _sprite: AnimatedSprite2D = %Sprite


## Gibt dem Geschoss, was es zum Zeigen braucht. Wird vor dem Einhängen aufgerufen; angewendet wird
## es in `_ready()`. `is_simple`: ohne Funkenspur und Element-Verzierung.
func setup(
	new_flight: FireballFlight,
	shared_frames: SpriteFrames,
	sprite_config: FireballSpriteConfig,
	hit_radius: float,
	element_look: ElementLook = null,
	is_simple: bool = false
) -> void:
	flight = new_flight
	_sprite_frames = shared_frames
	_config = sprite_config
	_hit_radius = hit_radius
	_element_look = element_look
	_is_simple = is_simple


func _ready() -> void:
	_sprite.sprite_frames = _sprite_frames
	# Das Bild hängt mit seinem Drehpunkt (dem Flugkopf) an der Position, die Skalierung wirkt um ihn.
	_sprite.offset = -_config.pivot_px
	_sprite.scale = Vector2.ONE * _config.flight_scale * flight.visual_scale
	_sprite.modulate = Color(
		flight.visual_brightness, flight.visual_brightness, flight.visual_brightness
	)
	rotation = flight.velocity.angle() + deg_to_rad(_config.flight_rotation_offset_deg)
	position = flight.position
	_course_marks = ProjectileCourseMarks.create_for(flight, _config.course_look, _course_colors())
	if _course_marks != null:
		add_child(_course_marks)
		_course_marks.record(flight, global_position)
	var lance_look := _get_lance_look()
	if lance_look != null:
		_sprite.visible = false
		var forward := -deg_to_rad(_config.flight_rotation_offset_deg)
		_lance_look = lance_look
		_lance = FrostLanceShape.create(lance_look, forward, flight.visual_scale, _is_simple)
		_bend_into_fan()
		add_child(_lance)
		_lance.record(global_position, flight.traveled_px)
		return
	if _config.use_effect_look:
		_sprite.visible = false
		var is_sunfire := flight.talents != null and flight.talents.pierces_all
		add_child(
			FireballEffectView.create(
				_config.effect_look,
				flight.visual_scale,
				flight.visual_brightness,
				is_sunfire,
				not _is_simple
			)
		)
		var has_detail := (
			_element_look != null and _element_look.projectile_detail != ElementLook.Detail.NONE
		)
		if has_detail and not _is_simple:
			add_child(ElementProjectileDetail.create(_element_look, flight.visual_scale))
		return
	_sprite.play(FireballSpriteConfig.FLIGHT_CLIP_NAME)


## Setzt das Geschoss auf Position und Richtung des Feuerballs der Domain (die Richtung ändert sich
## nur auf dem Rückweg des Bumerangs im Dungeon).
func sync_to_flight() -> void:
	position = flight.position
	rotation = flight.velocity.angle() + deg_to_rad(_config.flight_rotation_offset_deg)
	scale = Vector2.ONE * flight.get_size_growth()
	_bend_into_fan()
	if _course_marks != null:
		_course_marks.record(flight, global_position)
	if _lance != null:
		_lance.record(global_position, flight.traveled_px)


## Eisspeer-Fächer (PRD Talentbäume der Zauber 8, Etappe 13a): Die äußeren Lanzen fliegen im Bogen
## zu ihrer Seite und laufen am Ziel (Entfernung beim Wurf) mit den anderen zusammen. Nur das Bild:
## Getroffen wird auf der geraden Bahn der Domain, darum ist der Bogen flach (`fan_arc_px`).
func _bend_into_fan() -> void:
	var mark := flight.lance
	if _lance_look == null or mark == null or mark.fan == null or is_zero_approx(mark.fan_side):
		return
	var reach := mark.fan.reach_px if mark.fan.reach_px > 0.0 else _lance_look.fan_default_reach_px
	var share := flight.traveled_px / reach
	if share >= 1.0:
		return
	var width := (
		minf(_lance_look.fan_arc_px, reach * _lance_look.fan_arc_reach_share) * mark.fan_side
	)
	var across := flight.velocity.normalized().rotated(PI / 2.0)
	position += across * width * sin(PI * share)
	rotation += atan(width * PI / reach * cos(PI * share))


## Zeigt das Geschoss die Frostlanze (statt des Feuerballs)?
func is_lance_shown() -> bool:
	return _lance != null


## Das Aussehen der Frostlanze, wenn dieses Geschoss eine ist (der zweite Feuerball des
## Zwillingsfeuers bleibt ein Feuerball); sonst `null`.
func _get_lance_look() -> FrostLanceLook:
	var content := GameState.game_content
	if not flight.is_lance or flight.is_twin or content == null or content.dungeon == null:
		return null
	var lance := content.dungeon.abilities.frost_lance
	return lance.look if lance != null else null


## Funke und Schweif des Geschosses in seinen Farben: Einschlag und Schweif seines Aussehens (auch
## in Frost oder Blitz), ohne eigenes Aussehen die Ersatzfarbe der Config.
func _course_colors() -> Array[Color]:
	var effect_look := _config.effect_look
	if effect_look != null:
		return [
			effect_look.impact_color, effect_look.trail_start_color, effect_look.trail_end_color
		]
	var course_look := _config.course_look
	var fallback := course_look.fallback_color if course_look != null else Color.WHITE
	return [fallback, fallback, Color(fallback, 0.0)]


## Der Radius des Trefferkreises (Arena-Einheiten), unabhängig von der Größe des Sprites.
func get_hit_radius() -> float:
	return _hit_radius


## Zeigt den Trefferkreis (Action `debug_toggle`, nur im Debug-Build).
func set_debug_visible(should_show: bool) -> void:
	_is_debug_visible = should_show
	queue_redraw()


func is_debug_visible() -> bool:
	return _is_debug_visible


func _draw() -> void:
	if not _is_debug_visible:
		return
	draw_arc(
		Vector2.ZERO,
		_hit_radius,
		0.0,
		TAU,
		ARC_POINT_COUNT,
		_config.debug_hitbox_color,
		_config.debug_line_width_px,
		true
	)
