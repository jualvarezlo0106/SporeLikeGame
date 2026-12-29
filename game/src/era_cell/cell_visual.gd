class_name CellVisual
extends Node2D

const INK_COLOR: Color = Color(0.169, 0.118, 0.086, 1.0) # Walnut Ink #2B1E16
const PARCHMENT_COLOR: Color = Color(0.91, 0.847, 0.722, 1.0) # Aged Parchment #E8D8B8
const AMBER_COLOR: Color = Color(1.0, 0.784, 0.216, 1.0) # Amber Glow #FFC837

@export var body_color: Color = Color(0.42, 0.557, 0.459, 1.0)
@export var core_color: Color = Color(0.29, 0.439, 0.478, 1.0)
@export var body_radius_x: float = 28.0
@export var body_radius_y: float = 21.0
@export var flagellum_count: int = 1
@export var jet_count: int = 0
@export var spike_count: int = 0
@export var toxin_count: int = 0
@export var eyespot_count: int = 1
@export var chemoreceptor_count: int = 0
@export var mouth_style: int = 0 # 0 = filter, 1 = jaw, 2 = proboscis
@export var swim_speed_factor: float = 1.0

var has_chemo_target: bool = false
var chemo_target_local_angle: float = 0.0

var _time: float = 0.0
var _pulse_tween: Tween = null
var _flash_tween: Tween = null


func _process(delta: float) -> void:
	_time += delta * (3.2 + swim_speed_factor * 2.8)
	queue_redraw()


func apply_equipped_parts(parts: Array[StringName], diet: int) -> void:
	var f_count: int = 0
	var j_count: int = 0
	var s_count: int = 0
	var t_count: int = 0
	var e_count: int = 0
	var c_count: int = 0
	var m_style: int = 0

	var has_filter: bool = false
	var has_jaw: bool = false
	var has_proboscis: bool = false

	for id: StringName in parts:
		match id:
			&"flagellum":
				f_count += 1
			&"jet_nozzle":
				j_count += 1
			&"spike":
				s_count += 1
			&"toxin_gland":
				t_count += 1
			&"eyespot":
				e_count += 1
			&"chemoreceptor":
				c_count += 1
			&"mouth_filter":
				has_filter = true
			&"mouth_jaw":
				has_jaw = true
			&"mouth_proboscis":
				has_proboscis = true

	if has_proboscis or (has_filter and has_jaw):
		m_style = 2
	elif has_jaw:
		m_style = 1
	else:
		m_style = 0

	flagellum_count = maxi(0, f_count)
	jet_count = maxi(0, j_count)
	spike_count = maxi(0, s_count)
	toxin_count = maxi(0, t_count)
	eyespot_count = maxi(1, 1 + e_count)
	chemoreceptor_count = maxi(0, c_count)
	mouth_style = m_style

	match diet:
		GameState.DietType.HERBIVORE:
			body_color = Color(0.42, 0.557, 0.459, 1.0)
			core_color = Color(0.68, 0.85, 0.62, 1.0)
		GameState.DietType.CARNIVORE:
			body_color = Color(0.722, 0.365, 0.22, 1.0)
			core_color = Color(1.0, 0.56, 0.38, 1.0)
		GameState.DietType.OMNIVORE:
			body_color = Color(0.29, 0.58, 0.62, 1.0)
			core_color = AMBER_COLOR
	queue_redraw()


func play_eat_pulse() -> void:
	if _pulse_tween != null and _pulse_tween.is_valid():
		_pulse_tween.kill()
	scale = Vector2(1.26, 0.84)
	_pulse_tween = create_tween()
	_pulse_tween.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	_pulse_tween.tween_property(self, "scale", Vector2.ONE, 0.22)


func play_hit_flash() -> void:
	if _flash_tween != null and _flash_tween.is_valid():
		_flash_tween.kill()
	modulate = Color(1.0, 0.55, 0.48, 1.0)
	_flash_tween = create_tween()
	_flash_tween.tween_property(self, "modulate", Color.WHITE, 0.22)


func _draw() -> void:
	_draw_flagella()
	_draw_jets()
	_draw_spikes()
	_draw_body()
	_draw_toxin_glands()
	_draw_chemoreceptors()
	_draw_mouth()
	_draw_eyes()
	_draw_chemo_indicator()


