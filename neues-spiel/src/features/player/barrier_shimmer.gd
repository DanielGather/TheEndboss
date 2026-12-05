class_name BarrierShimmer
extends RefCounted
## Das Material mit dem bewegten Licht des Barriere-Balkens (`barrier_shimmer.gdshader`), für den
## Balken über der Figur und den im HUD. Mit „Animationen reduzieren“ ohne Licht (Stärke 0).

const SHADER: Shader = preload("res://src/features/player/barrier_shimmer.gdshader")


## Ein eigenes Material für einen Balken, der bei `bar_left` beginnt und `bar_width` breit ist
## (lokale Einheiten des Zeichnenden).
static func create_material(look: BarrierLook, bar_left: float, bar_width: float) -> ShaderMaterial:
	var shimmer := ShaderMaterial.new()
	shimmer.shader = SHADER
	shimmer.set_shader_parameter(&"bar_left", bar_left)
	shimmer.set_shader_parameter(&"bar_width", bar_width)
	shimmer.set_shader_parameter(&"cycle_s", look.shimmer_cycle_s)
	shimmer.set_shader_parameter(&"band_share", look.shimmer_band_share)
	var strength := 0.0 if InterfaceService.is_motion_reduced() else look.shimmer_strength
	shimmer.set_shader_parameter(&"strength", strength)
	return shimmer
