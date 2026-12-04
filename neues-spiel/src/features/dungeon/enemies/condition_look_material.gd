class_name ConditionLookMaterial
extends RefCounted
## Das Material der Zustände am Körper (PRD Elemente und Zustände 6.5, Shader
## `condition_look.gdshader`): ein geteiltes `ShaderMaterial` mit den Farben, Größen und dem Tempo
## jedes Elements aus seiner `ElementLook` (für Bosse mit größerem Muster), die Stärken der Zustände
## je Sprite als Instanz-Parameter. Ein Sprite ohne Zustand bekommt kein Material (spart die
## Rechnung).

const SHADER: Shader = preload("res://src/features/dungeon/enemies/condition_look.gdshader")
const CONDITIONS_PARAMETER: StringName = &"conditions"
const EXTRAS_PARAMETER: StringName = &"extras"
## Vorsilbe der Shader-Parameter je Element.
const PREFIXES: Dictionary[Element.Kind, String] = {
	Element.Kind.FIRE: "fire",
	Element.Kind.FROST: "frost",
	Element.Kind.LIGHTNING: "lightning",
}


## Das Material für Gegner (`is_boss` falsch) oder Bosse; `null`, wenn ein Element kein Aussehen
## hat.
static func build(elements: ElementConfig, is_boss: bool) -> ShaderMaterial:
	if elements == null:
		return null
	var material := ShaderMaterial.new()
	material.shader = SHADER
	for kind: Element.Kind in PREFIXES:
		var element_def := elements.get_element(kind)
		if element_def == null or element_def.look == null:
			return null
		var look := element_def.look
		var size_factor := look.boss_pattern_factor if is_boss else 1.0
		var prefix := PREFIXES[kind]
		material.set_shader_parameter(prefix + "_color", look.condition_color)
		material.set_shader_parameter(prefix + "_highlight", look.condition_highlight_color)
		material.set_shader_parameter(prefix + "_opacity", look.condition_opacity)
		material.set_shader_parameter(prefix + "_pattern", look.pattern_size * size_factor)
		material.set_shader_parameter(prefix + "_speed", look.motion_speed)
		material.set_shader_parameter(prefix + "_rim", look.rim_width * size_factor)
	return material


## Zeigt die Zustände `strengths` auf `sprite`: Ohne Zustand nimmt es das Material wieder weg. Ein
## Sprite mit fremdem Material bleibt unberührt. `pattern_seed` verschiebt das Muster je Figur. Gibt
## zurück, ob die Zustände zu sehen sind.
static func apply(
	sprite: CanvasItem, material: ShaderMaterial, strengths: ConditionStrengths, pattern_seed: float
) -> bool:
	if material == null or (sprite.material != null and sprite.material != material):
		return false
	if strengths.is_empty():
		sprite.material = null
		return false
	sprite.material = material
	var world_per_texel := absf(sprite.get_global_transform().get_scale().y)
	sprite.set_instance_shader_parameter(CONDITIONS_PARAMETER, strengths.get_conditions_vector())
	sprite.set_instance_shader_parameter(
		EXTRAS_PARAMETER,
		Vector4(strengths.brittle, world_per_texel, strengths.brittle_progress, pattern_seed)
	)
	return true
