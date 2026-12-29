class_name CellEditorCanvas
extends Control

signal part_selected(uid: int)
signal part_placed(uid: int, part_id: StringName)
signal part_removed(part_id: StringName)
signal proportions_dragged()
signal action_feedback(message: String)

enum DragMode {
	NONE,
	MOVE_PART,
	ROTATE_PART,
	SCULPT_LENGTH_FRONT,
	SCULPT_LENGTH_REAR,
	SCULPT_FRONT_W,
	SCULPT_MID_W,
	SCULPT_REAR_W,
}

const INK_COLOR: Color = Color(0.169, 0.118, 0.086, 1.0) # Walnut Ink #2B1E16
const PARCHMENT_COLOR: Color = Color(0.91, 0.847, 0.722, 1.0) # Aged Parchment #E8D8B8
const AMBER_COLOR: Color = Color(1.0, 0.784, 0.216, 1.0) # Amber Glow #FFC837
const DISH_BG: Color = Color(0.085, 0.205, 0.245, 0.96)
const DISH_INNER: Color = Color(0.115, 0.275, 0.315, 0.92)
const TEAL_ACCENT: Color = Color(0.38, 0.72, 0.76, 0.35)
const HANDLE_HIT_R: float = 12.0
const ROT_KNOB_DIST: float = 28.0

var symmetry_enabled: bool = true:
	set(value):
		symmetry_enabled = value
		_queue_redraw_all()

var show_shape_handles: bool = true:
	set(value):
		show_shape_handles = value
		_queue_redraw_all()

var pending_part_id: StringName = &"":
	set(value):
		pending_part_id = value
		_queue_redraw_all()

var selected_uid: int = -1:
	set(value):
		selected_uid = value
		_queue_redraw_all()

var cell_visual: CellVisual = null

var _overlay: Control = null
var _drag_mode: DragMode = DragMode.NONE
var _drag_is_mirror: bool = false
var _hover_mode: DragMode = DragMode.NONE
var _hover_uid: int = -1
var _hover_valid: bool = false
var _hover_angle: float = 0.0
var _cell_zoom: float = 2.25


func _ready() -> void:
	clip_contents = true
	focus_mode = Control.FOCUS_CLICK
	mouse_filter = Control.MOUSE_FILTER_STOP
	custom_minimum_size = Vector2(340, 250)

	cell_visual = CellVisual.new()
	cell_visual.name = "PreviewCellVisual"
	cell_visual.swim_speed_factor = 0.35
	add_child(cell_visual)

	_overlay = Control.new()
	_overlay.name = "EditorOverlay"
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay.draw.connect(_draw_overlay)
	add_child(_overlay)

	resized.connect(_sync_visual_transform)
	mouse_exited.connect(_on_mouse_exited)
	GameState.cell_design_changed.connect(_on_design_changed)

	_sync_visual_transform()
	refresh_preview()


func refresh_preview() -> void:
	if cell_visual != null:
		cell_visual.apply_cell_design(GameState.get_cell_design())
	_queue_redraw_all()


func _process(_delta: float) -> void:
	if visible and _overlay != null:
		_overlay.queue_redraw()


func _on_design_changed(design: Dictionary) -> void:
	if cell_visual != null:
		cell_visual.apply_cell_design(design)
	_queue_redraw_all()


func _on_mouse_exited() -> void:
	_hover_valid = false
	_hover_mode = DragMode.NONE
	_hover_uid = -1
	_queue_redraw_all()


func _sync_visual_transform() -> void:
	var min_side: float = maxf(180.0, minf(size.x, size.y))
	_cell_zoom = clampf(min_side / 195.0, 1.35, 2.55)
	if cell_visual != null:
		cell_visual.position = size * 0.5
		cell_visual.scale = Vector2(_cell_zoom, _cell_zoom)
	_queue_redraw_all()


func _queue_redraw_all() -> void:
	queue_redraw()
	if _overlay != null:
		_overlay.queue_redraw()


