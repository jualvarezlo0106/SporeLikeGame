shader_type canvas_item;

uniform vec4 glow_color : source_color = vec4(1.0, 0.784, 0.216, 1.0);
uniform float pulse_speed : hint_range(0.0, 10.0) = 2.6;
uniform float pulse_strength : hint_range(0.0, 0.6) = 0.16;
uniform float saturation : hint_range(0.0, 1.0) = 1.0;

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	float pulse = (sin(TIME * pulse_speed) * 0.5 + 0.5) * pulse_strength;
	vec3 boosted = mix(tex.rgb, glow_color.rgb, pulse * tex.a);
	float l = dot(boosted, vec3(0.299, 0.587, 0.114));
	boosted = mix(vec3(l), boosted, saturation);
	COLOR = vec4(boosted, tex.a);
}
