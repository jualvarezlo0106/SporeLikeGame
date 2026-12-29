class_name CellEditor
extends Control

signal closed()

const BODY_SWATCHES: Array[Color] = [
	Color(0.42, 0.557, 0.459, 1.0), # Dusty Sage
	Color(0.29, 0.58, 0.62, 1.0),   # Teal Primordial
	Color(0.722, 0.365, 0.22, 1.0), # Terracotta
	Color(0.84, 0.62, 0.26, 1.0),   # Ocre Ámbar
	Color(0.43, 0.36, 0.62, 1.0),   # Índigo Micelio
	Color(0.68, 0.34, 0.48, 1.0),   # Coral Vino
	Color(0.32, 0.64, 0.44, 1.0),   # Musgo Esmeralda
	Color(0.56, 0.52, 0.44, 1.0),   # Quitina Fósil
]

const CORE_SWATCHES: Array[Color] = [
	Color(1.0, 0.784, 0.216, 1.0),  # Amber Glow
	Color(0.68, 0.85, 0.62, 1.0),   # Clorofila
	Color(1.0, 0.56, 0.38, 1.0),    # Brasa Coral
	Color(0.42, 0.90, 0.94, 1.0),   # Cian Biolum
	Color(0.82, 0.62, 1.0, 1.0),    # Espora Violeta
	Color(0.95, 0.90, 0.74, 1.0),   # Pergamino
	Color(0.52, 0.92, 0.42, 1.0),   # Toxina Lima
	Color(0.94, 0.42, 0.56, 1.0),   # Magenta Suave
]

const PATTERN_NAMES: Array[String] = [
	"Translúcido",
	"Motas",
	"Franjas",
	"Manto",
	"Retícula",
]

var _active_category: int = -1 # -1 = Todas
var _updating_ui: bool = false

var _len_slider: HSlider = null
var _front_slider: HSlider = null
var _mid_slider: HSlider = null
var _rear_slider: HSlider = null
var _cilia_btn: Button = null
var _pattern_buttons: Array[Button] = []

@onready var symmetry_btn: Button = %SymmetryToggleBtn
@onready var dna_label: Label = %EditorDNALabel
@onready var tab_parts_btn: Button = %TabPartsBtn
@onready var tab_paint_btn: Button = %TabPaintBtn
@onready var parts_pane: VBoxContainer = %PartsPane
@onready var category_bar: HBoxContainer = %CategoryBar
@onready var catalog_list: VBoxContainer = %CatalogList
@onready var shape_paint_pane: ScrollContainer = %ShapePaintPane
@onready var shape_paint_vbox: VBoxContainer = %ShapePaintVBox
@onready var editor_canvas: CellEditorCanvas = %EditorCanvas
@onready var selected_label: Label = %SelectedPartLabel
@onready var rot_slider: HSlider = %PartRotSlider
@onready var scale_slider: HSlider = %PartScaleSlider
@onready var mirror_btn: Button = %PartMirrorBtn
@onready var remove_btn: Button = %RemovePartBtn
@onready var equipped_list: VBoxContainer = %EquippedList
@onready var stats_label: Label = %StatsSummaryLabel
@onready var status_label: Label = %StatusLabel
@onready var close_btn: Button = %CloseEditorButton


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	close_btn.pressed.connect(func() -> void: closed.emit())
	symmetry_btn.toggled.connect(_on_symmetry_toggled)
	tab_parts_btn.pressed.connect(func() -> void: _switch_left_tab(true))
	tab_paint_btn.pressed.connect(func() -> void: _switch_left_tab(false))

	editor_canvas.part_selected.connect(_on_canvas_part_selected)
	editor_canvas.part_placed.connect(_on_canvas_part_placed)
	editor_canvas.part_removed.connect(_on_canvas_part_removed)
	editor_canvas.proportions_dragged.connect(_sync_proportion_sliders)
	editor_canvas.action_feedback.connect(func(msg: String) -> void: status_label.text = msg)

	rot_slider.value_changed.connect(_on_inspector_transform_changed)
	scale_slider.value_changed.connect(_on_inspector_transform_changed)
	mirror_btn.toggled.connect(_on_inspector_mirror_toggled)
	remove_btn.pressed.connect(_on_inspector_remove_pressed)

	_build_category_bar()
	_build_shape_paint_controls()

	GameState.dna_changed.connect(func(_v: int) -> void:
		if visible:
			refresh()
	)
	GameState.parts_changed.connect(func(_p: Array[StringName]) -> void:
		if visible:
			refresh()
	)
	GameState.cell_design_changed.connect(func(_d: Dictionary) -> void:
		if visible:
			_sync_proportion_sliders()
			_sync_inspector()
			_sync_paint_controls()
	)


