class_name CellVisual
extends Node2D

const INK_COLOR: Color = Color(0.169, 0.118, 0.086, 1.0) # Walnut Ink #2B1E16
const PARCHMENT_COLOR: Color = Color(0.91, 0.847, 0.722, 1.0) # Aged Parchment #E8D8B8
const AMBER_COLOR: Color = Color(1.0, 0.784, 0.216, 1.0) # Amber Glow #FFC837
const SATURATION_SHADER: Shader = preload("res://shaders/cell_saturation.gdshader")

@export var body_color: Color = Color(0.42, 0.557, 0.459, 1.0)
@export var core_color: Color = Color(0.29, 0.439, 0.478, 1.0)
@export var body_radius_x: float = 28.0
@export var body_radius_y: float = 21.0
@export var length_scale: float = 1.0
@export var front_width: float = 1.0
@export var mid_width: float = 1.0
@export var rear_width: float = 1.0
@export var pattern_id: int = 0 # 0=Translúcido, 1=Motas, 2=Franjas, 3=Manto, 4=Retícula
@export var show_cilia: bool = true
@export var flagellum_count: int = 1
@export var jet_count: int = 0
@export var spike_count: int = 0
@export var toxin_count: int = 0
@export var eyespot_count: int = 1
@export var chemoreceptor_count: int = 0
@export var mouth_style: int = 0 # 0 = filter, 1 = jaw, 2 = proboscis
@export var swim_speed_factor: float = 1.0

var use_custom_design: bool = false
var saturation_level: float = 1.0
var has_chemo_target: bool = false
var chemo_target_local_angle: float = 0.0

var _design_parts: Array[Dictionary] = []
var _time: float = 0.0
var _pulse_tween: Tween = null
var _flash_tween: Tween = null


func _process(delta: float) -> void:
	_time += delta * (3.2 + swim_speed_factor * 2.8)
	queue_redraw()


func get_width_profile(u: float) -> float:
	var a: float = clampf(absf(u), 0.0, 1.0)
	var t: float = a * a * (3.0 - 2.0 * a)
	return lerpf(mid_width, front_width, t) if u >= 0.0 else lerpf(mid_width, rear_width, t)


func get_contour_point(angle: float, radial_scale: float = 1.0) -> Vector2:
	var u: float = cos(angle)
	var w: float = get_width_profile(u)
	return Vector2(
		u * body_radius_x * length_scale * radial_scale,
		sin(angle) * body_radius_y * w * radial_scale
	)


func get_contour_normal(angle: float) -> Vector2:
	var p_prev: Vector2 = get_contour_point(angle - 0.03)
	var p_next: Vector2 = get_contour_point(angle + 0.03)
	var tang: Vector2 = p_next - p_prev
	if tang.length_squared() < 0.00001:
		return Vector2.from_angle(angle)
	return Vector2(tang.y, -tang.x).normalized()


func closest_contour_angle(local_pt: Vector2) -> float:
	var best_a: float = 0.0
	var best_d: float = INF
	var samples: int = 72
	for i: int in samples:
		var a: float = -PI + float(i) * TAU / float(samples)
		var d: float = get_contour_point(a).distance_squared_to(local_pt)
		if d < best_d:
			best_d = d
			best_a = a
	for step: float in [0.04, 0.015, 0.005]:
		for k: int in range(-3, 4):
			var cand: float = wrapf(best_a + float(k) * step, -PI, PI)
			var d: float = get_contour_point(cand).distance_squared_to(local_pt)
			if d < best_d:
				best_d = d
				best_a = cand
	return best_a


