shader_type canvas_item;
// Das Hitzeflimmern um den Glutstrahl (PRD Zauber, Auslöser, Runenwörter 4.10, Etappe 5) auf einer
// breiten `Line2D`: Das Bild dahinter wabert, in der Mitte stärker als am Rand. Die Ansicht gibt
// Länge und Stärke (schon mit der Hitze) je Bild herein; 0 = die Linie ist aus.

uniform sampler2D screen_texture : hint_screen_texture, filter_linear;

instance uniform float length_px = 100.0;
instance uniform float distortion_px = 0.0;

void fragment() {
	float across = abs(UV.y - 0.5) * 2.0;
	float fall = 1.0 - smoothstep(0.0, 1.0, across);
	float wave = sin(UV.x * length_px * 0.08 - TIME * 9.0) * sin(UV.y * 11.0 + TIME * 6.0);
	vec2 shift = vec2(wave, wave * 0.6) * distortion_px * fall * SCREEN_PIXEL_SIZE;
	COLOR = vec4(texture(screen_texture, SCREEN_UV + shift).rgb, fall);
}