func _unhandled_key_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey:
		var ke: InputEventKey = event as InputEventKey
		if ke.pressed and (ke.keycode == KEY_DELETE or ke.keycode == KEY_BACKSPACE):
			if editor_canvas.selected_uid != -1:
				_on_inspector_remove_pressed()
				get_viewport().set_input_as_handled()


func open_editor() -> void:
	editor_canvas.pending_part_id = &""
	editor_canvas.selected_uid = -1
	editor_canvas.refresh_preview()
	status_label.text = "Arrastra los nodos para esculpir el cuerpo, o elige una pieza y haz clic en la membrana."
	_switch_left_tab(true)
	visible = true
	refresh()
	close_btn.grab_focus()


func refresh() -> void:
	dna_label.text = "ADN: %d | Estrato %d/5 (x%.2f) | %d/%d" % [
		GameState.dna_points,
		GameState.scale_tier,
		GameState.organism_scale,
		GameState.placed_parts.size(),
		GameState.get_max_equipped_parts(),
	]
	close_btn.text = "¡Mutar y Emerger!" if GameState.did_mutate_in_editor_session() else "Volver al Océano"

	_rebuild_catalog()
	_rebuild_equipped_list()
	_sync_proportion_sliders()
	_sync_paint_controls()
	_sync_inspector()

	var stats: Dictionary = GameState.get_computed_stats()
	var abilities: PackedStringArray = PackedStringArray()
	if int(stats.get("toxin_level", 0)) > 0:
		abilities.append("Toxina (Q) Nv.%d" % int(stats["toxin_level"]))
	if int(stats.get("chemoreceptor_level", 0)) > 0:
		abilities.append("Guía Química")
	var ability_line: String = ("\nHab: " + ", ".join(abilities)) if abilities.size() > 0 else ""

	stats_label.text = (
		"Dieta: %s\n" % GameState.get_diet_label()
		+ "Rasgo: %s\n" % GameState.get_consequence_trait_label()
		+ "Vel: %d | Salud: %d\n" % [int(roundf(stats["speed"])), int(roundf(stats["max_health"]))]
		+ "Atq: %d | Visión: +%d%%%s" % [int(roundf(stats["attack"])), int(roundf(float(stats["vision_bonus"]) * 100.0)), ability_line]
	)


func _switch_left_tab(show_parts: bool) -> void:
	parts_pane.visible = show_parts
	shape_paint_pane.visible = not show_parts
	tab_parts_btn.button_pressed = show_parts
	tab_paint_btn.button_pressed = not show_parts
	if not show_parts:
		editor_canvas.pending_part_id = &""
		status_label.text = "Ajusta proporciones con deslizadores o arrastrando los diamantes de la célula."


func _build_category_bar() -> void:
	var cats: Array[Array] = [
		[-1, "Todas"],
		[int(CellPartData.PartCategory.MOUTH), "Bocas"],
		[int(CellPartData.PartCategory.PROPULSION), "Prop."],
		[int(CellPartData.PartCategory.DEFENSE), "Def."],
		[int(CellPartData.PartCategory.SENSOR), "Sens."],
	]
	for item: Array in cats:
		var cat_id: int = int(item[0])
		var lbl: String = str(item[1])
		var btn: Button = Button.new()
		btn.text = lbl
		btn.custom_minimum_size = Vector2(0, 28)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.add_theme_font_size_override("font_size", 11)
		btn.pressed.connect(func() -> void:
			_active_category = cat_id
			_rebuild_catalog()
		)
		category_bar.add_child(btn)