func _to_cell_local(screen_pos: Vector2) -> Vector2:
	return (screen_pos - size * 0.5) / maxf(0.01, _cell_zoom)


func _to_canvas_pos(cell_local: Vector2) -> Vector2:
	return size * 0.5 + cell_local * _cell_zoom


func _get_sculpt_handles() -> Array[Dictionary]:
	if cell_visual == null:
		return []
	var fl: Vector2 = cell_visual.get_contour_point(0.0)
	var rl: Vector2 = cell_visual.get_contour_point(PI)
	var fw: Vector2 = cell_visual.get_contour_point(-0.68)
	var mw: Vector2 = cell_visual.get_contour_point(-PI * 0.5)
	var rw: Vector2 = cell_visual.get_contour_point(-PI + 0.68)
	return [
		{"mode": DragMode.SCULPT_LENGTH_FRONT, "pos": _to_canvas_pos(fl), "label": "Largo"},
		{"mode": DragMode.SCULPT_LENGTH_REAR, "pos": _to_canvas_pos(rl), "label": "Largo"},
		{"mode": DragMode.SCULPT_FRONT_W, "pos": _to_canvas_pos(fw), "label": "Frente"},
		{"mode": DragMode.SCULPT_MID_W, "pos": _to_canvas_pos(mw), "label": "Centro"},
		{"mode": DragMode.SCULPT_REAR_W, "pos": _to_canvas_pos(rw), "label": "Cola"},
	]


func _get_selected_rot_knob() -> Dictionary:
	if selected_uid == -1 or cell_visual == null:
		return {}
	for h: Dictionary in cell_visual.get_placed_part_handles():
		if int(h["uid"]) == selected_uid and not bool(h["is_mirror"]):
			var center_s: Vector2 = _to_canvas_pos(h["center"] as Vector2)
			var dir_a: float = float(h["dir_angle"])
			var knob_pos: Vector2 = center_s + Vector2.from_angle(dir_a) * ROT_KNOB_DIST
			return {
				"center": center_s,
				"knob": knob_pos,
				"dir_angle": dir_a,
				"part_angle": float(h["angle"]),
				"anchor": h["anchor"] as Vector2,
			}
	return {}


func _hit_test_part(screen_pos: Vector2) -> Dictionary:
	if cell_visual == null:
		return {}
	var best_h: Dictionary = {}
	var best_dist: float = INF
	var handles: Array[Dictionary] = cell_visual.get_placed_part_handles()
	for h: Dictionary in handles:
		var c_screen: Vector2 = _to_canvas_pos(h["center"] as Vector2)
		var r_screen: float = maxf(16.0, float(h["radius"]) * _cell_zoom * 0.95)
		var d: float = screen_pos.distance_to(c_screen)
		if d <= r_screen and d < best_dist:
			best_dist = d
			best_h = h
	return best_h


func _hit_test_sculpt(screen_pos: Vector2) -> DragMode:
	if not show_shape_handles or pending_part_id != &"":
		return DragMode.NONE
	for h: Dictionary in _get_sculpt_handles():
		if screen_pos.distance_to(h["pos"] as Vector2) <= HANDLE_HIT_R + 4.0:
			return h["mode"] as DragMode
	return DragMode.NONE


