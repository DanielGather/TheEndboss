shader_type canvas_item;
// Bewegtes Licht über dem Barriere-Balken (PRD Barriere 4.3): ein weiches Band läuft von links nach
// rechts und hellt helle Pixel auf (die Füllung), dunkle kaum (Hintergrund). Werte setzt
// `BarrierShimmer` aus der `BarrierLook`; strength 0 = kein Schimmer (Animationen reduzieren).

uniform float bar_left = 0.0;
uniform float bar_width = 100.0;
uniform float cycle_s = 2.4;
uniform float band_share = 0.22;
uniform float strength = 0.6;

varying float share_x;

void vertex() {
	share_x = (VERTEX.x - bar_left) / max(bar_width, 0.001);
}

void fragment() {
	float head = fract(TIME / max(cycle_s, 0.001)) * (1.0 + 2.0 * band_share) - band_share;
	float distance_share = abs(share_x - head) / max(band_share, 0.001);
	float band = 1.0 - smoothstep(0.0, 1.0, distance_share);
	float brightness = max(COLOR.r, max(COLOR.g, COLOR.b));
	COLOR.rgb += vec3(band * strength * brightness);
}