func _build_shape_paint_controls() -> void:
	var shape_lbl: Label = Label.new()
	shape_lbl.text = "Proporciones del Cuerpo"
	shape_lbl.add_theme_font_size_override("font_size", 13)
	shape_paint_vbox.add_child(shape_lbl)

	_len_slider = _add_prop_slider("Largo", 0.65, 1.55)
	_front_slider = _add_prop_slider("Ancho Frontal", 0.55, 1.45)
	_mid_slider = _add_prop_slider("Ancho Medio", 0.60, 1.50)
	_rear_slider = _add_prop_slider("Ancho Trasero", 0.50, 1.45)

	var reset_shape_btn: Button = Button.new()
	reset_shape_btn.text = "Restablecer Forma"
	reset_shape_btn.custom_minimum_size = Vector2(0, 30)
	reset_shape_btn.pressed.connect(func() -> void:
		GameState.reset_body_proportions()
		status_label.text = "Proporciones restablecidas."
	)
	shape_paint_vbox.add_child(reset_shape_btn)

	shape_paint_vbox.add_child(HSeparator.new())

	var body_col_lbl: Label = Label.new()
	body_col_lbl.text = "Color de Membrana"
	body_col_lbl.add_theme_font_size_override("font_size", 13)
	shape_paint_vbox.add_child(body_col_lbl)
	shape_paint_vbox.add_child(_make_swatch_grid(BODY_SWATCHES, true))

	var core_col_lbl: Label = Label.new()
	core_col_lbl.text = "Color Núcleo / Patrón"
	core_col_lbl.add_theme_font_size_override("font_size", 13)
	shape_paint_vbox.add_child(core_col_lbl)
	shape_paint_vbox.add_child(_make_swatch_grid(CORE_SWATCHES, false))

	var reset_col_btn: Button = Button.new()
	reset_col_btn.text = "Usar Colores de Dieta"
	reset_col_btn.custom_minimum_size = Vector2(0, 28)
	reset_col_btn.pressed.connect(func() -> void:
		GameState.set_cell_appearance({"reset_colors": true})
		status_label.text = "Colores vinculados a la dieta actual."
	)
	shape_paint_vbox.add_child(reset_col_btn)

	shape_paint_vbox.add_child(HSeparator.new())

	var pat_lbl: Label = Label.new()
	pat_lbl.text = "Patrón Celular"
	pat_lbl.add_theme_font_size_override("font_size", 13)
	shape_paint_vbox.add_child(pat_lbl)

	var pat_grid: GridContainer = GridContainer.new()
	pat_grid.columns = 2
	pat_grid.add_theme_constant_override("h_separation", 4)
	pat_grid.add_theme_constant_override("v_separation", 4)
	_pattern_buttons.clear()
	for i: int in PATTERN_NAMES.size():
		var p_btn: Button = Button.new()
		p_btn.text = PATTERN_NAMES[i]
		p_btn.toggle_mode = true
		p_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		p_btn.custom_minimum_size = Vector2(0, 28)
		p_btn.add_theme_font_size_override("font_size", 11)
		p_btn.pressed.connect(func() -> void:
			GameState.set_cell_appearance({"pattern_id": i})
			status_label.text = "Patrón: %s" % PATTERN_NAMES[i]
		)
		pat_grid.add_child(p_btn)
		_pattern_buttons.append(p_btn)
	shape_paint_vbox.add_child(pat_grid)

	_cilia_btn = Button.new()
	_cilia_btn.toggle_mode = true
	_cilia_btn.button_pressed = true
	_cilia_btn.text = "Cilios Periféricos: ON"
	_cilia_btn.custom_minimum_size = Vector2(0, 30)
	_cilia_btn.toggled.connect(func(on: bool) -> void:
		if _updating_ui:
			return
		GameState.set_cell_appearance({"show_cilia": on})
		_cilia_btn.text = "Cilios Periféricos: ON" if on else "Cilios Periféricos: OFF"
	)
	shape_paint_vbox.add_child(_cilia_btn)


