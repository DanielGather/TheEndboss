shader_type canvas_item;
// Eine Zeile der Werkbank löst sich in Glut auf (progress 0 → 1) oder setzt sich aus Glut zusammen
// (1 → 0): Bildpunkte verschwinden nach einem Rauschen, an der Kante glüht die Glut (PRD
// Item-Umschmieden 7, Etappe 4). Farbe, Kante und Stärke setzt das `WorkbenchShow` aus der
// `WorkbenchUiConfig`; hier steht nur die Form. Die Zeile gibt den Stoff an ihre Schrift weiter
// (`use_parent_material`).

uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform vec4 edge_color : source_color = vec4(1.0, 0.55, 0.2, 1.0);
// Breite der glühenden Kante im Rauschen (Anteil).
uniform float edge_width : hint_range(0.01, 0.5) = 0.18;
// Helligkeit der Kante (0 = keine, 1 = voll; „Blitzen verringern“ senkt sie).
uniform float glow : hint_range(0.0, 2.0) = 1.0;
// Größe der Flecken des Rauschens in Bildpunkten.
uniform float cell_px = 4.0;

float hash(vec2 point) {
	return fract(sin(dot(point, vec2(127.1, 311.7))) * 43758.5453);
}

float value_noise(vec2 point) {
	vec2 cell = floor(point);
	vec2 local = fract(point);
	local = local * local * (3.0 - 2.0 * local);
	float bottom = mix(hash(cell), hash(cell + vec2(1.0, 0.0)), local.x);
	float top = mix(hash(cell + vec2(0.0, 1.0)), hash(cell + vec2(1.0, 1.0)), local.x);
	return mix(bottom, top, local.y);
}

void fragment() {
	float grain = value_noise(FRAGCOORD.xy / cell_px) * 0.7;
	grain += value_noise(FRAGCOORD.xy / (cell_px * 0.35)) * 0.3;
	float cut = progress * (1.0 + edge_width);
	float distance_to_cut = grain - cut;
	float edge = 1.0 - smoothstep(0.0, edge_width, distance_to_cut);
	edge *= clamp(progress * 6.0, 0.0, 1.0);
	COLOR.rgb = mix(COLOR.rgb, edge_color.rgb * (1.0 + glow), clamp(edge * glow, 0.0, 1.0));
	COLOR.a *= step(0.0, distance_to_cut);
}
