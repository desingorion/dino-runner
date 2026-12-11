shader_type canvas_item;
render_mode unshaded;

void fragment() {
	vec3 sky = mix(vec3(0.020, 0.024, 0.051), vec3(0.039, 0.059, 0.122), 1.0 - abs(UV.y * 2.0 - 1.0));
	float blue = 1.0 - smoothstep(0.0, 0.66, length(UV - vec2(0.18, 0.12)));
	float violet = 1.0 - smoothstep(0.0, 0.63, length(UV - vec2(0.85, 0.90)));
	sky = mix(sky, vec3(0.243, 0.549, 1.0), blue * 0.18);
	sky = mix(sky, vec3(0.588, 0.314, 1.0), violet * 0.16);

	vec2 grid = UV * vec2(32.0, 20.0);
	vec2 cell = floor(grid);
	float seed = fract(sin(dot(cell, vec2(127.1, 311.7))) * 43758.5453);
	vec2 point = vec2(0.22 + seed * 0.56, 0.22 + fract(seed * 17.0) * 0.56);
	float star = (1.0 - smoothstep(0.018, 0.058, length(fract(grid) - point))) * step(0.92, seed);
	COLOR = vec4(mix(sky, vec3(0.85, 0.92, 1.0), star * 0.58), COLOR.a);
}
