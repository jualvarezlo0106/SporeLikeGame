class_name SoupBackground
extends Node2D

const INK_COLOR: Color = Color(0.169, 0.118, 0.086, 1.0) # Walnut Ink #2B1E16
const PARCHMENT_COLOR: Color = Color(0.91, 0.847, 0.722, 1.0) # Aged Parchment #E8D8B8

const TEX_REEF_MOUND: Texture2D = preload("res://assets/art_2d/env_reef_mound.svg")
const TEX_GLOW_CORAL: Texture2D = preload("res://assets/art_2d/env_glow_coral.svg")
const TEX_PROTO_WEB: Texture2D = preload("res://assets/art_2d/env_protoplasm_web.svg")
const TEX_BIOFILM: Texture2D = preload("res://assets/art_2d/env_biofilm_lobe.svg")

var _props: Array[Dictionary] = []
var _time: float = 0.0
var _camera_pos: Vector2 = Vector2.ZERO
var _camera_zoom: float = 1.0
var _viewport_size: Vector2 = Vector2(1280.0, 720.0)
var _player_tier: int = 1
var _accent_color: Color = Color(0.42, 0.88, 0.76, 1.0)
var _nebula_color: Color = Color(0.24, 0.48, 0.58, 1.0)


func set_chunk_props(props: Array[Dictionary]) -> void:
	_props = props
	queue_redraw()


func update_view(cam_pos: Vector2, cam_zoom: float, vp_size: Vector2, player_tier: int, accent: Color = Color(0.42, 0.88, 0.76, 1.0), nebula: Color = Color(0.24, 0.48, 0.58, 1.0)) -> void:
	_camera_pos = cam_pos
	_camera_zoom = maxf(0.15, cam_zoom)
	_viewport_size = vp_size
	_player_tier = maxi(1, player_tier)
	_accent_color = accent
	_nebula_color = nebula
	queue_redraw()


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	var half_view: Vector2 = (_viewport_size / _camera_zoom) * 0.5 + Vector2(280.0, 280.0)
	var view_rect: Rect2 = Rect2(_camera_pos - half_view, half_view * 2.0)

	# === PLANO 1: Profundidad lejana (parallax 0.38x) — halos bokeh y siluetas de colonias ===
	_draw_deep_parallax_layer(view_rect)

	# === PLANO 2: Formaciones orgánicas agrupadas por chunk (arrecifes, corales, redes, biofilm) ===
	for prop: Dictionary in _props:
		var pos: Vector2 = prop["pos"]
		var radius: float = float(prop["radius"])
		if not view_rect.grow(radius * 2.2).has_point(pos):
			continue
		var kind: String = str(prop.get("kind", "reef_mound"))
		var angle: float = float(prop.get("angle", 0.0))
		var phase: float = float(prop.get("phase", 0.0))
		var tint: Color = prop.get("tint", Color.WHITE) as Color
		var breathe: float = 1.0 + sin(_time * 0.85 + phase) * 0.035

		match kind:
			"reef_mound":
				_draw_textured_prop(TEX_REEF_MOUND, pos, Vector2(radius * 2.6, radius * 1.95) * breathe, angle, tint)
			"glow_coral":
				var sway: float = sin(_time * 1.15 + phase) * 0.06
				_draw_textured_prop(TEX_GLOW_CORAL, pos, Vector2(radius * 2.1, radius * 2.1) * breathe, angle + sway, tint)
			"protoplasm_web":
				_draw_textured_prop(TEX_PROTO_WEB, pos, Vector2(radius * 2.7, radius * 2.0) * breathe, angle, tint)
			"biofilm_lobe":
				_draw_textured_prop(TEX_BIOFILM, pos, Vector2(radius * 2.5, radius * 1.9) * breathe, angle, tint)
			"vent_chimney":
				_draw_vent_chimney(pos, radius, angle, phase)
			"algal_fronds":
				_draw_algal_fronds(pos, radius, angle, phase, tint)

	# === PLANO 3: Suspensión microscópica ambiental (no interactuable) ===
	_draw_microscopic_suspension(view_rect)


