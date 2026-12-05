shader_type canvas_item;
// Ein Glied des Kettenblitzes (PRD Kettenblitz/Pulsschlag 7): Line2D mit gedehnter UV (UV.y quer
// zur Linie). Kern und Halo getrennt: ein harter heller Kern in der Mitte, ein weicher Halo nach
// außen; die Helligkeit flackert in Stufen. Additiv; die Deckkraft (Verblassen) kommt über COLOR.a.
render_mode blend_add;

instance uniform vec4 core_color : source_color = vec4(1.0);
instance uniform vec4 halo_color : source_color = vec4(1.0);
// Anteil des Kerns an der Breite (0 bis 1).
instance uniform float core_share = 0.3;
// Wie stark die Helligkeit flackert (0 bis 1) und wie oft je Sekunde sie wechselt.
instance uniform float flicker_amount = 0.0;
instance uniform float flicker_rate = 0.0;
// Je Glied ein anderer Wert, damit nicht alle Glieder gleich flackern.
instance uniform float seed = 0.0;

float hash(float n) {
	return fract(sin(n * 12.9898) * 43758.5453);
}

void fragment() {
	float across = abs(UV.y - 0.5) * 2.0;
	float core = 1.0 - smoothstep(core_share * 0.55, core_share, across);
	float halo = pow(max(1.0 - across, 0.0), 1.6) * 1.2;
	float flicker_step = floor(TIME * flicker_rate + seed * 7.0);
	float flicker = 1.0 - flicker_amount * hash(flicker_step + seed * 31.0);
	vec3 light = halo_color.rgb * halo * halo_color.a + core_color.rgb * core * core_color.a;
	COLOR = vec4(light * flicker, COLOR.a);
}
