shader_type canvas_item;
render_mode blend_add;
// Der Schein eines Unikats im Raster (PRD Boss-Ressourcen und Unikate 5.1): ein ruhiger, leicht
// pulsierender Schein am Rand in der Farbe der Seltenheit und ein Glanz-Streifen in der Akzentfarbe
// des Unikats, der schräg über das Stück wandert und dann eine Weile ruht. Additiv, damit er
// leuchtet. Werte setzt `UniqueShine` aus der `UniqueConfig`.

uniform vec4 edge_color : source_color = vec4(1.0, 0.53, 0.2, 1.0);
uniform vec4 shine_color : source_color = vec4(1.0, 0.85, 0.6, 1.0);
uniform float edge_alpha = 0.35;
uniform float shine_alpha = 0.32;
// Breite des Streifens als Anteil der Diagonale.
uniform float shine_width = 0.16;
// 0 = steht still (Animationen reduzieren): kein Streifen, ruhiger Rand.
uniform float period_s = 3.2;
// Größe des Stücks in Pixeln, damit Rand und Diagonale nicht verzerren.
uniform vec2 rect_size = vec2(88.0, 88.0);
// Breite des Rand-Scheins in Pixeln.
uniform float edge_px = 7.0;

void fragment() {
	vec2 pixel = UV * rect_size;
	float to_edge = min(min(pixel.x, pixel.y), min(rect_size.x - pixel.x, rect_size.y - pixel.y));
	float edge = 1.0 - smoothstep(0.0, edge_px, to_edge);
	float pulse = 1.0;
	float band = 0.0;
	if (period_s > 0.0) {
		float phase = fract(TIME / period_s);
		pulse = 0.8 + 0.2 * sin(phase * 6.2831853);
		// Der Streifen läuft im ersten Teil der Periode über das Stück, danach ruht er.
		float sweep = phase * 1.8;
		float diagonal = (pixel.x + pixel.y) / (rect_size.x + rect_size.y);
		float center = mix(-shine_width, 1.0 + shine_width, sweep);
		band = (1.0 - smoothstep(0.0, shine_width, abs(diagonal - center))) * step(sweep, 1.0);
	}
	vec3 light = edge_color.rgb * edge * edge_alpha * pulse + shine_color.rgb * band * shine_alpha;
	COLOR = vec4(light, 1.0);
}