func _add_prop_slider(label_txt: String, min_v: float, max_v: float) -> HSlider:
	var row: VBoxContainer = VBoxContainer.new()
	row.add_theme_constant_override("separation", 2)
	var lbl: Label = Label.new()
	lbl.text = label_txt
	lbl.add_theme_font_size_override("font_size", 11)
	row.add_child(lbl)
	var slider: HSlider = HSlider.new()
	slider.min_value = min_v
	slider.max_value = max_v
	slider.step = 0.02
	slider.value = 1.0
	slider.value_changed.connect(_on_proportion_slider_changed)
	row.add_child(slider)
	shape_paint_vbox.add_child(row)
	return slider


func _make_swatch_grid(colors: Array[Color], is_body: bool) -> GridContainer:
	var grid: GridContainer = GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 4)
	grid.add_theme_constant_override("v_separation", 4)
	for col: Color in colors:
		var btn: Button = Button.new()
		btn.custom_minimum_size = Vector2(46, 28)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var sb: StyleBoxFlat = StyleBoxFlat.new()
		sb.bg_color = col
		sb.border_width_left = 2
		sb.border_width_top = 2
		sb.border_width_right = 2
		sb.border_width_bottom = 2
		sb.border_color = Color(0.169, 0.118, 0.086, 1.0)
		sb.corner_radius_top_left = 6
		sb.corner_radius_top_right = 6
		sb.corner_radius_bottom_left = 6
		sb.corner_radius_bottom_right = 6
		btn.add_theme_stylebox_override("normal", sb)
		var sb_hover: StyleBoxFlat = sb.duplicate() as StyleBoxFlat
		sb_hover.border_color = Color(1.0, 0.784, 0.216, 1.0)
		btn.add_theme_stylebox_override("hover", sb_hover)
		btn.pressed.connect(func() -> void:
			if is_body:
				GameState.set_cell_appearance({"body_color": col})
				status_label.text = "Color de membrana actualizado."
			else:
				GameState.set_cell_appearance({"core_color": col})
				status_label.text = "Color de núcleo/patrón actualizado."
		)
		grid.add_child(btn)
	return grid


func _rebuild_catalog() -> void:
	for child: Node in catalog_list.get_children():
		child.queue_free()

	for part: CellPartData in PartCatalog.get_all_parts():
		if _active_category != -1 and int(part.category) != _active_category:
			continue

		var card: VBoxContainer = VBoxContainer.new()
		card.add_theme_constant_override("separation", 2)

		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 4)

		var eff_cost: int = GameState.get_part_effective_cost(part.id)
		var can_buy: bool = GameState.can_afford(eff_cost) and GameState.placed_parts.size() < GameState.get_max_equipped_parts()

		var place_btn: Button = Button.new()
		place_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		place_btn.custom_minimum_size = Vector2(0, 34)
		place_btn.add_theme_font_size_override("font_size", 11)
		var is_armed: bool = (editor_canvas.pending_part_id == part.id)
		place_btn.text = ("%s (-%d)" % [part.display_name, eff_cost]) if not is_armed else ("▸ %s (-%d)" % [part.display_name, eff_cost])
		place_btn.disabled = not can_buy and not is_armed
		place_btn.pressed.connect(_on_arm_part_pressed.bind(part.id))
		row.add_child(place_btn)

		var quick_btn: Button = Button.new()
		quick_btn.custom_minimum_size = Vector2(34, 34)
		quick_btn.text = "+"
		quick_btn.tooltip_text = "Acoplar rápido en posición por defecto"
		quick_btn.disabled = not can_buy
		quick_btn.pressed.connect(_on_quick_buy_pressed.bind(part.id))
		row.add_child(quick_btn)

		card.add_child(row)

		var info: Label = Label.new()
		var diet_txt: String = (" · " + part.get_diet_label()) if part.get_diet_label() != "" else ""
		info.text = "%s%s — %s" % [part.get_category_label(), diet_txt, _format_bonuses(part)]
		info.add_theme_font_size_override("font_size", 10)
		info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		card.add_child(info)

		catalog_list.add_child(card)


