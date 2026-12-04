shader_type canvas_item;
// Hintergrund des Berufungs-Fensters (PRD Berufungen und Passivbaum 4.5): dunkler Rauch, aus dem
// langsam Funken steigen. Mit tint_strength nimmt er die Akzentfarbe der Berufung an (Wahl-Moment);
// motion 0 hält ihn still ("Animationen reduzieren").

uniform vec4 base_color : source_color = vec4(0.03, 0.03, 0.04, 1.0);
uniform vec4 tint_color : source_color = vec4(0.89, 0.26, 0.2, 1.0);
uniform vec4 glow_color : source_color = vec4(1.0, 0.6, 0.2, 1.0);
uniform float tint_strength : hint_range(0.0, 1.0) = 0.0;
uniform float motion : hint_range(0.0, 1.0) = 1.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash(cell), hash(cell + vec2(1.0, 0.0)), f.x),
		mix(hash(cell + vec2(0.0, 1.0)), hash(cell + vec2(1.0, 1.0)), f.x),
		f.y);
}

float fbm(vec2 p) {
	float total = 0.0;
	float weight = 0.5;
	for (int i = 0; i < 5; i++) {
		total += weight * noise(p);
		p = p * 2.03 + vec2(17.0, 9.0);
		weight *= 0.5;
	}
	return total;
}

void fragment() {
	float time = TIME * motion;
	vec2 p = vec2(UV.x * 1.8, UV.y);
	float smoke = fbm(p * 3.0 + vec2(time * 0.03, time * 0.06));
	float rise = smoothstep(0.15, 1.1, UV.y + (smoke - 0.5) * 0.6);
	vec3 neutral = mix(base_color.rgb, base_color.rgb * 2.2, rise * smoke);
	vec3 tinted = mix(base_color.rgb, tint_color.rgb * 0.55, rise * (0.35 + smoke * 0.65));
	vec3 color = mix(neutral, tinted, tint_strength);
	// Aufsteigende Funken in der Zweitfarbe, nur mit Akzent.
	vec2 spark_uv = vec2(p.x * 38.0, p.y * 22.0 + time * 1.6);
	vec2 spark_cell = floor(spark_uv);
	float spark = step(0.982, hash(spark_cell));
	vec2 offset = fract(spark_uv) - 0.5;
	color += glow_color.rgb * spark * smoothstep(0.25, 0.0, length(offset)) * rise * tint_strength;
	// Ränder dunkler, damit die Mitte lesbar bleibt.
	color *= 1.0 - 0.5 * smoothstep(0.3, 0.85, length(UV - 0.5));
	COLOR = vec4(color, 1.0);
}