func _draw_flagella() -> void:
	var total: int = mini(flagellum_count, 5)
	for i: int in total:
		var spread: float = 0.0
		if total > 1:
			spread = lerpf(-13.0, 13.0, float(i) / float(total - 1))
		var pts: PackedVector2Array = PackedVector2Array()
		var segments: int = 7
		for s: int in segments:
			var t: float = float(s) / float(segments - 1)
			var x: float = -body_radius_x + 4.0 - t * 28.0
			var wave: float = sin(_time * 1.4 - t * 5.0 + float(i) * 1.2) * (4.0 + t * 9.0)
			pts.append(Vector2(x, spread + wave))
		draw_polyline(pts, INK_COLOR, 7.5, true)
		draw_polyline(pts, core_color, 3.6, true)


func _draw_spikes() -> void:
	var pairs: int = mini(spike_count, 4)
	for i: int in pairs:
		var t: float = float(i) / float(maxi(1, pairs))
		var x_pos: float = lerpf(-8.0, 10.0, t)
		for side: int in [-1, 1]:
			var s_f: float = float(side)
			var base_a: Vector2 = Vector2(x_pos - 5.0, s_f * (body_radius_y - 3.0))
			var base_b: Vector2 = Vector2(x_pos + 6.0, s_f * (body_radius_y - 3.0))
			var tip: Vector2 = Vector2(x_pos + 1.0, s_f * (body_radius_y + 13.0))
			var tri: PackedVector2Array = PackedVector2Array([base_a, tip, base_b])
			draw_colored_polygon(tri, PARCHMENT_COLOR)
			var closed: PackedVector2Array = PackedVector2Array([base_a, tip, base_b, base_a])
			draw_polyline(closed, INK_COLOR, 2.8, true)


func _draw_body() -> void:
	# Cilios periféricos suaves ondulantes (como en referencias 1, 2 y 5)
	var cilia_count: int = 12
	for i: int in cilia_count:
		var a: float = float(i) * TAU / float(cilia_count)
		# Deja despejada la parte frontal de la boca y la trasera de flagelos
		if absf(cos(a)) > 0.88:
			continue
		var base: Vector2 = Vector2(cos(a) * (body_radius_x - 2.0), sin(a) * (body_radius_y - 2.0))
		var outward: Vector2 = Vector2(cos(a), sin(a)).normalized()
		var tang: Vector2 = Vector2(-outward.y, outward.x)
		var wave: float = sin(_time * 1.35 + float(i) * 0.9) * 3.8
		var mid: Vector2 = base + outward * 6.0 + tang * (wave * 0.5)
		var tip: Vector2 = base + outward * 11.0 + tang * wave
		var pts: PackedVector2Array = PackedVector2Array([base, mid, tip])
		draw_polyline(pts, Color(INK_COLOR.r, INK_COLOR.g, INK_COLOR.b, 0.58), 3.4, true)
		draw_polyline(pts, body_color.lightened(0.28), 1.4, true)

	# Membrana exterior y cuerpo translúcido
	var outer: PackedVector2Array = _make_ellipse(Vector2.ZERO, body_radius_x, body_radius_y, 28)
	draw_colored_polygon(outer, body_color)

	# Anillo interior de ectoplasma claro (doble membrana)
	var ecto: PackedVector2Array = _make_ellipse(Vector2.ZERO, body_radius_x * 0.86, body_radius_y * 0.82, 24)
	var ecto_closed: PackedVector2Array = ecto.duplicate()
	ecto_closed.append(ecto[0])
	draw_polyline(ecto_closed, Color(0.91, 0.98, 0.95, 0.42), 2.4, true)

	# Brillo superior estilo acuarela / cómic
	var inner_hl: PackedVector2Array = _make_ellipse(Vector2(3.0, -5.5), body_radius_x * 0.58, body_radius_y * 0.42, 20)
	var hl_color: Color = body_color.lightened(0.32)
	hl_color.a = 0.52
	draw_colored_polygon(inner_hl, hl_color)

	# Núcleo con cromatina interna
	var nuc_pos: Vector2 = Vector2(-5.5, 1.5)
	var nuc_r: float = body_radius_y * 0.42
	draw_circle(nuc_pos, nuc_r, INK_COLOR)
	draw_circle(nuc_pos, nuc_r * 0.78, core_color)
	draw_arc(nuc_pos + Vector2(-1.5, 0.0), nuc_r * 0.42, 0.4, 2.5, 8, Color(INK_COLOR.r, INK_COLOR.g, INK_COLOR.b, 0.65), 1.8, true)
	draw_circle(nuc_pos + Vector2(-2.2, -2.2), 1.8, Color(1.0, 1.0, 1.0, 0.7))

	# Mitocondria ovalada con cresta en zig-zag
	var m_pos: Vector2 = Vector2(7.0, 6.5)
	var m_pts: PackedVector2Array = _make_ellipse(m_pos, 7.0, 4.0, 12)
	draw_colored_polygon(m_pts, Color(0.90, 0.66, 0.42, 0.92))
	var m_closed: PackedVector2Array = m_pts.duplicate()
	m_closed.append(m_pts[0])
	draw_polyline(m_closed, INK_COLOR, 1.8, true)
	draw_polyline(PackedVector2Array([
		m_pos + Vector2(-4.0, 0.0),
		m_pos + Vector2(-2.0, -1.8),
		m_pos + Vector2(0.0, 1.8),
		m_pos + Vector2(2.0, -1.8),
		m_pos + Vector2(4.0, 0.0),
	]), INK_COLOR, 1.3, true)

	# Vacuolas translúcidas con punto especular
	draw_circle(Vector2(-13.0, -7.0), 4.4, INK_COLOR)
	draw_circle(Vector2(-13.0, -7.0), 3.0, Color(0.91, 0.94, 0.80, 0.82))
	draw_circle(Vector2(-13.8, -7.8), 1.1, Color.WHITE)
	draw_circle(Vector2(6.0, -9.0), 3.2, Color(0.91, 0.98, 0.95, 0.58))

	# Contorno principal tinta nogal marcado
	var closed: PackedVector2Array = outer.duplicate()
	closed.append(outer[0])
	draw_polyline(closed, INK_COLOR, 4.0, true)


