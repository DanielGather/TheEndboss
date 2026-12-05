shader_type canvas_item;
render_mode blend_add;
// Glimmende Risse einer verderbten Rune (PRD Barriere/Schwarzglut/Verderben 6.7): Kanten eines
// Voronoi-Musters, die von der Mitte nach außen laufen (progress) und einen inneren Bereich frei
// lassen können (clear_share). Gezeichnet auf einem ColorRect über dem Runenbild, additiv, damit sie
// leuchten. Werte setzt `CorruptedRuneMark` aus der `RuneCorruptionUiConfig`.

uniform vec4 crack_color : source_color = vec4(1.0, 0.36, 0.26, 1.0);
// 0 = noch keine Risse, 1 = bis in die Ecken.
uniform float progress = 1.0;
// Innerer Anteil (0 Mitte bis 1 Kante) ohne Risse.
uniform float clear_share = 0.0;
uniform float intensity = 1.0;
// 0 = kein Glimmen (Animationen reduzieren), sonst Dauer eines Glimmens in Sekunden.
uniform float glimmer_cycle_s = 0.0;
uniform float glimmer_low = 0.35;
uniform float cells = 4.5;
uniform float line_width = 0.07;
uniform float seed = 0.0;

vec2 hash2(vec2 point) {
	vec2 mixed = vec2(dot(point, vec2(127.1, 311.7)), dot(point, vec2(269.5, 183.3)));
	return fract(sin(mixed + seed) * 43758.5453);
}

void fragment() {
	vec2 scaled = UV * cells;
	vec2 cell = floor(scaled);
	vec2 inside = fract(scaled);
	float nearest = 8.0;
	float second = 8.0;
	for (int row = -1; row <= 1; row++) {
		for (int column = -1; column <= 1; column++) {
			vec2 offset = vec2(float(column), float(row));
			float distance_to = length(offset + hash2(cell + offset) - inside);
			if (distance_to < nearest) {
				second = nearest;
				nearest = distance_to;
			} else if (distance_to < second) {
				second = distance_to;
			}
		}
	}
	float gap = second - nearest;
	float line = 1.0 - smoothstep(0.0, line_width, gap);
	float halo = (1.0 - smoothstep(0.0, line_width * 3.5, gap)) * 0.35;
	float radius = length(UV - 0.5) * 2.0;
	float jag = (hash2(floor(UV * 11.0)).x - 0.5) * 0.18;
	float reach = progress * 1.5;
	float revealed = 1.0 - smoothstep(reach - 0.1, reach, radius + jag);
	float outside_clear = smoothstep(clear_share, clear_share + 0.18, radius);
	float glimmer = 1.0;
	if (glimmer_cycle_s > 0.0) {
		float wave = 0.5 + 0.5 * sin(TIME * 6.2831853 / glimmer_cycle_s + seed);
		glimmer = mix(glimmer_low, 1.0, wave);
	}
	float alpha = clamp((line + halo) * revealed * outside_clear * intensity * glimmer, 0.0, 1.0);
	COLOR = vec4(crack_color.rgb, crack_color.a * alpha);
}