func _gui_input(event: InputEvent) -> void:
	if cell_visual == null:
		return

	if event is InputEventMouseMotion:
		var mm: InputEventMouseMotion = event as InputEventMouseMotion
		_hover_valid = true
		var cell_pt: Vector2 = _to_cell_local(mm.position)
		_hover_angle = cell_visual.closest_contour_angle(cell_pt)

		if _drag_mode != DragMode.NONE:
			_handle_drag(mm.position, cell_pt)
			accept_event()
			return

		# Actualizar estado visual de hover
		_hover_mode = DragMode.NONE
		_hover_uid = -1
		if pending_part_id == &"":
			var part_hit: Dictionary = _hit_test_part(mm.position)
			if not part_hit.is_empty():
				_hover_uid = int(part_hit["uid"])
			else:
				_hover_mode = _hit_test_sculpt(mm.position)
		_queue_redraw_all()
		return

	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if not mb.pressed:
			if mb.button_index == MOUSE_BUTTON_LEFT and _drag_mode != DragMode.NONE:
				_drag_mode = DragMode.NONE
				accept_event()
			return

		# Rueda del ratón para escalar o rotar la pieza seleccionada
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP or mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			if selected_uid != -1:
				var entry: Dictionary = GameState.get_placed_part(selected_uid)
				if not entry.is_empty():
					var dir: float = 1.0 if mb.button_index == MOUSE_BUTTON_WHEEL_UP else -1.0
					if mb.shift_pressed:
						var new_rot: float = float(entry["rot_offset"]) + dir * 0.10
						GameState.transform_placed_part(selected_uid, new_rot, float(entry["part_scale"]))
						action_feedback.emit("Rotación ajustada.")
					else:
						var new_scale: float = float(entry["part_scale"]) + dir * 0.06
						GameState.transform_placed_part(selected_uid, float(entry["rot_offset"]), new_scale)
						action_feedback.emit("Tamaño ajustado.")
					accept_event()
			return

		# Clic derecho: cancela brocha o quita pieza con reembolso 100%
		if mb.button_index == MOUSE_BUTTON_RIGHT:
			if pending_part_id != &"":
				pending_part_id = &""
				action_feedback.emit("Colocación cancelada.")
				accept_event()
				return
			var rm_hit: Dictionary = _hit_test_part(mb.position)
			if not rm_hit.is_empty():
				var uid: int = int(rm_hit["uid"])
				var p_id: StringName = rm_hit["part_id"] as StringName
				if GameState.remove_placed_part_by_uid(uid):
					if selected_uid == uid:
						selected_uid = -1
					AudioManager.play_sfx(&"refund")
					part_removed.emit(p_id)
					part_selected.emit(selected_uid)
					action_feedback.emit("Pieza removida con reembolso del 100% de ADN.")
				else:
					action_feedback.emit("Debes conservar al menos 1 boca en tu célula.")
				accept_event()
			return

		# Clic izquierdo
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if pending_part_id != &"":
				var place_angle: float = cell_visual.closest_contour_angle(_to_cell_local(mb.position))
				var on_axis: bool = absf(sin(place_angle)) < 0.14
				var eff_mirror: bool = symmetry_enabled and not on_axis
				var new_uid: int = GameState.buy_and_place_part(pending_part_id, place_angle, eff_mirror)
				if new_uid != -1:
					var placed_id: StringName = pending_part_id
					AudioManager.play_sfx(&"mutate")
					selected_uid = new_uid
					if not mb.shift_pressed:
						pending_part_id = &""
					part_placed.emit(new_uid, placed_id)
					part_selected.emit(selected_uid)
					action_feedback.emit("¡Mutación acoplada! Arrastra para mover, rueda para escalar.")
				else:
					action_feedback.emit("No se pudo colocar (ADN insuficiente o ranuras llenas).")
				accept_event()
				return

			# 1. ¿Pomo de rotación de la pieza seleccionada?
			var knob_info: Dictionary = _get_selected_rot_knob()
			if not knob_info.is_empty() and mb.position.distance_to(knob_info["knob"] as Vector2) <= HANDLE_HIT_R + 3.0:
				_drag_mode = DragMode.ROTATE_PART
				_drag_is_mirror = false
				accept_event()
				return

			# 2. ¿Alguna pieza colocada?
			var hit_part: Dictionary = _hit_test_part(mb.position)
			if not hit_part.is_empty():
				selected_uid = int(hit_part["uid"])
				_drag_is_mirror = bool(hit_part["is_mirror"])
				_drag_mode = DragMode.MOVE_PART
				part_selected.emit(selected_uid)
				accept_event()
				return

			# 3. ¿Nodo de esculpido corporal?
			var sculpt_hit: DragMode = _hit_test_sculpt(mb.position)
			if sculpt_hit != DragMode.NONE:
				_drag_mode = sculpt_hit
				selected_uid = -1
				part_selected.emit(-1)
				accept_event()
				return

			# 4. Clic en vacío -> deselecciona
			if selected_uid != -1:
				selected_uid = -1
				part_selected.emit(-1)
			accept_event()


