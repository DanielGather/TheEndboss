// Immun-Schimmer des Seelenhirten (PRD Boss3_Seelenhirte, Abschnitt 9.5): ein helles Band wandert
// von oben nach unten über die Figur und färbt sie weiß-blau. Werte aus der HarvestLook.
shader_type canvas_item;

uniform vec4 shimmer_color : source_color = vec4(0.81, 0.91, 1.0, 1.0);
uniform float shimmer_speed = 1.5;
uniform float shimmer_width = 0.2;

void fragment() {
	// COLOR enthält die Farbe der Textur schon (mal `modulate`).
	vec4 base = COLOR;
	float band_center = fract(TIME * shimmer_speed);
	float distance_to_band = abs(UV.y - band_center);
	float strength = 1.0 - smoothstep(0.0, shimmer_width, distance_to_band);
	COLOR = vec4(mix(base.rgb, shimmer_color.rgb, strength * shimmer_color.a), base.a);
}
