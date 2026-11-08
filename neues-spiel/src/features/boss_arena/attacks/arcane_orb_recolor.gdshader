shader_type canvas_item;
// Färbt das Feuerball-Bild der Spielfigur um: Die Helligkeit jedes Pixels wählt eine Farbe aus dem
// Verlauf Rand (dunkel) -> Mitte -> Kern (hell). Die Deckkraft bleibt. Alle Farben kommen aus der
// `WarlockArcaneOrbConfig`.

uniform vec4 color_core : source_color;
uniform vec4 color_mid : source_color;
uniform vec4 color_outer : source_color;

void fragment() {
	vec4 texel = texture(TEXTURE, UV);
	float brightness = clamp(dot(texel.rgb, vec3(0.299, 0.587, 0.114)), 0.0, 1.0);
	vec3 tint = mix(color_outer.rgb, color_mid.rgb, clamp(brightness * 2.0, 0.0, 1.0));
	tint = mix(tint, color_core.rgb, clamp(brightness * 2.0 - 1.0, 0.0, 1.0));
	COLOR = vec4(tint, texel.a);
}
