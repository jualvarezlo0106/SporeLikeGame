shader_type canvas_item;

uniform vec4 deep_color : source_color = vec4(0.09, 0.21, 0.26, 1.0);
uniform vec4 caustic_color : source_color = vec4(0.29, 0.56, 0.60, 1.0);
uniform float scroll_speed : hint_range(0.0, 1.0) = 0.08;
uniform float caustic_intensity : hint_range(0.0, 1.0) = 0.24;
uniform float scale_factor : hint_range(1.0, 20.0) = 6.5;

void fragment() {
	vec2 p = UV * scale_factor;
	float t = TIME * scroll_speed;

	float w1 = sin(p.x * 1.4 + t * 2.1 + sin(p.y * 1.1 - t * 1.6));
	float w2 = cos(p.y * 1.6 - t * 1.8 + cos(p.x * 1.3 + t * 1.2));
	float caustic = smoothstep(0.25, 1.0, (w1 + w2) * 0.5 + 0.5);

	float ripple = sin((p.x + p.y) * 2.4 - t * 3.0) * 0.5 + 0.5;
	float mask = clamp(caustic * 0.72 + ripple * 0.28, 0.0, 1.0);

	vec3 col = mix(deep_color.rgb, caustic_color.rgb, mask * caustic_intensity);
	COLOR = vec4(col, 1.0);
}