func _handle_drag(screen_pos: Vector2, cell_pt: Vector2) -> void:
	match _drag_mode:
		DragMode.MOVE_PART:
			if selected_uid == -1:
				return
			var new_ang: float = cell_visual.closest_contour_angle(cell_pt)
			var on_axis: bool = absf(sin(new_ang)) < 0.14
			var eff_mirror: bool = symmetry_enabled and not on_axis
			GameState.move_placed_part(selected_uid, new_ang, eff_mirror)
		DragMode.ROTATE_PART:
			if selected_uid == -1:
				return
			var entry: Dictionary = GameState.get_placed_part(selected_uid)
			if entry.is_empty():
				return
			var p_ang: float = float(entry["angle"])
			var anchor: Vector2 = cell_visual.get_contour_point(p_ang)
			var normal_a: float = cell_visual.get_contour_normal(p_ang).angle()
			var raw_a: float = (cell_pt - anchor).angle()
			var new_rot: float = wrapf(raw_a - normal_a, -PI, PI)
			if _drag_is_mirror:
				new_rot = -new_rot
			GameState.transform_placed_part(selected_uid, new_rot, float(entry["part_scale"]))
		DragMode.SCULPT_LENGTH_FRONT:
			var l_f: float = clampf(cell_pt.x / cell_visual.body_radius_x, 0.65, 1.55)
			GameState.set_body_proportions(l_f, cell_visual.front_width, cell_visual.mid_width, cell_visual.rear_width)
			proportions_dragged.emit()
		DragMode.SCULPT_LENGTH_REAR:
			var l_r: float = clampf(-cell_pt.x / cell_visual.body_radius_x, 0.65, 1.55)
			GameState.set_body_proportions(l_r, cell_visual.front_width, cell_visual.mid_width, cell_visual.rear_width)
			proportions_dragged.emit()
		DragMode.SCULPT_FRONT_W:
			var sin_f: float = maxf(0.15, absf(sin(-0.68)))
			var w_f: float = clampf(absf(cell_pt.y) / (cell_visual.body_radius_y * sin_f), 0.55, 1.45)
			GameState.set_body_proportions(cell_visual.length_scale, w_f, cell_visual.mid_width, cell_visual.rear_width)
			proportions_dragged.emit()
		DragMode.SCULPT_MID_W:
			var w_m: float = clampf(absf(cell_pt.y) / cell_visual.body_radius_y, 0.60, 1.50)
			GameState.set_body_proportions(cell_visual.length_scale, cell_visual.front_width, w_m, cell_visual.rear_width)
			proportions_dragged.emit()
		DragMode.SCULPT_REAR_W:
			var sin_r: float = maxf(0.15, absf(sin(-PI + 0.68)))
			var w_r: float = clampf(absf(cell_pt.y) / (cell_visual.body_radius_y * sin_r), 0.50, 1.45)
			GameState.set_body_proportions(cell_visual.length_scale, cell_visual.front_width, cell_visual.mid_width, w_r)
			proportions_dragged.emit()
	_queue_redraw_all()