func _draw_deep_parallax_layer(view_rect: Rect2) -> void:
	var scale_mult: float = pow(1.38, float(maxi(0, _player_tier - 2)))
	var step: float = 520.0 * scale_mult
	var parallax_offset: Vector2 = _camera_pos * 0.62
	var local_rect: Rect2 = Rect2(view_rect.position - parallax_offset, view_rect.size)

	var min_x: int = int(floor(local_rect.position.x / step))
	var max_x: int = int(ceil(local_rect.end.x / step))
	var min_y: int = int(floor(local_rect.position.y / step))
	var max_y: int = int(ceil(local_rect.end.y / step))

	for gx: int in range(min_x, max_x + 1):
		for gy: int in range(min_y, max_y + 1):
			var h1: float = _hash(gx, gy, 1)
			var h2: float = _hash(gx, gy, 2)
			var h3: float = _hash(gx, gy, 3)
			var base: Vector2 = Vector2((float(gx) + h1 * 0.75) * step, (float(gy) + h2 * 0.75) * step) + parallax_offset
			var r: float = (90.0 + h3 * 120.0) * scale_mult
			if h3 > 0.52:
				# Silueta translúcida lejana de colonia de biofilm / red
				var tex: Texture2D = TEX_PROTO_WEB if h1 > 0.5 else TEX_BIOFILM
				var sil_col: Color = Color(_nebula_color.r, _nebula_color.g, _nebula_color.b, 0.14)
				_draw_textured_prop(tex, base, Vector2(r * 2.4, r * 1.8), h2 * TAU, sil_col)
			else:
				# Halo bokeh suave bioluminiscente
				var glow: Color = Color(_accent_color.r, _accent_color.g, _accent_color.b, 0.08 + 0.04 * sin(_time * 0.6 + h1 * TAU))
				draw_circle(base, r * 0.62, glow)
				draw_circle(base, r * 0.28, Color(_accent_color.r, _accent_color.g, _accent_color.b, 0.11))


func _draw_microscopic_suspension(view_rect: Rect2) -> void:
	var scale_mult: float = pow(1.38, float(maxi(0, _player_tier - 2)))
	var step: float = 210.0 * scale_mult
	var min_x: int = int(floor(view_rect.position.x / step))
	var max_x: int = int(ceil(view_rect.end.x / step))
	var min_y: int = int(floor(view_rect.position.y / step))
	var max_y: int = int(ceil(view_rect.end.y / step))

	for gx: int in range(min_x, max_x + 1):
		for gy: int in range(min_y, max_y + 1):
			var h1: float = _hash(gx, gy, 11)
			var h2: float = _hash(gx, gy, 17)
			var h3: float = _hash(gx, gy, 23)
			var drift: Vector2 = Vector2(cos(_time * 0.45 + h1 * TAU), sin(_time * 0.36 + h2 * TAU)) * (16.0 * scale_mult)
			var p: Vector2 = Vector2((float(gx) + h1 * 0.9) * step, (float(gy) + h2 * 0.9) * step) + drift

			if h3 < 0.36:
				# Espora puntual bioluminiscente pulsante (estilo cielo microscópico)
				var pulse: float = 0.45 + 0.55 * (sin(_time * 1.9 + h2 * TAU) * 0.5 + 0.5)
				var r: float = (2.4 + h1 * 3.8) * scale_mult
				draw_circle(p, r * 2.4, Color(_accent_color.r, _accent_color.g, _accent_color.b, 0.16 * pulse))
				draw_circle(p, r, Color(0.95, 1.0, 0.92, 0.55 * pulse))
			elif h3 < 0.72:
				# Burbuja transparente con contorno fino de tinta y reflejo en media luna
				var r: float = (5.0 + h2 * 9.5) * scale_mult
				draw_circle(p, r, Color(0.82, 0.96, 0.98, 0.08))
				draw_arc(p, r, 0.0, TAU, 14, Color(INK_COLOR.r, INK_COLOR.g, INK_COLOR.b, 0.22), 1.6, true)
				draw_arc(p, r * 0.68, PI * 1.1, PI * 1.6, 6, Color(1.0, 1.0, 1.0, 0.38), 1.6, true)
			else:
				# Bacilo / microorganismo decorativo diminuto no interactuable
				var ang: float = h1 * TAU + sin(_time * 0.9 + h2 * TAU) * 0.4
				var len_b: float = (5.0 + h1 * 5.0) * scale_mult
				var dir: Vector2 = Vector2.from_angle(ang)
				var a: Vector2 = p - dir * len_b * 0.5
				var b: Vector2 = p + dir * len_b * 0.5
				draw_line(a, b, Color(INK_COLOR.r, INK_COLOR.g, INK_COLOR.b, 0.20), 4.6 * scale_mult, true)
				draw_line(a, b, Color(_accent_color.r, _accent_color.g, _accent_color.b, 0.26), 2.2 * scale_mult, true)


