shader_type canvas_item;
// Zeichnet ein Control in Graustufen (gesperrte und nicht gewählte Talente).

void fragment() {
	COLOR.rgb = vec3(dot(COLOR.rgb, vec3(0.299, 0.587, 0.114)));
}
