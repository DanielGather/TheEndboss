shader_type canvas_item;
// Die Zustände am Körper eines Gegners oder Bosses (PRD Elemente und Zustände 6.5, Etappe 7): Brand,
// Unterkühlung bis zum Eispanzer, Schock und am Boss spröde. Jeder Zustand ist an Form und Bewegung
// zu erkennen, nicht nur an der Farbe: Flammen züngeln am Umriss nach oben und die Ränder glühen
// flackernd; Reif kriecht als Kristallmuster von den Rändern über den Körper (steht still, glitzert
// nur), eingefroren liegt ein kantiger Eispanzer um den Umriss; Entladungen springen ruckartig als
// gezackte Linien über den Körper, der in Stößen zuckt; spröde überzieht Eis mit wachsenden Rissen.
// Farben, Größen und Tempo je Element kommen aus der ElementLook (ConditionLookMaterial.build), die
// Stärken je Sprite als Instanz-Parameter (ConditionLookMaterial.apply). Muster rechnen in
// Welt-Einheiten (lokale Lage im Bild mal Welt je Bildpunkt), damit sie nicht mit den Bildern einer
// Animation springen.

uniform vec4 fire_color : source_color = vec4(1.0, 0.42, 0.1, 1.0);
uniform vec4 fire_highlight : source_color = vec4(1.0, 0.88, 0.54, 1.0);
uniform float fire_opacity = 0.9;
uniform float fire_pattern = 5.0;
uniform float fire_speed = 1.6;
uniform float fire_rim = 1.5;

uniform vec4 frost_color : source_color = vec4(0.62, 0.95, 0.92, 1.0);
uniform vec4 frost_highlight : source_color = vec4(0.95, 1.0, 0.99, 1.0);
uniform float frost_opacity = 0.85;
uniform float frost_pattern = 4.0;
uniform float frost_speed = 0.35;
uniform float frost_rim = 2.0;

uniform vec4 lightning_color : source_color = vec4(0.96, 0.88, 0.3, 1.0);
uniform vec4 lightning_highlight : source_color = vec4(1.0, 0.98, 0.88, 1.0);
uniform float lightning_opacity = 0.95;
uniform float lightning_pattern = 7.0;
uniform float lightning_speed = 3.0;
uniform float lightning_rim = 1.0;

// „Blitzen verringern“ (ConditionLookMaterial.build): Anteil des Flackerns und Aufhellens (1 = voll)
// und höchstens so viele Wechsel je Sekunde für Zucken, Entladungen und Flackern (0 = keine Grenze).
uniform float flash_factor = 1.0;
uniform float max_changes_per_s = 0.0;

// Je Sprite: Brand, Kälte (0 bis 1), eingefroren, Schock.
instance uniform vec4 conditions = vec4(0.0);
// Je Sprite: spröde, Welt-Einheiten je Bildpunkt, Fortschritt von spröde (0 bis 1), Versatz.
instance uniform vec4 extras = vec4(0.0, 1.0, 0.0, 0.0);

// Größter Abstand der Nachbar-Abfragen in Bildpunkten (weiter blutet in Nachbarbilder des Bogens).
const float MAX_RIM_TEXELS = 6.0;

varying vec2 local_position;
// Farbe der Ecke (Modulate); im Fragment ist COLOR schon mit dem Bild multipliziert.
varying vec4 vertex_color;

void vertex() {
	local_position = VERTEX;
	vertex_color = COLOR;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float bottom = mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x);
	float top = mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x);
	return mix(bottom, top, u.y);
}

float fbm(vec2 p) {
	return 0.6 * noise(p) + 0.3 * noise(p * 2.1 + 3.7) + 0.1 * noise(p * 4.3 + 1.3);
}

// Ein Tempo von Wechseln je Sekunde, gedeckelt bei „Blitzen verringern“.
float change_rate(float rate) {
	return max_changes_per_s > 0.0 ? min(rate, max_changes_per_s) : rate;
}

// Zellen (Kristalle, Facetten, Risse): x = Abstand zur nächsten Zellkante, y = Kennung der Zelle.
vec2 cells(vec2 p) {
	vec2 cell = floor(p);
	vec2 inside = fract(p);
	float nearest = 8.0;
	float second = 8.0;
	float id = 0.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 offset = vec2(float(x), float(y));
			vec2 center = offset + vec2(hash(cell + offset), hash(cell + offset + 17.0));
			float distance_to = length(center - inside);
			if (distance_to < nearest) {
				second = nearest;
				nearest = distance_to;
				id = hash(cell + offset + 31.0);
			} else if (distance_to < second) {
				second = distance_to;
			}
		}
	}
	return vec2(second - nearest, id);
}

// Deckkraft des Bildes an uv (TEXTURE lässt sich keiner Funktion übergeben, daher Makros).
#define ALPHA_AT(at) texture(TEXTURE, clamp(at, vec2(0.0), vec2(1.0))).a

