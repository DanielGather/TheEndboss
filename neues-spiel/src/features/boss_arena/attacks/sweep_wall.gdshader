shader_type canvas_item;
// Der Körper der Feuerwand: Quer zur Laufrichtung läuft ein Farbverlauf von der dunklen Rückseite
// über die Hauptfarbe zur hellen Vorderkante, dazu fließt ein Rauschen nach hinten. Alle Farben und
// das Tempo des Rauschens kommen aus der `WarlockSweepWallConfig`. `direction` ist +1, wenn die
// Wand nach rechts fährt (Vorderkante rechts), sonst -1.

uniform vec4 color_core : source_color;
uniform vec4 color_edge : source_color;
uniform vec4 color_back : source_color;
uniform float direction = 1.0;
uniform float scroll_speed = 1.5;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float value_noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 local = fract(p);
	vec2 smooth_local = local * local * (3.0 - 2.0 * local);
	float a = hash(cell);
	float b = hash(cell + vec2(1.0, 0.0));
	float c = hash(cell + vec2(0.0, 1.0));
	float d = hash(cell + vec2(1.0, 1.0));
	return mix(mix(a, b, smooth_local.x), mix(c, d, smooth_local.x), smooth_local.y);
}

void fragment() {
	// 0 an der Rückseite, 1 an der Vorderkante.
	float lead = direction > 0.0 ? UV.x : 1.0 - UV.x;
	vec3 tint = mix(color_back.rgb, color_core.rgb, smoothstep(0.0, 0.8, lead));
	tint = mix(tint, color_edge.rgb, smoothstep(0.85, 1.0, lead));
	float flow = value_noise(vec2(UV.y * 24.0, lead * 4.0 + TIME * scroll_speed * direction));
	tint *= 0.7 + 0.6 * flow;
	COLOR = vec4(tint, mix(0.55, 1.0, lead));
}
