shader_type canvas_item;

uniform vec4 deep_color : source_color = vec4(0.08, 0.24, 0.27, 1.0);
uniform vec4 mid_color : source_color = vec4(0.14, 0.38, 0.40, 1.0);
uniform vec4 caustic_color : source_color = vec4(0.42, 0.68, 0.56, 1.0);
uniform vec4 nebula_color : source_color = vec4(0.24, 0.48, 0.58, 1.0);
uniform vec2 camera_world_pos = vec2(0.0, 0.0);
uniform float camera_zoom = 1.0;
uniform vec2 viewport_size = vec2(1280.0, 720.0);
uniform float scroll_speed : hint_range(0.0, 1.0) = 0.06;
uniform float caustic_intensity : hint_range(0.0, 1.0) = 0.30;
uniform float world_scale : hint_range(0.0002, 0.01) = 0.0018;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float amp = 0.5;
	mat2 rot = mat2(vec2(0.80, -0.60), vec2(0.60, 0.80));
	for (int i = 0; i < 3; i++) {
		v += amp * value_noise(p);
		p = rot * p * 2.04 + vec2(17.1, 31.7);
		amp *= 0.5;
	}
	return v;
}

void fragment() {
	vec2 screen_offset = (UV - vec2(0.5)) * viewport_size / max(0.05, camera_zoom);
	vec2 world_uv = (camera_world_pos + screen_offset) * world_scale;
	float t = TIME * scroll_speed;

	// Nebulosas suaves tipo acuarela de sopa primordial
	vec2 drift_a = vec2(t * 0.42, -t * 0.28);
	vec2 drift_b = vec2(-t * 0.30, t * 0.36);
	float warp = fbm(world_uv * 0.85 + drift_a);
	float cloud_main = fbm(world_uv * 1.15 + vec2(warp * 0.9, -warp * 0.6) + drift_b);
	float cloud_accent = fbm(world_uv * 1.75 - drift_a * 1.3 + vec2(4.2, 8.7));

	// Haces suaves de luz subsuperficial desde la esquina superior izquierda
	float ray_coord = (UV.x * 0.8 + UV.y * 0.45) * 4.5 + sin(t * 1.2 + UV.y * 2.0) * 0.25;
	float light_shafts = smoothstep(0.35, 0.95, sin(ray_coord) * 0.5 + 0.5) * smoothstep(1.15, 0.0, length(UV - vec2(0.18, 0.08)));

	// Caústicas orgánicas sutiles en suspensión
	float caust_n = fbm(world_uv * 3.1 + drift_a * 1.8);
	float caustic = smoothstep(0.54, 0.86, caust_n);

	// Grano acuático muy fino (evita aspecto digital plano)
	float grain = (hash21(floor((camera_world_pos + screen_offset) * 0.35)) - 0.5) * 0.035;

	// Viñeta acuática orgánica
	float dist = length((UV - vec2(0.5)) * vec2(1.08, 1.0));
	float vig = smoothstep(0.95, 0.16, dist);

	vec3 col = mix(deep_color.rgb, mid_color.rgb, smoothstep(0.22, 0.78, cloud_main) * (0.65 + 0.35 * vig));
	col = mix(col, nebula_color.rgb, smoothstep(0.38, 0.82, cloud_accent) * 0.48);
	col += caustic_color.rgb * caustic * caustic_intensity * (0.45 + 0.55 * vig);
	col += caustic_color.rgb * light_shafts * 0.12;
	col += grain;

	COLOR = vec4(clamp(col, 0.0, 1.0), 1.0);
}