// Kleinste und größte Deckkraft der vier Nachbarn im Abstand step (Rand innen und außen).
vec2 min_max4(float left, float right, float up, float down) {
	return vec2(min(min(left, right), min(up, down)), max(max(left, right), max(up, down)));
}

#define NEIGHBOUR_ALPHA(at, step) min_max4(ALPHA_AT(at - vec2(step.x, 0.0)), ALPHA_AT(at + vec2(step.x, 0.0)), ALPHA_AT(at - vec2(0.0, step.y)), ALPHA_AT(at + vec2(0.0, step.y)))

vec2 rim_step(vec2 pixel_size, float rim_world, float world_per_texel) {
	return pixel_size * clamp(rim_world / world_per_texel, 1.0, MAX_RIM_TEXELS);
}

void fragment() {
	float burn = conditions.x;
	float chill = conditions.y;
	float frozen = conditions.z;
	float shock = conditions.w;
	float brittle = extras.x;
	float world_per_texel = max(extras.y, 0.0001);
	float seed = extras.w;
	float t = TIME;

	// Schock: Der Körper zuckt in unregelmäßigen Stößen um einen Bildpunkt (kein Aufblitzen).
	float burst = 0.0;
	vec2 uv = UV;
	if (shock > 0.0) {
		float shock_step = floor(t * change_rate(lightning_speed * 6.0) + seed);
		burst = step(0.55, hash(vec2(shock_step, seed)));
		float jitter = (hash(vec2(shock_step, 7.0)) - 0.5) * 2.0 * burst * shock;
		uv += vec2(jitter * TEXTURE_PIXEL_SIZE.x, 0.0);
	}
	vec4 base = texture(TEXTURE, uv);
	vec3 color = base.rgb;
	float alpha = base.a;
	vec2 p = local_position * world_per_texel + vec2(seed * 13.0, seed * 7.0);
	// Muster nie feiner als drei Bildpunkte: Grobe Pixelbilder (große Bildpunkte) sonst als Schachbrett.
	float coarsest = 3.0 * world_per_texel;
	float gray = dot(color, vec3(0.299, 0.587, 0.114));

	if (burn > 0.0) {
		vec2 px = rim_step(TEXTURE_PIXEL_SIZE, fire_rim, world_per_texel);
		vec2 around = NEIGHBOUR_ALPHA(uv, px);
		float below = max(
			ALPHA_AT(uv + vec2(0.0, px.y)), 0.8 * ALPHA_AT(uv + vec2(0.0, 2.0 * px.y))
		);
		below = max(below, 0.6 * ALPHA_AT(uv + vec2(0.0, 3.0 * px.y)));
		below = max(below, 0.4 * ALPHA_AT(uv + vec2(0.0, 4.0 * px.y)));
		float near_body = max(below, around.y * 0.5) * (1.0 - alpha);
		vec2 fp = p / max(fire_pattern, coarsest);
		// Flammenzungen steigen auf: Das Muster wandert nach oben.
		float flame = fbm(vec2(fp.x * 1.6, fp.y + t * fire_speed * 1.8));
		float strength = burn * fire_opacity;
		float tongue = smoothstep(0.42, 0.78, flame) * near_body * strength;
		vec3 flame_color = mix(fire_color.rgb, fire_highlight.rgb, smoothstep(0.55, 0.9, flame));
		float flicker_amount = 0.4 * flash_factor;
		float flicker = 1.0 - flicker_amount
			+ flicker_amount * noise(vec2(t * change_rate(fire_speed * 4.0), seed));
		float rim = alpha * (1.0 - around.x);
		vec2 ember_cell = vec2(fp.x * 2.0, fp.y * 2.0 + t * fire_speed * 2.5);
		float ember = step(0.93, hash(floor(ember_cell)));
		ember *= smoothstep(0.45, 0.0, length(fract(ember_cell) - 0.5)) * alpha;
		// Am Körper: Glut von unten, Flammen lecken über die Ränder nach oben.
		float lick = smoothstep(0.6, 0.9, flame) * (0.15 + 0.85 * (1.0 - around.x));
		color = mix(color, color * 0.8 + fire_color.rgb * 0.3, 0.3 * strength * alpha);
		color = mix(color, flame_color, lick * strength * alpha);
		color = mix(color, fire_highlight.rgb, rim * flicker * strength);
		color += fire_highlight.rgb * ember * strength;
		float with_tongue = max(alpha, tongue);
		color = mix(color, flame_color, tongue / max(with_tongue, 0.0001));
		alpha = with_tongue;
	}

	if (chill > 0.0 || frozen > 0.0) {
		vec2 px = rim_step(TEXTURE_PIXEL_SIZE, frost_rim, world_per_texel);
		vec2 around = NEIGHBOUR_ALPHA(uv, px);
		float edge = alpha * (1.0 - around.x);
		vec2 cp = p / max(frost_pattern, coarsest);
		vec2 crystal = cells(cp);
		float lines = 1.0 - smoothstep(0.0, 0.08, crystal.x);
		// Reif kriecht von den Rändern nach innen: Je kälter, desto mehr vom Körper ist bedeckt.
		float growth = edge * 0.7 + fbm(cp * 0.7) * 0.7;
		float rime = smoothstep(1.0 - chill * 1.1, 1.12 - chill * 1.1, growth) * base.a;
		float glint_step = floor(t * change_rate(frost_speed * 2.0));
		// Funkeln: kleine runde Lichtpunkte im Reif, die in Stufen wechseln.
		vec2 glint_cell = cp * 3.0;
		float glint = step(0.97, hash(floor(glint_cell) + glint_step)) * rime;
		glint *= smoothstep(0.3, 0.0, length(fract(glint_cell) - 0.5));
		vec3 cooled = mix(color, vec3(gray) * frost_highlight.rgb * 0.9 + frost_color.rgb * 0.15, 0.45 * chill);
		vec3 rime_color = mix(frost_color.rgb, frost_highlight.rgb, 0.4 + 0.6 * lines);
		color = mix(color, cooled, base.a);
		color = mix(color, rime_color, rime * frost_opacity);
		color += frost_highlight.rgb * glint * 0.8;
		if (frozen > 0.0) {
			// Eispanzer: kantige Facetten über dem Körper, der Umriss wächst um eine Eisschicht.
			// Der Körper bleibt unter dem Eis erkennbar: Helligkeit des Bildes, Farbe des Eises.
			float facet = 0.8 + 0.3 * crystal.y;
			vec3 under = vec3(gray * 1.2 * facet) * frost_color.rgb + frost_color.rgb * 0.1;
			vec3 ice = mix(under, frost_highlight.rgb, lines * 0.7);
			color = mix(color, ice, 0.8 * frozen * frost_opacity * base.a);
			float shell = (1.0 - alpha) * around.y * frozen * frost_opacity;
			vec3 shell_color = mix(frost_color.rgb, frost_highlight.rgb, 0.5 + 0.5 * lines);
			float with_shell = max(alpha, shell);
			color = mix(color, shell_color, shell / max(with_shell, 0.0001));
			alpha = with_shell;
		}
	}

	if (brittle > 0.0) {
		vec2 cp = p / max(frost_pattern, coarsest);
		vec2 crystal = cells(cp * 0.6);
		float crack_line = 1.0 - smoothstep(0.0, 0.05, crystal.x);
		// Die Risse laufen weiter, je länger der Boss spröde ist.
		float cracked = step(hash(vec2(crystal.y, 3.0)), 0.25 + 0.75 * extras.z);
		vec3 iced = mix(color, vec3(gray) * 0.6 + frost_color.rgb * 0.55, 0.55);
		iced = mix(iced, frost_highlight.rgb, 0.1 + 0.15 * crystal.y);
		float strength = brittle * frost_opacity * base.a;
		color = mix(color, iced, strength);
		vec3 crack_color = mix(vec3(0.04, 0.1, 0.16), frost_highlight.rgb, 0.15);
		color = mix(color, crack_color, crack_line * cracked * strength);
		float sheen = smoothstep(0.92, 1.0, sin((p.x + p.y) * 0.08 - t * frost_speed * 4.0));
		color += frost_highlight.rgb * sheen * 0.25 * strength;
	}

	if (shock > 0.0) {
		vec2 px = rim_step(TEXTURE_PIXEL_SIZE, lightning_rim, world_per_texel);
		vec2 around = NEIGHBOUR_ALPHA(uv, px);
		// Die Entladungen springen ruckartig: das Muster wechselt in Stufen, nicht fließend.
		float arc_step = floor(t * change_rate(lightning_speed * 8.0) + seed);
		vec2 lp = p / max(lightning_pattern, coarsest);
		lp += vec2(hash(vec2(arc_step, 1.0)), hash(vec2(arc_step, 2.0))) * 10.0;
		float arc_noise = abs(fbm(lp) - 0.5);
		float arc = 1.0 - smoothstep(0.0, 0.07, arc_noise);
		float arc_core = 1.0 - smoothstep(0.0, 0.025, arc_noise);
		float body = max(alpha, around.y * 0.8);
		float arc_alpha = arc * body * lightning_opacity * (0.4 + 0.6 * burst * flash_factor) * shock;
		vec3 arc_color = mix(lightning_color.rgb, lightning_highlight.rgb, arc_core);
		// Ein Entladungssaum knistert in Stößen um den Umriss.
		vec2 thin = NEIGHBOUR_ALPHA(uv, TEXTURE_PIXEL_SIZE);
		float spark_cell = hash(floor(local_position) + arc_step);
		float rim_spark = alpha * (1.0 - thin.x) * step(0.45, spark_cell);
		color = mix(color, lightning_highlight.rgb, rim_spark * (0.3 + 0.7 * burst * flash_factor) * shock * lightning_opacity);
		color += lightning_color.rgb * 0.12 * burst * flash_factor * shock * alpha;
		float with_arc = max(alpha, arc_alpha);
		color = mix(color, arc_color, arc_alpha / max(with_arc, 0.0001));
		alpha = with_arc;
	}

	COLOR = vec4(color, alpha) * vertex_color;
}