func _rebuild_equipped_list() -> void:
	for child: Node in equipped_list.get_children():
		child.queue_free()

	for entry: Dictionary in GameState.placed_parts:
		var uid: int = int(entry["uid"])
		var part_id: StringName = entry["part_id"] as StringName
		var part: CellPartData = PartCatalog.get_part(part_id)
		if part == null:
			continue
		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 4)

		var is_sel: bool = (editor_canvas.selected_uid == uid)
		var sym_tag: String = " x2" if bool(entry["mirror"]) else ""
		var sel_btn: Button = Button.new()
		sel_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sel_btn.custom_minimum_size = Vector2(0, 30)
		sel_btn.add_theme_font_size_override("font_size", 11)
		sel_btn.text = ("%s%s" % [part.display_name, sym_tag]) if not is_sel else ("● %s%s" % [part.display_name, sym_tag])
		sel_btn.clip_text = true
		sel_btn.pressed.connect(func() -> void:
			editor_canvas.pending_part_id = &""
			editor_canvas.selected_uid = uid
			_on_canvas_part_selected(uid)
		)
		row.add_child(sel_btn)

		var refund_amt: int = int(entry["paid_cost"])
		var rm_btn: Button = Button.new()
		rm_btn.custom_minimum_size = Vector2(54, 30)
		rm_btn.add_theme_font_size_override("font_size", 11)
		rm_btn.text = "+%d" % refund_amt
		var is_last_mouth: bool = part.category == CellPartData.PartCategory.MOUTH and GameState.count_equipped_mouths() <= 1
		rm_btn.disabled = is_last_mouth
		rm_btn.pressed.connect(_on_remove_uid_pressed.bind(uid))
		row.add_child(rm_btn)

		equipped_list.add_child(row)


func _sync_proportion_sliders() -> void:
	if _len_slider == null:
		return
	_updating_ui = true
	_len_slider.value = float(GameState.body_proportions.get("length_scale", 1.0))
	_front_slider.value = float(GameState.body_proportions.get("front_width", 1.0))
	_mid_slider.value = float(GameState.body_proportions.get("mid_width", 1.0))
	_rear_slider.value = float(GameState.body_proportions.get("rear_width", 1.0))
	_updating_ui = false


func _sync_paint_controls() -> void:
	_updating_ui = true
	var pat_id: int = int(GameState.appearance.get("pattern_id", 0))
	for i: int in _pattern_buttons.size():
		_pattern_buttons[i].button_pressed = (i == pat_id)
	if _cilia_btn != null:
		var cilia_on: bool = bool(GameState.appearance.get("show_cilia", true))
		_cilia_btn.button_pressed = cilia_on
		_cilia_btn.text = "Cilios Periféricos: ON" if cilia_on else "Cilios Periféricos: OFF"
	_updating_ui = false


func _sync_inspector() -> void:
	var uid: int = editor_canvas.selected_uid
	var entry: Dictionary = GameState.get_placed_part(uid) if uid != -1 else {}
	_updating_ui = true
	if entry.is_empty():
		selected_label.text = "Selecciona una pieza"
		rot_slider.editable = false
		scale_slider.editable = false
		mirror_btn.disabled = true
		remove_btn.disabled = true
		remove_btn.text = "Quitar"
	else:
		var part: CellPartData = PartCatalog.get_part(entry["part_id"] as StringName)
		selected_label.text = part.display_name if part != null else "Pieza"
		rot_slider.editable = true
		scale_slider.editable = true
		rot_slider.value = float(entry["rot_offset"])
		scale_slider.value = float(entry["part_scale"])
		mirror_btn.disabled = false
		mirror_btn.button_pressed = bool(entry["mirror"])
		var is_last_mouth: bool = part != null and part.category == CellPartData.PartCategory.MOUTH and GameState.count_equipped_mouths() <= 1
		remove_btn.disabled = is_last_mouth
		remove_btn.text = "+%d ADN" % int(entry["paid_cost"])
	_updating_ui = false


