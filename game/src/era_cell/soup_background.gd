class_name SoupBackground
extends Node2D

const INK_COLOR: Color = Color(0.169, 0.118, 0.086, 1.0) # Walnut Ink #2B1E16
const PARCHMENT_COLOR: Color = Color(0.91, 0.847, 0.722, 1.0) # Aged Parchment #E8D8B8

var _props: Array[Dictionary] = []
var _time: float = 0.0
var _camera_pos: Vector2 = Vector2.ZERO
var _camera_zoom: float = 1.0
var _viewport_size: Vector2 = Vector2(1280.0, 720.0)
var _player_tier: int = 1


func set_chunk_props(props: Array[Dictionary]) -> void:
	_props = props
	queue_redraw()


func update_view(cam_pos: Vector2, cam_zoom: float, vp_size: Vector2, player_tier: int) -> void:
	_camera_pos = cam_pos
	_camera_zoom = maxf(0.15, cam_zoom)
	_viewport_size = vp_size
	_player_tier = maxi(1, player_tier)
	queue_redraw()


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	var half_view: Vector2 = (_viewport_size / _camera_zoom) * 0.5 + Vector2(220.0, 220.0)
	var view_rect: Rect2 = Rect2(_camera_pos - half_view, half_view * 2.0)

	# 1. Retícula orgánica de fondo con parallax suave que refuerza el sentido de avance infinito
	var grid_step: float = 280.0 * pow(1.38, float(maxi(0, _player_tier - 2)))
	var min_gx: int = int(floor((view_rect.position.x) / grid_step))
	var max_gx: int = int(ceil((view_rect.end.x) / grid_step))
	var min_gy: int = int(floor((view_rect.position.y) / grid_step))
	var max_gy: int = int(ceil((view_rect.end.y) / grid_step))

	for gx: int in range(min_gx, max_gx + 1):
		for gy: int in range(min_gy, max_gy + 1):
			var hash_v: float = absf(sin(float(gx) * 12.9898 + float(gy) * 78.233))
			var drift: Vector2 = Vector2(cos(_time * 0.3 + hash_v * TAU), sin(_time * 0.24 + hash_v * TAU)) * 12.0
			var p: Vector2 = Vector2(float(gx) * grid_step, float(gy) * grid_step) + drift
			var r: float = 8.0 + hash_v * 18.0
			draw_circle(p, r, Color(0.91, 0.847, 0.722, 0.05))
			draw_arc(p, r, 0.0, TAU, 12, Color(0.169, 0.118, 0.086, 0.16), 2.0, true)

	# 2. Props artísticos entintados por bioma con culling de cámara
	for prop: Dictionary in _props:
		var pos: Vector2 = prop["pos"]
		var radius: float = prop["radius"]
		if not view_rect.grow(radius * 1.6).has_point(pos):
			continue
		var biome: int = int(prop["biome"])
		var angle: float = float(prop["angle"])
		var phase: float = float(prop["phase"])
		var variant: int = int(prop["variant"])

		match biome:
			MicrobialWorldGen.BiomeType.ALGAL_SHALLOWS:
				_draw_algal_prop(pos, radius, angle, phase, variant)
			MicrobialWorldGen.BiomeType.THERMAL_VENTS:
				_draw_vent_prop(pos, radius, angle, phase, variant)
			MicrobialWorldGen.BiomeType.BIOLUM_ABYSS:
				_draw_biolum_prop(pos, radius, angle, phase, variant)
			MicrobialWorldGen.BiomeType.SILT_CURRENTS:
				_draw_silt_prop(pos, radius, angle, phase, variant)


func _draw_algal_prop(pos: Vector2, r: float, angle: float, phase: float, variant: int) -> void:
	if variant == 0:
		# Anillo coralino con tinta nogal
		draw_circle(pos, r * 0.72, Color(0.42, 0.557, 0.459, 0.22))
		draw_arc(pos, r * 0.72, 0.0, TAU, 24, Color(0.169, 0.118, 0.086, 0.34), 4.0, true)
		draw_circle(pos, r * 0.40, Color(0.08, 0.24, 0.27, 0.32))
		draw_arc(pos, r * 0.40, 0.0, TAU, 18, Color(0.71, 0.87, 0.49, 0.28), 2.5, true)
	else:
		# Frondas de algas ondulantes
		for i: int in 3:
			var a: float = angle + float(i - 1) * 0.55
			var pts: PackedVector2Array = PackedVector2Array()
			for s: int in 6:
				var t: float = float(s) / 5.0
				var sway: float = sin(_time * 1.1 + phase + t * 3.0 + float(i)) * (t * 14.0)
				var dir: Vector2 = Vector2.from_angle(a)
				var perp: Vector2 = Vector2(-dir.y, dir.x)
				pts.append(pos + dir * (r * 1.15 * t) + perp * sway)
			draw_polyline(pts, Color(0.169, 0.118, 0.086, 0.30), 11.0, true)
			draw_polyline(pts, Color(0.42, 0.557, 0.459, 0.38), 6.0, true)
			draw_circle(pts[pts.size() - 1], 5.5, Color(0.71, 0.87, 0.49, 0.34))