func _draw() -> void:
	# Fondo de placa de microscopio / Petri entintada
	var center: Vector2 = size * 0.5
	var dish_r: float = maxf(80.0, minf(size.x, size.y) * 0.475)

	draw_rect(Rect2(Vector2.ZERO, size), Color(0.14, 0.11, 0.085, 0.25))
	draw_circle(center, dish_r + 4.0, INK_COLOR)
	draw_circle(center, dish_r, DISH_BG)
	draw_circle(center, dish_r * 0.86, DISH_INNER)

	# Anillos de retícula concéntrica sutiles
	draw_arc(center, dish_r * 0.36, 0.0, TAU, 36, TEAL_ACCENT, 1.2, true)
	draw_arc(center, dish_r * 0.62, 0.0, TAU, 44, Color(TEAL_ACCENT.r, TEAL_ACCENT.g, TEAL_ACCENT.b, 0.22), 1.2, true)

	# Eje de simetría bilateral horizontal
	if symmetry_enabled:
		var x_start: float = center.x - dish_r + 12.0
		var x_end: float = center.x + dish_r - 12.0
		var step: float = 12.0
		var x: float = x_start
		while x < x_end:
			var seg_end: float = minf(x + 6.0, x_end)
			draw_line(Vector2(x, center.y), Vector2(seg_end, center.y), Color(AMBER_COLOR.r, AMBER_COLOR.g, AMBER_COLOR.b, 0.32), 1.5, true)
			x += step

	# Marcador direccional "FRENTE"
	var arrow_x: float = center.x + dish_r - 18.0
	var tri: PackedVector2Array = PackedVector2Array([
		Vector2(arrow_x + 7.0, center.y),
		Vector2(arrow_x - 3.0, center.y - 6.0),
		Vector2(arrow_x - 3.0, center.y + 6.0),
	])
	draw_colored_polygon(tri, Color(AMBER_COLOR.r, AMBER_COLOR.g, AMBER_COLOR.b, 0.78))
	draw_arc(center, dish_r, 0.0, TAU, 56, INK_COLOR, 3.8, true)

	var font: Font = get_theme_default_font()
	if font != null:
		draw_string(font, Vector2(center.x + dish_r - 78.0, center.y - 10.0), "FRENTE", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(PARCHMENT_COLOR.r, PARCHMENT_COLOR.g, PARCHMENT_COLOR.b, 0.72))
		var hint: String = "Clic en la membrana para acoplar (Clic der.: cancelar)" if pending_part_id != &"" else "Arrastra nodos (forma) o piezas · Rueda: escala · Clic der.: quitar"
		draw_string(font, Vector2(10.0, size.y - 8.0), hint, HORIZONTAL_ALIGNMENT_LEFT, size.x - 20.0, 11, Color(PARCHMENT_COLOR.r, PARCHMENT_COLOR.g, PARCHMENT_COLOR.b, 0.85))


