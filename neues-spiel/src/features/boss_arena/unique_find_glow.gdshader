shader_type canvas_item;
render_mode blend_add;
// Das Licht hinter einem gefundenen Unikat (PRD Boss-Ressourcen und Unikate 5.5, Fund-Moment): ein
// heller Kern in der Akzentfarbe des Unikats, darum Strahlen, die sich langsam drehen, und ein
// Aufleuchten beim Erscheinen (`flash`, von 1 auf 0). Werte setzt `UniqueFindMoment` aus der
// `UniqueConfig`; turns_per_s 0 = die Strahlen stehen still (Animationen reduzieren).

uniform vec4 accent_color : source_color = vec4(1.0, 0.27, 0.05, 1.0);
uniform vec4 core_color : source_color = vec4(1.0, 0.92, 0.7, 1.0);
uniform float glow_alpha = 0.8;
uniform float ray_alpha = 0.45;
uniform float ray_count = 10.0;
uniform float turns_per_s = 0.07;
uniform float flash = 0.0;

void fragment() {
	vec2 p = UV - vec2(0.5);
	float r = length(p) * 2.0;
	float angle = atan(p.y, p.x) + TIME * turns_per_s * 6.2831853;
	float rays = pow(abs(cos(angle * ray_count * 0.5)), 10.0);
	rays *= smoothstep(1.0, 0.25, r) * smoothstep(0.05, 0.3, r);
	float halo = exp(-r * r * 5.0);
	float core = exp(-r * r * 30.0);
	float alpha = halo * glow_alpha + rays * ray_alpha + flash * exp(-r * r * 2.5) * 0.8;
	alpha = clamp(alpha, 0.0, 1.0);
	vec3 color = mix(accent_color.rgb, core_color.rgb, clamp(core + flash * 0.5, 0.0, 1.0));
	COLOR = vec4(color * alpha, alpha);
}
