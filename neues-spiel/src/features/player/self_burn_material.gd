class_name SelfBurnMaterial
extends RefCounted
## Das Material der brennenden Kante (`self_burn_edge.gdshader`) für die Lebensleiste über der
## Figur (`SelfBurnEdge`) und die im HUD des Dungeons (`SelfBurnBarOverlay`). Mit „Animationen
## reduzieren“ steht es still, mit „Blitzen verringern“ flackert es kaum und leuchtet schwächer.

const SHADER: Shader = preload("res://src/features/player/self_burn_edge.gdshader")


## Ein eigenes Material aus `look`, nach den Einstellungen (Standard: die des Spielers).
static func create(
	look: SelfBurnLook,
	is_motion_reduced: bool = InterfaceService.is_motion_reduced(),
	is_flashing_reduced: bool = InterfaceService.is_flashing_reduced()
) -> ShaderMaterial:
	var burn := ShaderMaterial.new()
	burn.shader = SHADER
	burn.set_shader_parameter(&"ember_color", look.ember_color)
	burn.set_shader_parameter(&"hot_color", look.hot_color)
	burn.set_shader_parameter(&"band_share", look.band_share)
	burn.set_shader_parameter(&"flame_height", look.flame_height)
	burn.set_shader_parameter(&"flame_width", look.flame_width)
	burn.set_shader_parameter(&"flow_speed", 0.0 if is_motion_reduced else look.flow_speed)
	var flash_factor := look.reduced_flash_factor if is_flashing_reduced else 1.0
	burn.set_shader_parameter(&"strength", look.edge_strength * lerpf(flash_factor, 1.0, 0.5))
	burn.set_shader_parameter(&"flicker", look.flicker_amount * flash_factor)
	return burn


## Lage der Leiste im gezeichneten Rechteck (`quad_size`, `bar_rect` in seinen Pixeln) und der
## Füllstand 0 bis 1.
static func place(
	burn: ShaderMaterial, quad_size: Vector2, bar_rect: Rect2, fill_share: float
) -> void:
	burn.set_shader_parameter(&"quad_size", quad_size)
	burn.set_shader_parameter(
		&"bar_rect",
		Vector4(bar_rect.position.x, bar_rect.position.y, bar_rect.size.x, bar_rect.size.y)
	)
	burn.set_shader_parameter(&"fill_share", fill_share)