func apply_cell_design(design: Dictionary) -> void:
	use_custom_design = true
	var props: Dictionary = design.get("body_proportions", {})
	length_scale = clampf(float(props.get("length_scale", 1.0)), 0.65, 1.55)
	front_width = clampf(float(props.get("front_width", 1.0)), 0.55, 1.45)
	mid_width = clampf(float(props.get("mid_width", 1.0)), 0.60, 1.50)
	rear_width = clampf(float(props.get("rear_width", 1.0)), 0.50, 1.45)

	var app: Dictionary = design.get("appearance", {})
	if app.has("body_color"):
		body_color = app["body_color"] as Color
	if app.has("core_color"):
		core_color = app["core_color"] as Color
	pattern_id = clampi(int(app.get("pattern_id", 0)), 0, 4)
	show_cilia = bool(app.get("show_cilia", true))

	_design_parts.clear()
	var c_count: int = 0
	var raw_parts: Array = design.get("placed_parts", [])
	for item: Variant in raw_parts:
		if item is Dictionary:
			var entry: Dictionary = (item as Dictionary).duplicate()
			_design_parts.append(entry)
			if (entry.get("part_id", &"") as StringName) == &"chemoreceptor":
				c_count += 1
	chemoreceptor_count = c_count
	queue_redraw()


func set_saturation(value: float) -> void:
	saturation_level = clampf(value, 0.0, 1.0)
	var mat: ShaderMaterial = material as ShaderMaterial
	if mat == null:
		mat = ShaderMaterial.new()
		mat.shader = SATURATION_SHADER
		material = mat
	mat.set_shader_parameter("saturation", saturation_level)


func get_placed_part_handles() -> Array[Dictionary]:
	var handles: Array[Dictionary] = []
	for entry: Dictionary in _design_parts:
		var uid: int = int(entry.get("uid", -1))
		var part_id: StringName = entry.get("part_id", &"") as StringName
		var ang: float = float(entry.get("angle", 0.0))
		var rot_off: float = float(entry.get("rot_offset", 0.0))
		var p_scale: float = float(entry.get("part_scale", 1.0))
		var mirror: bool = bool(entry.get("mirror", false))

		var anchor_a: Vector2 = get_contour_point(ang)
		var dir_a: float = get_contour_normal(ang).angle() + rot_off
		var is_long_part: bool = part_id == &"flagellum" or part_id == &"tail_fin" or part_id == &"stinger"
		var offset_dist: float = (13.0 if is_long_part else 8.5) * p_scale
		var hit_r: float = (13.5 if is_long_part else 11.5) * p_scale
		handles.append({
			"uid": uid,
			"part_id": part_id,
			"is_mirror": false,
			"angle": ang,
			"anchor": anchor_a,
			"center": anchor_a + Vector2.from_angle(dir_a) * offset_dist,
			"dir_angle": dir_a,
			"part_scale": p_scale,
			"rot_offset": rot_off,
			"radius": hit_r,
		})

		if mirror and absf(sin(ang)) >= 0.14:
			var ang_m: float = -ang
			var anchor_m: Vector2 = get_contour_point(ang_m)
			var dir_m: float = get_contour_normal(ang_m).angle() - rot_off
			handles.append({
				"uid": uid,
				"part_id": part_id,
				"is_mirror": true,
				"angle": ang_m,
				"anchor": anchor_m,
				"center": anchor_m + Vector2.from_angle(dir_m) * offset_dist,
				"dir_angle": dir_m,
				"part_scale": p_scale,
				"rot_offset": -rot_off,
				"radius": hit_r,
			})
	return handles


func apply_equipped_parts(parts: Array[StringName], diet: int) -> void:
	use_custom_design = false
	length_scale = 1.0
	front_width = 1.0
	mid_width = 1.0
	rear_width = 1.0
	pattern_id = 0
	show_cilia = true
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
	if use_custom_design:
		_draw_design_parts_layer(false)
		_draw_body()
		_draw_design_parts_layer(true)
		if not _has_design_part(&"eyespot"):
			_draw_default_proto_eyes()
		_draw_chemo_indicator()
		return
	_draw_flagella()
	_draw_jets()
	_draw_spikes()
	_draw_body()
	_draw_toxin_glands()
	_draw_chemoreceptors()
	_draw_mouth()
	_draw_eyes()
	_draw_chemo_indicator()


func _has_design_part(part_id: StringName) -> bool:
	for entry: Dictionary in _design_parts:
		if (entry.get("part_id", &"") as StringName) == part_id:
			return true
	return false


