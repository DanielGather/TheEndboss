// Ruf-Linie der Opferseele (PRD Boss3_Seelenhirte, Abschnitt 9.3): die gestrichelte Textur der
// Line2D wandert entlang der Linie (von der Seele zum Boss). Tempo aus der SoulLook.
shader_type canvas_item;

uniform float scroll_speed = 1.0;

void fragment() {
	COLOR = texture(TEXTURE, vec2(UV.x - TIME * scroll_speed, UV.y)) * COLOR;
}
