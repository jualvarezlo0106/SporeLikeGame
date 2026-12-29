shader_type canvas_item;

uniform vec4 deep_color : source_color = vec4(0.08, 0.24, 0.27, 1.0);
uniform vec4 mid_color : source_color = vec4(0.14, 0.36, 0.37, 1.0);
uniform vec4 caustic_color : source_color = vec4(0.42, 0.65, 0.52, 1.0);
uniform vec2 camera_world_pos = vec2(0.0, 0.0);
uniform float camera_zoom = 1.0;
uniform vec2 viewport_size = vec2(1280.0, 720.0);
uniform float scroll_speed : hint_range(0.0, 1.0) = 0.09;
uniform float caustic_intensity : hint_range(0.0, 1.0) = 0.28;
uniform float world_scale : hint_range(0.0002, 0.01) = 0.0028;

void fragment() {
	vec2 screen_offset = (UV - vec2(0.5)) * viewport_size / max(0.05, camera_zoom);
	vec2 world_uv = (camera_world_pos + screen_offset) * world_scale;
	float t = TIME * scroll_speed;

	// Capa 1: corrientes amplias
	float macro_a = sin(world_uv.x * 0.65 + t * 1.4 + sin(world_uv.y * 0.55 - t * 0.9));
	float macro_b = cos(world_uv.y * 0.72 - t * 1.2 + cos(world_uv.x * 0.58 + t * 0.8));
	float macro_mask = smoothstep(-0.3, 0.9, (macro_a + macro_b) * 0.5);

	// Capa 2: caústicas finas tipo cómic
	vec2 q = world_uv * 2.1;
	float c1 = sin(q.x * 1.5 + t * 2.3 + sin(q.y * 1.3 - t * 1.7));
	float c2 = cos(q.y * 1.7 - t * 1.9 + cos(q.x * 1.4 + t * 1.4));
	float caustic = smoothstep(0.32, 0.92, (c1 + c2) * 0.5 + 0.5);

	// Viñeta acuática suave para dirigir el foco al organismo
	float dist = length((UV - vec2(0.5)) * vec2(1.15, 1.0));
	float vig = smoothstep(0.95, 0.18, dist);

	vec3 base = mix(deep_color.rgb, mid_color.rgb, macro_mask * 0.72 + vig * 0.28);
	vec3 col = mix(base, caustic_color.rgb, caustic * caustic_intensity * (0.45 + 0.55 * vig));
	COLOR = vec4(col, 1.0);
}
