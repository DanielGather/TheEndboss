class_name UnlockedAbilityViews
extends UnlockedAbilitiesDisplay
## Die Ansichten der freigeschalteten Fähigkeiten in der Welt: Feuerwelle, Flammenmantel,
## Meteorschauer und Feuersturm zeigen, was `UnlockedAbilities` in einem Bild entscheidet; in einem
## anderen Element als Feuer mit dessen Optik (`use_form_look`).

var _firewave_view: FirewaveView
var _flame_cloak_view: FlameCloakView
var _meteor_shower_view: MeteorShowerView
var _firestorm_view: FirestormView


static func create(
	firewave_view: FirewaveView,
	flame_cloak_view: FlameCloakView,
	meteor_shower_view: MeteorShowerView,
	firestorm_view: FirestormView
) -> UnlockedAbilityViews:
	var views := UnlockedAbilityViews.new()
	views._firewave_view = firewave_view
	views._flame_cloak_view = flame_cloak_view
	views._meteor_shower_view = meteor_shower_view
	views._firestorm_view = firestorm_view
	return views


func use_form_look(look: FormElementLook) -> void:
	_firewave_view.use_look(look)
	_flame_cloak_view.use_look(look)
	_meteor_shower_view.use_look(look)
	_firestorm_view.use_look(look)


func advance_firewave(delta_ms: float) -> void:
	_firewave_view.advance(delta_ms)


func show_firewave_pulse(pulse: AreaPulse) -> void:
	_firewave_view.show_pulse(pulse)


func show_flame_cloak(center: Vector2, radius_px: float, delta_ms: float) -> void:
	_flame_cloak_view.show_aura(center, radius_px, delta_ms)


func hide_flame_cloak() -> void:
	_flame_cloak_view.visible = false


func show_cloak_heat(positions: Array[Vector2], levels: Array[float]) -> void:
	_flame_cloak_view.show_heat(positions, levels)


func show_cloak_explosions(centers: Array[Vector2], radius_px: float) -> void:
	_flame_cloak_view.show_explosions(centers, radius_px)


func show_meteor_zones(
	zones: Array[HazardZone],
	warning_alpha_scale: float = 1.0,
	warning_tint: Color = Color(0, 0, 0, 0)
) -> void:
	_meteor_shower_view.show_zones(zones, warning_alpha_scale, warning_tint)


func show_meteor_lava(puddles: Array[EmberPuddle]) -> void:
	_meteor_shower_view.show_lava(puddles)


func show_firestorm(
	center: Vector2, radius_px: float, scale_factor: float, delta_ms: float, peak: bool
) -> void:
	_firestorm_view.show_storm(center, radius_px, scale_factor, delta_ms, peak)


func hide_firestorm() -> void:
	_firestorm_view.hide_storm()
