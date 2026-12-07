class_name UniqueShine
extends ColorRect
## Der Schein eines Unikats im Raster (PRD Boss-Ressourcen und Unikate 5.1): Shader
## `unique_shine.gdshader` über dem Bild, mit Rand in der Farbe der Seltenheit und einem wandernden
## Glanz in der Akzentfarbe des Unikats. Mit „Animationen reduzieren“ steht er still (nur der
## Rand). Nimmt keine Maus an. Werte aus der `UniqueConfig`. Die Unikate sind rechteckig; der Schein
## deckt das Rechteck der Form.

const SHADER: Shader = preload("res://src/features/inventory_grid/unique_shine.gdshader")


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	color = Color.WHITE
	material = ShaderMaterial.new()
	(material as ShaderMaterial).shader = SHADER
	resized.connect(_on_resized)


## Färbt den Schein für ein Unikat mit dieser Akzentfarbe.
func setup(config: UniqueConfig, accent_color: Color) -> void:
	var shine := material as ShaderMaterial
	shine.set_shader_parameter(&"edge_color", config.rarity_color)
	shine.set_shader_parameter(&"shine_color", accent_color)
	shine.set_shader_parameter(&"edge_alpha", config.edge_glow_alpha)
	shine.set_shader_parameter(&"shine_alpha", config.shine_alpha)
	shine.set_shader_parameter(&"shine_width", config.shine_width)
	var period_s := 0.0 if InterfaceService.is_motion_reduced() else config.shine_period_s
	shine.set_shader_parameter(&"period_s", period_s)
	_on_resized()


func _on_resized() -> void:
	(material as ShaderMaterial).set_shader_parameter(&"rect_size", size)