func _draw_textured_prop(tex: Texture2D, pos: Vector2, size_vec: Vector2, angle: float, tint: Color) -> void:
	draw_set_transform(pos, angle, Vector2.ONE)
	draw_texture_rect(tex, Rect2(-size_vec * 0.5, size_vec), false, tint)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_vent_chimney(pos: Vector2, r: float, angle: float, phase: float) -> void:
	var cr: float = r * 0.72
	draw_circle(pos, cr * 1.08, Color(0.16, 0.10, 0.08, 0.32))
	draw_circle(pos, cr, Color(0.722, 0.365, 0.22, 0.62))
	draw_arc(pos, cr, 0.0, TAU, 18, Color(INK_COLOR.r, INK_COLOR.g, INK_COLOR.b, 0.62), 4.2, true)
	draw_circle(pos, cr * 0.50, Color(0.16, 0.10, 0.08, 0.76))
	var glow_alpha: float = 0.35 + (sin(_time * 2.4 + phase) * 0.5 + 0.5) * 0.32
	draw_circle(pos, cr * 0.30, Color(1.0, 0.784, 0.216, glow_alpha))
	# Achurado de cómic alrededor de la fumarola
	for i: int in 5:
		var offset: float = lerpf(-cr * 0.48, cr * 0.48, float(i) / 4.0)
		var base: Vector2 = pos + Vector2(offset, cr * 0.28).rotated(angle)
		var tip: Vector2 = base + Vector2(10.0, 14.0).rotated(angle)
		draw_line(base, tip, Color(INK_COLOR.r, INK_COLOR.g, INK_COLOR.b, 0.42), 2.4, true)
	# Burbujas ascendentes desde la grieta
	for b: int in 3:
		var prog: float = fmod(_time * 0.45 + phase * 0.3 + float(b) * 0.33, 1.0)
		var bp: Vector2 = pos + Vector2(sin(_time * 2.0 + float(b)) * 12.0, -prog * cr * 1.6)
		var br: float = lerpf(4.0, 12.0, prog)
		draw_circle(bp, br, Color(1.0, 0.784, 0.216, (1.0 - prog) * 0.22))
		draw_arc(bp, br, 0.0, TAU, 10, Color(INK_COLOR.r, INK_COLOR.g, INK_COLOR.b, (1.0 - prog) * 0.30), 1.6, true)


func _draw_algal_fronds(pos: Vector2, r: float, angle: float, phase: float, tint: Color) -> void:
	for i: int in 3:
		var a: float = angle + float(i - 1) * 0.52
		var dir: Vector2 = Vector2.from_angle(a)
		var perp: Vector2 = Vector2(-dir.y, dir.x)
		var pts: PackedVector2Array = PackedVector2Array()
		for s: int in 7:
			var t: float = float(s) / 6.0
			var sway: float = sin(_time * 1.25 + phase + t * 3.1 + float(i)) * (t * 16.0)
			pts.append(pos + dir * (r * 1.25 * t) + perp * sway)
		draw_polyline(pts, Color(INK_COLOR.r, INK_COLOR.g, INK_COLOR.b, 0.46 * tint.a), 11.5, true)
		draw_polyline(pts, Color(0.42, 0.68, 0.52, 0.58 * tint.a), 6.5, true)
		var tip: Vector2 = pts[pts.size() - 1]
		draw_circle(tip, 6.2, Color(0.71, 0.94, 0.58, 0.52 * tint.a))
		draw_arc(tip, 6.2, 0.0, TAU, 10, Color(INK_COLOR.r, INK_COLOR.g, INK_COLOR.b, 0.48 * tint.a), 2.0, true)


func _hash(x: int, y: int, salt: int) -> float:
	var v: float = sin(float(x) * 127.1 + float(y) * 311.7 + float(salt) * 74.7) * 43758.5453
	return v - floor(v)
