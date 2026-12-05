shader_type canvas_item;
// Die Druckwelle des Pulsschlags (PRD Kettenblitz/Pulsschlag 7) auf einem Viereck um die Mitte des
// Pulses: Ein leuchtender Ring an der Front bricht das Bild dahinter (es wird nach außen
// verschoben), dahinter flimmert schwache Hitze. Stärke der Welle (Leuchten und Brechung) folgt dem
// Schaden: Die Figur gibt sie je Bild herein. Außerhalb des Rings bleibt das Bild unverändert. Mit
// einer Richtung nur der Halbkreis davor.

uniform sampler2D screen_texture : hint_screen_texture, filter_linear;

// Halbe Kantenlänge des Vierecks, Radius der Front und Breite des Rings in Einheiten.
instance uniform float half_size_px = 100.0;
instance uniform float front_px = 0.0;
instance uniform float band_px = 20.0;
// Stärke der Welle an der Front (0 bis 1, schon mit Ausblenden).
instance uniform float strength = 1.0;
// Verschiebung des Bilds in Bildpunkten bei voller Stärke.
instance uniform float distortion_px = 0.0;
instance uniform vec4 wave_color : source_color = vec4(1.0);
// Richtung des Halbkreises (Feuerwalze, PRD Talentbäume der Zauber 8); (0, 0) = voller Ring.
instance uniform vec2 facing = vec2(0.0);

void fragment() {
	vec2 offset_uv = UV - vec2(0.5);
	float dist = length(offset_uv) * 2.0 * half_size_px;
	float x = (dist - front_px) / max(band_px, 0.001);
	float ring = exp(-x * x * 3.0);
	float heat = (1.0 - smoothstep(0.0, front_px + 0.001, dist)) * step(dist, front_px) * 0.18;
	vec2 direction = dist > 0.001 ? normalize(offset_uv) : vec2(0.0);
	// Hinter der Walze nichts: weicher Übergang an der Kante des Halbkreises.
	float half_mask = length(facing) > 0.5 ? smoothstep(-0.12, 0.12, dot(direction, facing)) : 1.0;
	ring *= half_mask;
	heat *= half_mask;
	vec2 shift = direction * ring * strength * distortion_px * SCREEN_PIXEL_SIZE;
	vec3 behind = texture(screen_texture, SCREEN_UV - shift).rgb;
	float glow = ring * strength;
	vec3 lit = behind + wave_color.rgb * (glow * 0.9 + heat * strength);
	COLOR = vec4(lit, clamp((ring * 1.6 + heat) * strength, 0.0, 1.0) * wave_color.a);
}