func _draw_vent_prop(pos: Vector2, r: float, angle: float, phase: float, variant: int) -> void:
	# Chimenea hidrotermal terracota con achurado y brillo ámbar
	var cr: float = r * 0.65
	draw_circle(pos, cr, Color(0.722, 0.365, 0.22, 0.26))
	draw_arc(pos, cr, 0.0, TAU, 16, Color(0.169, 0.118, 0.086, 0.42), 4.5, true)
	draw_circle(pos, cr * 0.48, Color(0.16, 0.11, 0.09, 0.52))
	var glow_alpha: float = 0.20 + (sin(_time * 2.2 + phase) * 0.5 + 0.5) * 0.22
	draw_circle(pos, cr * 0.28, Color(1.0, 0.784, 0.216, glow_alpha))

	# Achurado de cómic en un costado
	if variant != 2:
		for i: int in 4:
			var offset: float = lerpf(-cr * 0.45, cr * 0.45, float(i) / 3.0)
			var base: Vector2 = pos + Vector2(offset, cr * 0.2).rotated(angle)
			var tip: Vector2 = base + Vector2(12.0, 14.0).rotated(angle)
			draw_line(base, tip, Color(0.169, 0.118, 0.086, 0.28), 2.4, true)


func _draw_biolum_prop(pos: Vector2, r: float, angle: float, phase: float, _variant: int) -> void:
	# Red micelial / orgánica luminosa (inspirada en era_celular_galeria.md)
	var pulse: float = 0.75 + sin(_time * 1.8 + phase) * 0.25
	var spokes: int = 4
	var nodes: PackedVector2Array = PackedVector2Array()
	for i: int in spokes:
		var a: float = angle + float(i) * TAU / float(spokes)
		var end_pt: Vector2 = pos + Vector2.from_angle(a) * (r * 0.85)
		nodes.append(end_pt)
		draw_line(pos, end_pt, Color(0.169, 0.118, 0.086, 0.30), 8.0, true)
		draw_line(pos, end_pt, Color(0.43, 0.30, 0.62, 0.36), 4.0, true)
		draw_circle(end_pt, 7.0, Color(0.30, 0.88, 0.82, 0.26 * pulse))
		draw_arc(end_pt, 7.0, 0.0, TAU, 12, Color(0.169, 0.118, 0.086, 0.32), 2.0, true)
	draw_circle(pos, r * 0.26, Color(0.30, 0.88, 0.82, 0.20 * pulse))
	draw_arc(pos, r * 0.26, 0.0, TAU, 16, Color(0.43, 0.30, 0.62, 0.36), 3.0, true)


func _draw_silt_prop(pos: Vector2, r: float, angle: float, phase: float, variant: int) -> void:
	if variant == 0:
		# Microfósil espiral en pergamino
		var pts: PackedVector2Array = PackedVector2Array()
		for i: int in 18:
			var t: float = float(i) / 17.0
			var a: float = angle + t * TAU * 1.7
			var rad: float = r * 0.12 + t * r * 0.58
			pts.append(pos + Vector2.from_angle(a) * rad)
		draw_polyline(pts, Color(0.169, 0.118, 0.086, 0.28), 6.0, true)
		draw_polyline(pts, Color(0.91, 0.847, 0.722, 0.22), 2.6, true)
	else:
		# Líneas de corriente estilo cómic
		var dir: Vector2 = Vector2.from_angle(angle)
		var perp: Vector2 = Vector2(-dir.y, dir.x)
		var slide: float = sin(_time * 0.75 + phase) * 18.0
		for row: int in [-1, 0, 1]:
			var start_p: Vector2 = pos + perp * (float(row) * 18.0) - dir * (r * 0.7 - slide)
			var end_p: Vector2 = start_p + dir * (r * 1.2)
			draw_line(start_p, end_p, Color(0.91, 0.847, 0.722, 0.18), 2.6, true)
			draw_line(start_p + Vector2(0.0, 2.5), end_p + Vector2(0.0, 2.5), Color(0.169, 0.118, 0.086, 0.18), 1.8, true)
