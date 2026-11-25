// Dunkelheit des Archivars (PRD Boss4_Archivar, Abschnitt 5.6): eine Fläche mit Löchern. Ein Licht
// ist (x, y, Radius) in Arena-Einheiten; der Rand läuft nach außen weich aus.
shader_type canvas_item;

const int MAX_LIGHTS = 16;

uniform vec3 lights[MAX_LIGHTS];
uniform int light_count = 0;
uniform float soft_edge = 16.0;

varying vec2 arena_position;

void vertex() {
	arena_position = VERTEX;
}

void fragment() {
	float darkness = 1.0;
	for (int i = 0; i < min(light_count, MAX_LIGHTS); i++) {
		float distance_to_light = distance(arena_position, lights[i].xy);
		darkness = min(darkness, smoothstep(lights[i].z, lights[i].z + soft_edge, distance_to_light));
	}
	COLOR.a *= darkness;
}