func _draw_overlay() -> void:
	if cell_visual == null:
		return

	# 1. Hover sobre pieza ya colocada
	if pending_part_id == &"" and _hover_uid != -1 and _hover_uid != selected_uid:
		for h: Dictionary in cell_visual.get_placed_part_handles():
			if int(h["uid"]) == _hover_uid:
				var c_s: Vector2 = _to_canvas_pos(h["center"] as Vector2)
				var r_s: float = maxf(13.0, float(h["radius"]) * _cell_zoom * 0.82)
				_overlay.draw_arc(c_s, r_s, 0.0, TAU, 24, Color(PARCHMENT_COLOR.r, PARCHMENT_COLOR.g, PARCHMENT_COLOR.b, 0.8), 2.2, true)

	# 2. Anillo de selección y pomo de rotación
	if selected_uid != -1:
		for h: Dictionary in cell_visual.get_placed_part_handles():
			if int(h["uid"]) != selected_uid:
				continue
			var c_s: Vector2 = _to_canvas_pos(h["center"] as Vector2)
			var r_s: float = maxf(15.0, float(h["radius"]) * _cell_zoom * 0.90)
			if bool(h["is_mirror"]):
				_overlay.draw_arc(c_s, r_s, 0.0, TAU, 20, Color(AMBER_COLOR.r, AMBER_COLOR.g, AMBER_COLOR.b, 0.65), 2.0, true)
			else:
				_overlay.draw_arc(c_s, r_s, 0.0, TAU, 28, INK_COLOR, 4.5, true)
				_overlay.draw_arc(c_s, r_s, 0.0, TAU, 28, AMBER_COLOR, 2.5, true)

		var knob_info: Dictionary = _get_selected_rot_knob()
		if not knob_info.is_empty():
			var c_p: Vector2 = knob_info["center"] as Vector2
			var k_p: Vector2 = knob_info["knob"] as Vector2
			_overlay.draw_line(c_p, k_p, INK_COLOR, 4.0, true)
			_overlay.draw_line(c_p, k_p, AMBER_COLOR, 2.0, true)
			_overlay.draw_circle(k_p, 7.5, INK_COLOR)
			_overlay.draw_circle(k_p, 5.2, AMBER_COLOR)

	# 3. 5 nodos interactivos de esculpido de proporciones
	if show_shape_handles and pending_part_id == &"":
		for h: Dictionary in _get_sculpt_handles():
			var m: DragMode = h["mode"] as DragMode
			var pos: Vector2 = h["pos"] as Vector2
			var active: bool = (_drag_mode == m or _hover_mode == m)
			var r: float = 8.0 if active else 6.2
			var fill: Color = AMBER_COLOR if active else PARCHMENT_COLOR
			var diamond: PackedVector2Array = PackedVector2Array([
				pos + Vector2(0.0, -r),
				pos + Vector2(r, 0.0),
				pos + Vector2(0.0, r),
				pos + Vector2(-r, 0.0),
			])
			_overlay.draw_colored_polygon(diamond, fill)
			var closed: PackedVector2Array = diamond.duplicate()
			closed.append(diamond[0])
			_overlay.draw_polyline(closed, INK_COLOR, 2.2, true)

	# 4. Vista previa fantasma de pieza pendiente por colocar
	if pending_part_id != &"" and _hover_valid:
		var snap_a: float = _hover_angle
		var on_axis: bool = absf(sin(snap_a)) < 0.14
		if on_axis:
			snap_a = 0.0 if cos(snap_a) >= 0.0 else PI
		_draw_ghost_marker(snap_a, 1.0)
		if symmetry_enabled and not on_axis:
			_draw_ghost_marker(-snap_a, -1.0)


func _draw_ghost_marker(ang: float, _mirror_sign: float) -> void:
	var anchor_local: Vector2 = cell_visual.get_contour_point(ang)
	var dir_a: float = cell_visual.get_contour_normal(ang).angle()
	var anchor_s: Vector2 = _to_canvas_pos(anchor_local)
	var tip_s: Vector2 = anchor_s + Vector2.from_angle(dir_a) * (16.0 * _cell_zoom)
	_overlay.draw_line(anchor_s, tip_s, Color(INK_COLOR.r, INK_COLOR.g, INK_COLOR.b, 0.65), 6.5, true)
	_overlay.draw_line(anchor_s, tip_s, Color(AMBER_COLOR.r, AMBER_COLOR.g, AMBER_COLOR.b, 0.90), 3.4, true)
	_overlay.draw_circle(anchor_s, 7.5, Color(INK_COLOR.r, INK_COLOR.g, INK_COLOR.b, 0.78))
	_overlay.draw_circle(anchor_s, 5.0, Color(AMBER_COLOR.r, AMBER_COLOR.g, AMBER_COLOR.b, 0.95))
	_overlay.draw_circle(tip_s, 6.0, Color(PARCHMENT_COLOR.r, PARCHMENT_COLOR.g, PARCHMENT_COLOR.b, 0.68))
	_overlay.draw_arc(tip_s, 6.0, 0.0, TAU, 16, Color(INK_COLOR.r, INK_COLOR.g, INK_COLOR.b, 0.8), 1.8, true)
