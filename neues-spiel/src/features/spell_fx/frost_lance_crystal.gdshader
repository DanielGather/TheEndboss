shader_type canvas_item;
// Der Eiskristall der Frostlanze (PRD Zauber, Auslöser, Runenwörter 4.10, Etappe 5) auf einem
// Vieleck mit UV längs (x: hinten 0, Spitze 1) und quer (y): innen hell, an den Kanten blau, die
// untere Facette dunkler; ein Lichtband wandert von hinten zur Spitze, und das Bild dahinter ist
// leicht verschoben (Lichtbrechung). Werte je Lanze aus dem Look (`FrostLanceLook`).

uniform sampler2D screen_texture : hint_screen_texture, filter_linear;

instance uniform vec4 edge_color : source_color = vec4(0.5, 0.78, 1.0, 0.95);
instance uniform vec4 core_color : source_color = vec4(0.9, 0.97, 1.0, 1.0);
instance uniform vec4 glint_color : source_color = vec4(1.0);
// Durchläufe des Lichtbands je Sekunde und Verschiebung des Bilds in Bildpunkten.
instance uniform float glint_per_s = 1.6;
instance uniform float refraction_px = 3.0;

void fragment() {
	float across = abs(UV.y - 0.5) * 2.0;
	vec4 base = mix(core_color, edge_color, smoothstep(0.05, 0.95, across));
	base.rgb *= mix(1.0, 0.72, step(0.5, UV.y));
	float band = fract(TIME * glint_per_s) * 1.4 - 0.2;
	float glint = exp(-pow((UV.x - band) * 8.0, 2.0)) * (1.0 - across * 0.7);
	vec2 shift = vec2(0.0, UV.y - 0.5) * refraction_px * 2.0 * SCREEN_PIXEL_SIZE;
	vec3 behind = texture(screen_texture, SCREEN_UV - shift).rgb;
	vec3 lit = mix(behind, base.rgb, base.a) + glint_color.rgb * glint * glint_color.a;
	COLOR = vec4(lit, 1.0);
}
