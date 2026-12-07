shader_type canvas_item;
render_mode blend_add;
// Die brennende Kante der Lebensleiste (PRD Boss-Ressourcen und Unikate 5.4, Selbstbrand): auf einem
// Rechteck über der Leiste (`quad_size`, die Leiste liegt darin bei `bar_rect`, beides in Pixeln des
// Rechtecks). An der Kante der Füllung (`fill_share`) eine helle Linie, dahinter ein glühendes Band
// mit wandernder Glut, darüber züngelnde Flammen und ein weicher Schein. Alle Werte setzt
// `SelfBurnMaterial` aus der `SelfBurnLook`; flow_speed 0 = alles steht still (Animationen
// reduzieren), flicker klein = kaum Flackern (Blitzen verringern).

uniform vec4 ember_color : source_color = vec4(1.0, 0.24, 0.08, 1.0);
uniform vec4 hot_color : source_color = vec4(1.0, 0.8, 0.42, 1.0);
uniform vec2 quad_size = vec2(100.0, 30.0);
uniform vec4 bar_rect = vec4(0.0, 14.0, 100.0, 8.0);
uniform float fill_share = 1.0;
uniform float band_share = 0.22;
uniform float flame_height = 14.0;
uniform float flame_width = 9.0;
uniform float flow_speed = 1.0;
uniform float strength = 0.9;
uniform float flicker = 0.35;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = hash(cell);
	float b = hash(cell + vec2(1.0, 0.0));
	float c = hash(cell + vec2(0.0, 1.0));
	float d = hash(cell + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

float fbm(vec2 p) {
	float sum = 0.0;
	float amplitude = 0.5;
	for (int octave = 0; octave < 4; octave++) {
		sum += noise(p) * amplitude;
		p *= 2.03;
		amplitude *= 0.5;
	}
	return sum;
}

void fragment() {
	vec2 p = UV * quad_size;
	float t = TIME * flow_speed;
	float edge_x = bar_rect.x + bar_rect.z * clamp(fill_share, 0.0, 1.0);
	float bar_top = bar_rect.y;
	float bar_bottom = bar_rect.y + bar_rect.w;
	float mid_y = bar_top + bar_rect.w * 0.5;
	float in_bar_y = step(bar_top, p.y) * step(p.y, bar_bottom);

	// Glühendes Band hinter der Kante: Glut wandert nach oben und von der Kante weg.
	float band_px = max(bar_rect.z * band_share, 1.0);
	float behind = (edge_x - p.x) / band_px;
	float in_fill = in_bar_y * step(bar_rect.x, p.x) * step(0.0, behind);
	float embers = fbm(vec2(p.x * 0.18 + t * 1.1, p.y * 0.35 + t * 2.4));
	float band = in_fill * pow(clamp(1.0 - behind, 0.0, 1.0), 1.6) * (0.35 + 0.9 * embers);

	// Die Kante selbst: eine helle, leicht flackernde Linie über die Höhe der Leiste.
	float wobble = (noise(vec2(t * 7.0, p.y * 0.5)) - 0.5) * 1.2;
	float line_shape = exp(-abs(p.x - edge_x - wobble) / 1.3);
	float line_height = 1.0 - smoothstep(bar_rect.w * 0.45, bar_rect.w * 0.9, abs(p.y - mid_y));
	float edge_line = line_shape * line_height;

	// Flammen über der Kante: Zungen aus Rauschen, die nach oben laufen und dünner werden.
	float above = bar_top - p.y;
	float rise = clamp(above / max(flame_height, 1.0), 0.0, 1.0);
	float spread = flame_width * (1.0 - 0.6 * rise);
	float column = exp(-pow(abs(p.x - edge_x) / max(spread, 0.5), 2.0));
	float tongues = fbm(vec2((p.x - edge_x) * 0.22, above * 0.16 - t * 3.2));
	float flame = step(-bar_rect.w * 0.5, above) * column
		* smoothstep(0.0, 0.4, tongues + 0.6 - rise * 1.0);

	// Weicher Schein um die Kante, flackernd.
	vec2 to_edge = (p - vec2(edge_x, mid_y)) / vec2(flame_width * 1.6, bar_rect.w * 1.4 + 4.0);
	float halo = exp(-dot(to_edge, to_edge));
	float flick = 1.0 - flicker * noise(vec2(t * 9.0, 3.7));

	float heat = clamp(edge_line + flame * (1.0 - rise) * 0.8 + band * 0.35, 0.0, 1.0);
	vec3 color = mix(ember_color.rgb, hot_color.rgb, heat);
	float alpha = clamp(band * 0.9 + edge_line + flame * 1.1 + halo * 0.45, 0.0, 1.0);
	alpha *= strength * flick * step(0.001, fill_share);
	COLOR = vec4(color * alpha, alpha);
}