func _draw_jets() -> void:
	var total: int = mini(jet_count, 3)
	for i: int in total:
		var y_off: float = 0.0
		if total > 1:
			y_off = lerpf(-10.0, 10.0, float(i) / float(total - 1))
		var nozzle: PackedVector2Array = PackedVector2Array([
			Vector2(-body_radius_x + 4.0, y_off - 5.0),
			Vector2(-body_radius_x - 13.0, y_off - 8.0),
			Vector2(-body_radius_x - 13.0, y_off + 8.0),
			Vector2(-body_radius_x + 4.0, y_off + 5.0),
		])
		draw_colored_polygon(nozzle, Color(0.29, 0.439, 0.478, 1.0))
		var closed: PackedVector2Array = nozzle.duplicate()
		closed.append(nozzle[0])
		draw_polyline(closed, INK_COLOR, 2.8, true)


func _draw_toxin_glands() -> void:
	if toxin_count <= 0:
		return
	var glow_col: Color = Color(0.494, 0.851, 0.341, 0.92)
	var pulse: float = 0.9 + sin(_time * 1.4) * 0.14
	for side: int in [-1, 1]:
		var p: Vector2 = Vector2(-10.0, float(side) * (body_radius_y - 3.0))
		draw_circle(p, 7.2 * pulse, INK_COLOR)
		draw_circle(p, 4.8 * pulse, glow_col)
		draw_circle(p + Vector2(-1.2, -1.2), 1.8, Color(0.84, 1.0, 0.56, 0.9))


func _draw_chemoreceptors() -> void:
	if chemoreceptor_count <= 0:
		return
	var sway: float = sin(_time * 1.6) * 3.5
	for side: int in [-1, 1]:
		var s_f: float = float(side)
		var base: Vector2 = Vector2(body_radius_x * 0.25, s_f * (body_radius_y - 2.0))
		var mid: Vector2 = base + Vector2(9.0, s_f * 10.0 + sway * 0.5)
		var tip: Vector2 = base + Vector2(18.0, s_f * 15.0 + sway)
		var pts: PackedVector2Array = PackedVector2Array([base, mid, tip])
		draw_polyline(pts, INK_COLOR, 5.0, true)
		draw_polyline(pts, AMBER_COLOR, 2.2, true)
		draw_circle(tip, 3.0, INK_COLOR)
		draw_circle(tip, 1.7, AMBER_COLOR)


