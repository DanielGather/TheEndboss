shader_type canvas_item;
render_mode blend_add;
// Der Glutstrahl (PRD Zauber, Auslöser, Runenwörter 4.10, Etappe 5) auf einer `Line2D` mit UV längs
// (x: Stab 0, Ziel 1) und quer (y): Glut fließt in Wellen vom Stab zum Ziel, die Mitte ist heller,
// mit der Hitze wird er von der kalten zur heißen Farbe und flimmert stärker. Werte je Strahl aus
// dem Look (`EmberBeamLook`); die Ansicht gibt Länge und Hitze je Bild herein.

instance uniform float length_px = 100.0;
instance uniform float heat = 0.0;
instance uniform vec4 cold_color : source_color = vec4(1.0, 0.5, 0.12, 0.95);
instance uniform vec4 hot_color : source_color = vec4(1.0, 0.97, 0.86, 1.0);
instance uniform float flow_per_s = 3.0;
instance uniform float wavelength_px = 46.0;
instance uniform float flicker = 0.18;
instance uniform float flicker_per_s = 16.0;
// Wie stark die Mitte zu Weiß wird (0 = gar nicht, z. B. beim Glühen um den Kern).
instance uniform float white_core = 1.0;

void fragment() {
	float across = abs(UV.y - 0.5) * 2.0;
	float body = 1.0 - smoothstep(0.1, 1.0, across);
	float x = UV.x * length_px / max(wavelength_px, 1.0) - TIME * flow_per_s;
	float flow = 0.7 + 0.3 * sin(6.2832 * x + 1.6 * sin(2.3 * x + TIME * 2.1));
	float wobble = 0.5 + 0.5 * sin(TIME * flicker_per_s * 6.2832 + UV.x * 9.0);
	float shimmer = 1.0 - flicker * (1.0 + heat) * wobble;
	vec4 tint = mix(cold_color, hot_color, heat);
	vec3 rgb = mix(tint.rgb, vec3(1.0), body * body * white_core * (0.3 + 0.5 * heat));
	COLOR = vec4(rgb, clamp(body * flow * shimmer * tint.a, 0.0, 1.0));
}
