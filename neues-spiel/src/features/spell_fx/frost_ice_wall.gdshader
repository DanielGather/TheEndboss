shader_type canvas_item;
// Das Eis der Frostlanzen-Formen (PRD Talentbäume der Zauber 8, Etappe 13a): Eiswand und Eisring des
// Gletschers, Kristalle der Frostsaat. Auf einem Vieleck mit UV längs (x) und quer (y): klares Inneres,
// blaue Kanten, schräge Facetten mit wechselndem Licht, feine Risse und ein Glanz, der langsam
// darüber wandert. `fade` lässt es beim Schmelzen durchsichtig werden. Werte aus dem
// `FrostLanceLook`.

instance uniform vec4 edge_color : source_color = vec4(0.45, 0.74, 1.0, 0.9);
instance uniform vec4 core_color : source_color = vec4(0.82, 0.94, 1.0, 0.62);
instance uniform vec4 glint_color : source_color = vec4(1.0, 1.0, 1.0, 0.8);
instance uniform float glint_per_s = 0.45;
instance uniform float fade = 1.0;

void fragment() {
	float across = clamp(abs(UV.y - 0.5) * 2.0, 0.0, 1.0);
	vec4 base = mix(core_color, edge_color, smoothstep(0.25, 1.0, across));
	float facet = fract(UV.x * 4.0 + UV.y * 1.7);
	base.rgb *= mix(0.8, 1.1, step(0.5, facet));
	float crack = smoothstep(0.965, 1.0, abs(sin(UV.x * 23.0 + sin(UV.y * 7.0) * 2.0)));
	base.rgb = mix(base.rgb, vec3(1.0), crack * 0.4);
	float band = fract(TIME * glint_per_s) * 1.8 - 0.4;
	float glint = exp(-pow((UV.x + UV.y * 0.35 - band) * 6.0, 2.0)) * glint_color.a;
	vec3 lit = base.rgb + glint_color.rgb * glint * 0.6;
	COLOR = vec4(lit, clamp(base.a + glint * 0.25, 0.0, 1.0) * fade * COLOR.a);
}