func _is_overlay_part(part_id: StringName) -> bool:
	return (
		part_id == &"toxin_gland"
		or part_id == &"mouth_filter"
		or part_id == &"mouth_jaw"
		or part_id == &"mouth_proboscis"
		or part_id == &"eyespot"
		or part_id == &"armor_plate"
		or part_id == &"compound_eye"
		or part_id == &"electro_organ"
	)


func _draw_design_parts_layer(overlay_layer: bool) -> void:
	for i: int in _design_parts.size():
		var entry: Dictionary = _design_parts[i]
		var part_id: StringName = entry.get("part_id", &"") as StringName
		if _is_overlay_part(part_id) != overlay_layer:
			continue
		var ang: float = float(entry.get("angle", 0.0))
		var rot_off: float = float(entry.get("rot_offset", 0.0))
		var p_scale: float = float(entry.get("part_scale", 1.0))
		var mirror: bool = bool(entry.get("mirror", false))

		var anchor_a: Vector2 = get_contour_point(ang)
		var dir_a: float = get_contour_normal(ang).angle() + rot_off
		draw_part_instance(part_id, anchor_a, dir_a, p_scale, 1.0, i, 1.0)

		if mirror and absf(sin(ang)) >= 0.14:
			var ang_m: float = -ang
			var anchor_m: Vector2 = get_contour_point(ang_m)
			var dir_m: float = get_contour_normal(ang_m).angle() - rot_off
			draw_part_instance(part_id, anchor_m, dir_m, p_scale, -1.0, i + 7, 1.0)


