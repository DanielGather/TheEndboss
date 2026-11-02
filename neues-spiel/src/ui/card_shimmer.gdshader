shader_type canvas_item;
// Eine Glanzlinie, die über legendäre Karten und Verschmelzungen wandert (PRD Fähigkeiten-Upgrades
// 12.1). Alle Werte kommen aus der DungeonUiConfig; hier steht nur die Form der Linie.

uniform vec4 shimmer_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
// Breite der Linie als Anteil der Kartenbreite.
uniform float band_width : hint_range(0.01, 1.0) = 0.25;
// Dauer eines Durchlaufs in Sekunden.
uniform float period_s : hint_range(0.1, 20.0) = 2.2;
// Deckkraft in der Mitte der Linie.
uniform float strength : hint_range(0.0, 1.0) = 0.35;
// Schräge der Linie: Wie weit die Oberkante gegenüber der Unterkante verschoben ist.
uniform float slant = 0.35;

void fragment() {
	float phase = fract(TIME / period_s);
	float travel = 1.0 + slant + band_width;
	float center = phase * travel - band_width;
	float position_on_card = UV.x + UV.y * slant;
	float band = 1.0 - smoothstep(0.0, band_width * 0.5, abs(position_on_card - center));
	COLOR = vec4(shimmer_color.rgb, band * strength);
}
