shader_type canvas_item;
// Hintergrund des Talentbaums: dunkler Stein, aus dem unten und rechts Glut aufsteigt. Steht still.
// Die Mitte, in der die Knoten liegen, bleibt dunkel, damit Text und Linien lesbar sind.

uniform vec4 base_color : source_color = vec4(0.035, 0.03, 0.035, 1.0);
uniform vec4 ember_color : source_color = vec4(0.5, 0.11, 0.03, 1.0);
uniform vec4 glow_color : source_color = vec4(1.0, 0.5, 0.14, 1.0);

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
	vec2 p = vec2(UV.x * 1.8, UV.y);
	float warp = fbm(p * 3.0);
	float smoke = fbm(p * vec2(3.5, 2.2) + vec2(warp * 1.8, warp * 0.9));
	float heat = smoothstep(0.1, 1.15, UV.y * 0.75 + UV.x * 0.3 + (smoke - 0.5) * 0.9);
	vec3 color = mix(base_color.rgb, ember_color.rgb, heat * 0.75);
	// Glühende Adern.
	float vein = 1.0 - smoothstep(0.0, 0.035, abs(smoke - 0.5));
	color += glow_color.rgb * vein * heat * heat * 0.22;
	// Vereinzelte Funken.
	vec2 spark_cell = floor(p * 46.0);
	float spark = step(0.985, hash(spark_cell));
	vec2 offset = fract(p * 46.0) - 0.5;
	color += glow_color.rgb * spark * smoothstep(0.22, 0.0, length(offset)) * heat;
	color *= 1.0 - 0.45 * smoothstep(0.35, 0.8, length(UV - 0.5));
	COLOR = vec4(color, 1.0);
}