func _draw_chemo_indicator() -> void:
	if chemoreceptor_count <= 0 or not has_chemo_target:
		return
	var r: float = body_radius_x + 22.0
	var a: float = chemo_target_local_angle
	var tip: Vector2 = Vector2(cos(a) * (r + 8.0), sin(a) * (r + 8.0))
	var left: Vector2 = Vector2(cos(a - 0.16) * r, sin(a - 0.16) * r)
	var right: Vector2 = Vector2(cos(a + 0.16) * r, sin(a + 0.16) * r)
	var tri: PackedVector2Array = PackedVector2Array([left, tip, right])
	draw_colored_polygon(tri, AMBER_COLOR)
	var closed: PackedVector2Array = PackedVector2Array([left, tip, right, left])
	draw_polyline(closed, INK_COLOR, 2.2, true)


func _draw_mouth() -> void:
	var front_x: float = body_radius_x - 2.0
	match mouth_style:
		0: # Boca de filtro (herbívoro)
			draw_line(Vector2(front_x - 2.0, -9.0), Vector2(front_x + 9.0, -11.0), INK_COLOR, 3.0, true)
			draw_line(Vector2(front_x, -3.0), Vector2(front_x + 11.0, -3.0), INK_COLOR, 3.0, true)
			draw_line(Vector2(front_x, 3.0), Vector2(front_x + 11.0, 3.0), INK_COLOR, 3.0, true)
			draw_line(Vector2(front_x - 2.0, 9.0), Vector2(front_x + 9.0, 11.0), INK_COLOR, 3.0, true)
		1: # Mandíbula (carnívoro)
			var bite: float = absf(sin(_time * 1.1)) * 4.0
			for side: int in [-1, 1]:
				var s_f: float = float(side)
				var jaw: PackedVector2Array = PackedVector2Array([
					Vector2(front_x - 4.0, s_f * 2.0),
					Vector2(front_x + 14.0, s_f * (7.0 + bite)),
					Vector2(front_x + 1.0, s_f * (12.0 + bite)),
				])
				draw_colored_polygon(jaw, PARCHMENT_COLOR)
				var closed: PackedVector2Array = jaw.duplicate()
				closed.append(jaw[0])
				draw_polyline(closed, INK_COLOR, 2.8, true)
		2: # Probóscide (omnívoro)
			draw_line(Vector2(front_x - 2.0, 0.0), Vector2(front_x + 16.0, 0.0), INK_COLOR, 9.0, true)
			draw_line(Vector2(front_x - 2.0, 0.0), Vector2(front_x + 16.0, 0.0), AMBER_COLOR, 4.5, true)
			draw_circle(Vector2(front_x + 16.0, 0.0), 4.5, INK_COLOR)
			draw_circle(Vector2(front_x + 16.0, 0.0), 2.3, PARCHMENT_COLOR)


func _draw_eyes() -> void:
	var total: int = mini(eyespot_count, 5)
	for i: int in total:
		var angle: float = 0.0
		if total == 1:
			angle = 0.0
		elif total == 2:
			angle = -0.45 if i == 0 else 0.45
		else:
			angle = lerpf(-0.9, 0.9, float(i) / float(total - 1))
		var base: Vector2 = Vector2(cos(angle) * (body_radius_x * 0.55), sin(angle) * (body_radius_y * 0.78))
		var eye_pos: Vector2 = base + Vector2(cos(angle) * 7.0, sin(angle) * 8.0)
		draw_line(base, eye_pos, INK_COLOR, 4.5, true)
		draw_circle(eye_pos, 6.2, INK_COLOR)
		draw_circle(eye_pos, 4.3, PARCHMENT_COLOR)
		draw_circle(eye_pos + Vector2(1.4, 0.0), 2.2, INK_COLOR)


func _make_ellipse(center: Vector2, rx: float, ry: float, segments: int) -> PackedVector2Array:
	var pts: PackedVector2Array = PackedVector2Array()
	for i: int in segments:
		var a: float = float(i) * TAU / float(segments)
		pts.append(center + Vector2(cos(a) * rx, sin(a) * ry))
	return pts