func draw_part_instance(part_id: StringName, anchor: Vector2, dir_angle: float, p_scale: float, mirror_sign: float, idx_seed: int, alpha_mult: float = 1.0) -> void:
	var ink: Color = Color(INK_COLOR.r, INK_COLOR.g, INK_COLOR.b, INK_COLOR.a * alpha_mult)
	var parch: Color = Color(PARCHMENT_COLOR.r, PARCHMENT_COLOR.g, PARCHMENT_COLOR.b, PARCHMENT_COLOR.a * alpha_mult)
	var amber: Color = Color(AMBER_COLOR.r, AMBER_COLOR.g, AMBER_COLOR.b, AMBER_COLOR.a * alpha_mult)
	var core_c: Color = Color(core_color.r, core_color.g, core_color.b, core_color.a * alpha_mult)

	draw_set_transform(anchor, dir_angle, Vector2(p_scale, p_scale))
	match part_id:
		&"flagellum":
			var pts: PackedVector2Array = PackedVector2Array()
			var segments: int = 7
			for s: int in segments:
				var t: float = float(s) / float(segments - 1)
				var x: float = -3.0 + t * 28.0
				var wave: float = sin(_time * 1.45 - t * 5.0 + float(idx_seed) * 1.1) * (2.5 + t * 8.5) * mirror_sign
				pts.append(Vector2(x, wave))
			draw_polyline(pts, ink, 7.2, true)
			draw_polyline(pts, core_c, 3.4, true)
		&"jet_nozzle":
			var nozzle: PackedVector2Array = PackedVector2Array([
				Vector2(-4.0, -5.0),
				Vector2(13.5, -8.2),
				Vector2(13.5, 8.2),
				Vector2(-4.0, 5.0),
			])
			var jet_col: Color = Color(0.29, 0.439, 0.478, alpha_mult)
			draw_colored_polygon(nozzle, jet_col)
			var n_closed: PackedVector2Array = nozzle.duplicate()
			n_closed.append(nozzle[0])
			draw_polyline(n_closed, ink, 2.8, true)
			draw_line(Vector2(11.0, -4.5), Vector2(11.0, 4.5), Color(0.10, 0.16, 0.19, 0.85 * alpha_mult), 2.5, true)
		&"spike":
			var tri: PackedVector2Array = PackedVector2Array([
				Vector2(-3.0, -6.0),
				Vector2(17.5, 0.0),
				Vector2(-3.0, 6.0),
			])
			draw_colored_polygon(tri, parch)
			var t_closed: PackedVector2Array = tri.duplicate()
			t_closed.append(tri[0])
			draw_polyline(t_closed, ink, 2.7, true)
		&"toxin_gland":
			var pulse: float = 0.92 + sin(_time * 1.4 + float(idx_seed)) * 0.12
			var glow_col: Color = Color(0.494, 0.851, 0.341, 0.92 * alpha_mult)
			draw_circle(Vector2(2.0, 0.0), 7.2 * pulse, ink)
			draw_circle(Vector2(2.0, 0.0), 4.9 * pulse, glow_col)
			draw_circle(Vector2(0.8, -1.6), 1.8, Color(0.84, 1.0, 0.56, 0.92 * alpha_mult))
		&"chemoreceptor":
			var sway: float = sin(_time * 1.55 + float(idx_seed) * 0.7) * 3.5 * mirror_sign
			var c_pts: PackedVector2Array = PackedVector2Array([
				Vector2(-2.0, 0.0),
				Vector2(9.0, sway * 0.5),
				Vector2(18.5, sway),
			])
			draw_polyline(c_pts, ink, 4.8, true)
			draw_polyline(c_pts, amber, 2.2, true)
			draw_circle(Vector2(18.5, sway), 3.1, ink)
			draw_circle(Vector2(18.5, sway), 1.8, amber)
		&"mouth_filter":
			draw_line(Vector2(-2.0, -8.5), Vector2(10.0, -11.0), ink, 2.9, true)
			draw_line(Vector2(0.0, -2.8), Vector2(12.0, -3.2), ink, 2.9, true)
			draw_line(Vector2(0.0, 2.8), Vector2(12.0, 3.2), ink, 2.9, true)
			draw_line(Vector2(-2.0, 8.5), Vector2(10.0, 11.0), ink, 2.9, true)
		&"mouth_jaw":
			var bite: float = absf(sin(_time * 1.15 + float(idx_seed) * 0.3)) * 3.8
			for side: int in [-1, 1]:
				var s_f: float = float(side)
				var jaw: PackedVector2Array = PackedVector2Array([
					Vector2(-4.0, s_f * 2.0),
					Vector2(15.0, s_f * (6.8 + bite)),
					Vector2(1.5, s_f * (12.0 + bite)),
				])
				draw_colored_polygon(jaw, parch)
				var j_closed: PackedVector2Array = jaw.duplicate()
				j_closed.append(jaw[0])
				draw_polyline(j_closed, ink, 2.6, true)
		&"mouth_proboscis":
			draw_line(Vector2(-3.0, 0.0), Vector2(16.5, 0.0), ink, 8.8, true)
			draw_line(Vector2(-3.0, 0.0), Vector2(16.5, 0.0), amber, 4.4, true)
			draw_circle(Vector2(16.5, 0.0), 4.6, ink)
			draw_circle(Vector2(16.5, 0.0), 2.3, parch)
		&"eyespot":
			draw_line(Vector2(-2.0, 0.0), Vector2(8.0, 0.0), ink, 4.6, true)
			draw_circle(Vector2(8.5, 0.0), 6.2, ink)
			draw_circle(Vector2(8.5, 0.0), 4.3, parch)
			draw_circle(Vector2(10.0, 0.0), 2.2, ink)
		&"cilia_band":
			var cilia_col: Color = body_color.lightened(0.28)
			cilia_col.a *= alpha_mult
			for k: int in 5:
				var by: float = lerpf(-9.0, 9.0, float(k) / 4.0)
				var cw: float = sin(_time * 1.6 + float(k) + float(idx_seed)) * 2.5 * mirror_sign
				var c_line: PackedVector2Array = PackedVector2Array([
					Vector2(-1.0, by),
					Vector2(4.0, by + cw * 0.5),
					Vector2(9.0, by + cw),
				])
				draw_polyline(c_line, ink, 3.2, true)
				draw_polyline(c_line, cilia_col, 1.4, true)
		&"tail_fin":
			var fw: float = sin(_time * 1.5 + float(idx_seed)) * 2.5 * mirror_sign
			var fin: PackedVector2Array = PackedVector2Array([
				Vector2(-3.0, -3.0),
				Vector2(14.0, -12.0 + fw),
				Vector2(21.0, 0.0),
				Vector2(14.0, 12.0 + fw),
				Vector2(-3.0, 3.0),
			])
			draw_colored_polygon(fin, Color(core_c.r, core_c.g, core_c.b, 0.85 * alpha_mult))
			var f_closed: PackedVector2Array = fin.duplicate()
			f_closed.append(fin[0])
			draw_polyline(f_closed, ink, 2.6, true)
			draw_line(Vector2.ZERO, Vector2(14.0, -7.0 + fw), ink, 1.4, true)
			draw_line(Vector2.ZERO, Vector2(14.0, 7.0 + fw), ink, 1.4, true)
		&"armor_plate":
			var hex: PackedVector2Array = PackedVector2Array([
				Vector2(-4.0, -9.0),
				Vector2(5.0, -10.0),
				Vector2(9.0, -4.0),
				Vector2(9.0, 4.0),
				Vector2(5.0, 10.0),
				Vector2(-4.0, 9.0),
			])
			draw_colored_polygon(hex, parch.darkened(0.08))
			var h_closed: PackedVector2Array = hex.duplicate()
			h_closed.append(hex[0])
			draw_polyline(h_closed, ink, 2.6, true)
			draw_polyline(PackedVector2Array([
				Vector2(1.0, -6.0),
				Vector2(4.0, 1.0),
				Vector2(1.0, 6.0),
			]), ink, 1.2, true)
		&"stinger":
			draw_circle(Vector2(1.0, 0.0), 5.5, ink)
			draw_circle(Vector2(1.0, 0.0), 3.8, Color(0.722, 0.365, 0.22, alpha_mult))
			var needle: PackedVector2Array = PackedVector2Array([
				Vector2(3.0, -3.0),
				Vector2(25.0, 0.0),
				Vector2(3.0, 3.0),
			])
			draw_colored_polygon(needle, parch)
			var st_closed: PackedVector2Array = needle.duplicate()
			st_closed.append(needle[0])
			draw_polyline(st_closed, ink, 2.4, true)
		&"compound_eye":
			draw_line(Vector2(-2.0, 0.0), Vector2(7.0, 0.0), ink, 4.2, true)
			var ocelli: Array[Vector2] = [Vector2(8.0, -3.4), Vector2(8.0, 3.4), Vector2(12.0, 0.0)]
			for op: Vector2 in ocelli:
				draw_circle(op, 3.8, ink)
				draw_circle(op, 2.7, parch)
				draw_circle(op + Vector2(1.0, 0.0), 1.3, ink)
		&"electro_organ":
			draw_circle(Vector2(3.0, 0.0), 7.2, ink)
			draw_circle(Vector2(3.0, 0.0), 5.2, Color(0.36, 0.72, 1.0, 0.95 * alpha_mult))
			if sin(_time * 3.0 + float(idx_seed)) > -0.2:
				draw_polyline(PackedVector2Array([
					Vector2(-1.0, -3.0),
					Vector2(3.0, -1.0),
					Vector2(1.0, 1.0),
					Vector2(6.0, 3.0),
				]), amber, 1.8, true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_default_proto_eyes() -> void:
	for side: float in [-1.0, 1.0]:
		var p: Vector2 = get_contour_point(side * 0.38, 0.68)
		draw_circle(p, 4.0, INK_COLOR)
		draw_circle(p, 2.5, PARCHMENT_COLOR)
		draw_circle(p + Vector2(0.8, 0.0), 1.3, INK_COLOR)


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
	# Cilios periféricos suaves ondulantes (desactivables en pintura celular)
	if show_cilia:
		var cilia_count: int = 14
		for i: int in cilia_count:
			var a: float = float(i) * TAU / float(cilia_count)
			if absf(cos(a)) > 0.88:
				continue
			var base: Vector2 = get_contour_point(a, 0.96)
			var outward: Vector2 = get_contour_normal(a)
			var tang: Vector2 = Vector2(-outward.y, outward.x)
			var wave: float = sin(_time * 1.35 + float(i) * 0.9) * 3.8
			var mid: Vector2 = base + outward * 6.0 + tang * (wave * 0.5)
			var tip: Vector2 = base + outward * 11.0 + tang * wave
			var pts: PackedVector2Array = PackedVector2Array([base, mid, tip])
			draw_polyline(pts, Color(INK_COLOR.r, INK_COLOR.g, INK_COLOR.b, 0.58), 3.4, true)
			draw_polyline(pts, body_color.lightened(0.28), 1.4, true)

	# Membrana exterior esculpida y cuerpo translúcido
	var outer: PackedVector2Array = _make_sculpted_polygon(36, 1.0)
	draw_colored_polygon(outer, body_color)

	# Patrón de piel / protoplasma personalizado (5 estilos)
	_draw_coat_pattern()

	# Anillo interior de ectoplasma claro (doble membrana)
	var ecto: PackedVector2Array = _make_sculpted_polygon(32, 0.85)
	var ecto_closed: PackedVector2Array = ecto.duplicate()
	ecto_closed.append(ecto[0])
	draw_polyline(ecto_closed, Color(0.91, 0.98, 0.95, 0.42), 2.3, true)

	# Brillo superior estilo acuarela / cómic
	var inner_hl: PackedVector2Array = _make_sculpted_polygon(24, 0.50, Vector2(2.5 * length_scale, -4.5 * mid_width))
	var hl_color: Color = body_color.lightened(0.32)
	hl_color.a = 0.46
	draw_colored_polygon(inner_hl, hl_color)

	# Núcleo con cromatina interna adaptado a proporciones
	var min_dim: float = minf(body_radius_x * length_scale, body_radius_y * mid_width)
	var nuc_pos: Vector2 = Vector2(-5.0 * length_scale, 1.2 * mid_width)
	var nuc_r: float = maxf(5.0, min_dim * 0.36)
	draw_circle(nuc_pos, nuc_r, INK_COLOR)
	draw_circle(nuc_pos, nuc_r * 0.78, core_color)
	draw_arc(nuc_pos + Vector2(-1.2, 0.0), nuc_r * 0.42, 0.4, 2.5, 8, Color(INK_COLOR.r, INK_COLOR.g, INK_COLOR.b, 0.65), 1.8, true)
	draw_circle(nuc_pos + Vector2(-1.8, -1.8), 1.6, Color(1.0, 1.0, 1.0, 0.7))

	# Mitocondria ovalada con cresta en zig-zag
	var m_pos: Vector2 = get_contour_point(0.72, 0.50)
	var m_scale: float = clampf(min_dim / 21.0, 0.7, 1.2)
	var m_pts: PackedVector2Array = _make_ellipse(m_pos, 6.2 * m_scale, 3.6 * m_scale, 12)
	draw_colored_polygon(m_pts, Color(0.90, 0.66, 0.42, 0.92))
	var m_closed: PackedVector2Array = m_pts.duplicate()
	m_closed.append(m_pts[0])
	draw_polyline(m_closed, INK_COLOR, 1.7, true)
	draw_polyline(PackedVector2Array([
		m_pos + Vector2(-3.6 * m_scale, 0.0),
		m_pos + Vector2(-1.8 * m_scale, -1.6 * m_scale),
		m_pos + Vector2(0.0, 1.6 * m_scale),
		m_pos + Vector2(1.8 * m_scale, -1.6 * m_scale),
		m_pos + Vector2(3.6 * m_scale, 0.0),
	]), INK_COLOR, 1.2, true)

	# Vacuolas translúcidas con punto especular
	var v1: Vector2 = get_contour_point(-2.35, 0.55)
	draw_circle(v1, 4.0 * m_scale, INK_COLOR)
	draw_circle(v1, 2.7 * m_scale, Color(0.91, 0.94, 0.80, 0.82))
	draw_circle(v1 + Vector2(-0.8, -0.8), 1.0, Color.WHITE)
	var v2: Vector2 = get_contour_point(-0.88, 0.52)
	draw_circle(v2, 3.0 * m_scale, Color(0.91, 0.98, 0.95, 0.58))

	# Contorno principal tinta nogal marcado
	var closed: PackedVector2Array = outer.duplicate()
	closed.append(outer[0])
	draw_polyline(closed, INK_COLOR, 4.0, true)


func _draw_coat_pattern() -> void:
	match pattern_id:
		1: # Motas orgánicas
			var pat_col: Color = Color(core_color.r, core_color.g, core_color.b, 0.42)
			var outline_col: Color = Color(INK_COLOR.r, INK_COLOR.g, INK_COLOR.b, 0.25)
			var spot_angles: Array[float] = [-2.55, -1.75, -0.95, -0.25, 0.65, 1.55, 2.40]
			var spot_radii: Array[float] = [0.62, 0.52, 0.58, 0.60, 0.48, 0.56, 0.46]
			for i: int in spot_angles.size():
				var p: Vector2 = get_contour_point(spot_angles[i], spot_radii[i])
				var r: float = 3.2 + float(i % 3) * 1.15
				draw_circle(p, r, pat_col)
				draw_arc(p, r, 0.0, TAU, 10, outline_col, 1.1, true)
		2: # Franjas curvas transversales
			var stripe_col: Color = Color(core_color.r, core_color.g, core_color.b, 0.36)
			for u_center: float in [-0.45, 0.0, 0.45]:
				var u0: float = u_center - 0.11
				var u1: float = u_center + 0.11
				var y0: float = sqrt(maxf(0.05, 1.0 - u0 * u0)) * body_radius_y * get_width_profile(u0) * 0.78
				var y1: float = sqrt(maxf(0.05, 1.0 - u1 * u1)) * body_radius_y * get_width_profile(u1) * 0.78
				var x0: float = u0 * body_radius_x * length_scale
				var x1: float = u1 * body_radius_x * length_scale
				var band: PackedVector2Array = PackedVector2Array([
					Vector2(x0, -y0),
					Vector2(x1, -y1),
					Vector2(x1, y1),
					Vector2(x0, y0),
				])
				draw_colored_polygon(band, stripe_col)
		3: # Manto dorsal/interior concéntrico
			var mantle: PackedVector2Array = _make_sculpted_polygon(28, 0.64)
			draw_colored_polygon(mantle, Color(core_color.r, core_color.g, core_color.b, 0.34))
		4: # Retícula bioluminiscente
			var net_col: Color = Color(core_color.r, core_color.g, core_color.b, 0.50)
			var nodes: Array[Vector2] = []
			for k: int in 6:
				nodes.append(get_contour_point(float(k) * TAU / 6.0, 0.56))
			for k: int in 6:
				draw_line(Vector2.ZERO, nodes[k], net_col, 1.6, true)
				draw_line(nodes[k], nodes[(k + 1) % 6], net_col, 1.4, true)
				draw_circle(nodes[k], 2.2, Color(core_color.r, core_color.g, core_color.b, 0.78))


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
	var r: float = maxf(body_radius_x * length_scale, body_radius_y * mid_width) + 22.0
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


func _make_sculpted_polygon(segments: int, radial_scale: float = 1.0, offset: Vector2 = Vector2.ZERO) -> PackedVector2Array:
	var pts: PackedVector2Array = PackedVector2Array()
	for i: int in segments:
		var a: float = float(i) * TAU / float(segments)
		pts.append(offset + get_contour_point(a, radial_scale))
	return pts


func _make_ellipse(center: Vector2, rx: float, ry: float, segments: int) -> PackedVector2Array:
	var pts: PackedVector2Array = PackedVector2Array()
	for i: int in segments:
		var a: float = float(i) * TAU / float(segments)
		pts.append(center + Vector2(cos(a) * rx, sin(a) * ry))
	return pts
