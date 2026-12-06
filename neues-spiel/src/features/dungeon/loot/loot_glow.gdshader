shader_type canvas_item;
render_mode blend_add;
// Der Schein unter gefundener Ausrüstung (PRD Item-Affixe 4.7): ein weicher Kreis in der Farbe der
// Qualität, der sanft pulsiert. Alle Werte kommen aus der LootGlowConfig; hier steht nur die Form.

uniform vec4 glow_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
// Deckkraft in der Mitte.
uniform float strength : hint_range(0.0, 1.0) = 0.55;
// Wie steil der Schein zum Rand ausläuft.
uniform float falloff_power = 2.0;
// Dauer eines Pulses in Sekunden.
uniform float pulse_period_s = 1.8;
// Schwankung der Deckkraft als Anteil; 0 = ruhig (Animationen reduzieren).
uniform float pulse_amount : hint_range(0.0, 1.0) = 0.25;

void fragment() {
	float distance_to_center = length(UV - vec2(0.5)) * 2.0;
	float falloff = pow(clamp(1.0 - distance_to_center, 0.0, 1.0), falloff_power);
	float pulse = 1.0 + pulse_amount * sin(TIME * 6.2831853 / pulse_period_s);
	COLOR = vec4(glow_color.rgb, clamp(falloff * strength * pulse, 0.0, 1.0));
}
