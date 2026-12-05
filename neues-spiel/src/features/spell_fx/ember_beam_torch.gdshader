shader_type canvas_item;
render_mode blend_add;
// Die Stichflamme des Schweißbrenners (PRD Talentbäume der Zauber 8, Etappe 13a) auf einem Kegel
// mit UV längs (x: Düse 0, Ende 1) und quer (y: 0,5 Mitte; zum Rand hin wächst der Abstand mit x):
// blauweißer Kern an der Düse und in der Mitte, orangeroter Rand, Flammenzungen ziehen nach außen
// und flackern, zum Ende und zum Rand hin verlischt sie. Mit der Hitze heller. Werte aus dem Look
// (`EmberBeamLook`).

instance uniform float heat = 0.0;
instance uniform vec4 core_color : source_color = vec4(0.78, 0.9, 1.0, 1.0);
instance uniform vec4 edge_color : source_color = vec4(1.0, 0.42, 0.08, 0.8);
instance uniform float flow_per_s = 2.4;
instance uniform float alpha = 0.75;

float tongues(float along, float across) {
	float wave = sin(along * 9.0 - TIME * flow_per_s * 6.2832 + sin(across * 11.0 + TIME * 3.1) * 1.4);
	float fine = sin(along * 19.0 - TIME * flow_per_s * 9.0 + across * 23.0);
	return 0.5 + 0.3 * wave + 0.2 * fine;
}

void fragment() {
	float along = UV.x;
	// Quer als Winkel: In der Mitte 0, am Rand des Kegels 1, auf jeder Länge gleich.
	float across = clamp(abs(UV.y - 0.5) * 2.0 / max(along, 0.001), 0.0, 1.0);
	float flame = tongues(along, across);
	float edge_fade = 1.0 - smoothstep(0.45 + 0.35 * flame, 1.0, across);
	float end_fade = 1.0 - smoothstep(0.5 + 0.3 * flame, 1.0, along);
	float core = (1.0 - smoothstep(0.0, 0.5, across)) * (1.0 - smoothstep(0.05, 0.75, along));
	float hot = clamp(core * (0.65 + 0.35 * heat) + 0.15 * heat, 0.0, 1.0);
	vec3 rgb = mix(edge_color.rgb, core_color.rgb, hot);
	float a = edge_fade * end_fade * (0.55 + 0.45 * flame) * alpha * (0.7 + 0.3 * heat);
	COLOR = vec4(rgb, clamp(a * mix(edge_color.a, core_color.a, hot), 0.0, 1.0));
}
