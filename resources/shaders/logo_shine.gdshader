shader_type canvas_item;
// V20.6: destello que recorre el logo dorado en diagonal cada pocos segundos.

uniform float period = 3.6;
uniform float width = 0.09;
uniform float strength = 0.85;

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	float t = fract(TIME / period) * 1.8 - 0.4;
	float d = abs((UV.x + UV.y * 0.45) - t * 1.45);
	float band = smoothstep(width, 0.0, d);
	// Solo brilla donde el logo es claro (oro, crema), no en el contorno oscuro.
	float lum = dot(tex.rgb, vec3(0.299, 0.587, 0.114));
	float mask = smoothstep(0.25, 0.65, lum);
	COLOR = vec4(tex.rgb + vec3(1.0, 0.97, 0.85) * band * mask * strength, tex.a);
}
