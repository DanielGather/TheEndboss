// Aktives Grabfeld (PRD Boss3_Seelenhirte, Abschnitt 9.2): langsam wirbelndes Rauschen, dunkles
// Petrol in der Mitte, Türkis zum Rand, additiv. Alle Werte kommen aus der GraveFieldLook.
shader_type canvas_item;
render_mode blend_add;

uniform vec4 center_color : source_color = vec4(0.06, 0.43, 0.48, 1.0);
uniform vec4 rim_color : source_color = vec4(0.25, 0.88, 0.77, 1.0);
uniform float alpha = 0.55;
uniform float swirl_speed = 0.15;
uniform float noise_scale = 6.0;
uniform float noise_strength = 0.4;
uniform float center_alpha_ratio = 0.5;

float hash(vec2 point) {
	return fract(sin(dot(point, vec2(127.1, 311.7))) * 43758.5453);
}

float value_noise(vec2 point) {
	vec2 cell = floor(point);
	vec2 local = fract(point);
	vec2 smooth_local = local * local * (3.0 - 2.0 * local);
	float bottom = mix(hash(cell), hash(cell + vec2(1.0, 0.0)), smooth_local.x);
	float top = mix(hash(cell + vec2(0.0, 1.0)), hash(cell + vec2(1.0, 1.0)), smooth_local.x);
	return mix(bottom, top, smooth_local.y);
}

void fragment() {
	vec2 offset = UV - vec2(0.5);
	float distance_to_center = length(offset) * 2.0;
	if (distance_to_center > 1.0) {
		discard;
	}
	float angle = atan(offset.y, offset.x) + TIME * swirl_speed * 6.2831853;
	vec2 swirled = vec2(cos(angle), sin(angle)) * distance_to_center;
	float noise = value_noise(swirled * noise_scale + vec2(TIME * swirl_speed));
	vec3 color = mix(center_color.rgb, rim_color.rgb, distance_to_center);
	float brightness = 1.0 - noise_strength + noise_strength * noise;
	COLOR = vec4(color * brightness, alpha * mix(center_alpha_ratio, 1.0, distance_to_center));
}