func _on_symmetry_toggled(on: bool) -> void:
	editor_canvas.symmetry_enabled = on
	symmetry_btn.text = "Simetría: ON" if on else "Simetría: OFF"


func _on_arm_part_pressed(part_id: StringName) -> void:
	if editor_canvas.pending_part_id == part_id:
		editor_canvas.pending_part_id = &""
		status_label.text = "Colocación cancelada."
	else:
		editor_canvas.pending_part_id = part_id
		editor_canvas.selected_uid = -1
		var part: CellPartData = PartCatalog.get_part(part_id)
		status_label.text = "Haz clic en el borde de la célula para acoplar %s (Shift: colocar varias)." % (part.display_name if part != null else str(part_id))
	_rebuild_catalog()
	_sync_inspector()


func _on_quick_buy_pressed(part_id: StringName) -> void:
	if GameState.buy_and_equip_part(part_id):
		AudioManager.play_sfx(&"mutate")
		if GameState.placed_parts.size() > 0:
			editor_canvas.selected_uid = int(GameState.placed_parts[GameState.placed_parts.size() - 1]["uid"])
		status_label.text = "Mutación equipada. Arrastra sobre la célula para moverla."
		refresh()
	else:
		status_label.text = "No se pudo equipar (ADN insuficiente o ranuras llenas)."


func _on_remove_uid_pressed(uid: int) -> void:
	if GameState.remove_placed_part_by_uid(uid):
		AudioManager.play_sfx(&"refund")
		if editor_canvas.selected_uid == uid:
			editor_canvas.selected_uid = -1
		status_label.text = "Parte removida con reembolso del 100% de ADN."
		refresh()
	else:
		status_label.text = "No puedes quitar la última boca de tu célula."


func _on_canvas_part_selected(_uid: int) -> void:
	_rebuild_equipped_list()
	_sync_inspector()


func _on_canvas_part_placed(_uid: int, _part_id: StringName) -> void:
	refresh()


func _on_canvas_part_removed(_part_id: StringName) -> void:
	refresh()


func _on_proportion_slider_changed(_value: float) -> void:
	if _updating_ui:
		return
	GameState.set_body_proportions(
		_len_slider.value,
		_front_slider.value,
		_mid_slider.value,
		_rear_slider.value
	)


func _on_inspector_transform_changed(_value: float) -> void:
	if _updating_ui or editor_canvas.selected_uid == -1:
		return
	GameState.transform_placed_part(editor_canvas.selected_uid, rot_slider.value, scale_slider.value)


func _on_inspector_mirror_toggled(on: bool) -> void:
	if _updating_ui or editor_canvas.selected_uid == -1:
		return
	GameState.set_placed_part_mirror(editor_canvas.selected_uid, on)
	_rebuild_equipped_list()


func _on_inspector_remove_pressed() -> void:
	if editor_canvas.selected_uid == -1:
		return
	_on_remove_uid_pressed(editor_canvas.selected_uid)


func _format_bonuses(part: CellPartData) -> String:
	var chunks: PackedStringArray = PackedStringArray()
	if part.speed_bonus > 0.0:
		chunks.append("+%d Vel" % int(roundf(part.speed_bonus)))
	if part.health_bonus > 0.0:
		chunks.append("+%d Salud" % int(roundf(part.health_bonus)))
	if part.attack_bonus > 0.0:
		chunks.append("+%d Atq" % int(roundf(part.attack_bonus)))
	if part.vision_bonus > 0.0:
		chunks.append("+%d%% Vis" % int(roundf(part.vision_bonus * 100.0)))
	if part.dash_power_bonus > 0.0:
		chunks.append("+%d Imp" % int(roundf(part.dash_power_bonus)))
	if part.dash_cooldown_reduction > 0.0:
		chunks.append("-%.2fs CD" % part.dash_cooldown_reduction)
	if part.grants_toxin:
		chunks.append("Toxina (Q)")
	if part.grants_chemoreceptor:
		chunks.append("Guía Comida")
	return ", ".join(chunks) if chunks.size() > 0 else part.description
