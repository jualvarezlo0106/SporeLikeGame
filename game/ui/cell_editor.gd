class_name CellEditor
extends Control

signal closed()

@onready var dna_label: Label = %EditorDNALabel
@onready var catalog_list: VBoxContainer = %CatalogList
@onready var equipped_list: VBoxContainer = %EquippedList
@onready var stats_label: Label = %StatsSummaryLabel
@onready var status_label: Label = %StatusLabel
@onready var close_btn: Button = %CloseEditorButton


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	close_btn.pressed.connect(func() -> void: closed.emit())
	GameState.dna_changed.connect(func(_v: int) -> void:
		if visible:
			refresh()
	)
	GameState.parts_changed.connect(func(_p: Array[StringName]) -> void:
		if visible:
			refresh()
	)


func open_editor() -> void:
	status_label.text = "Reembolso 100% de ADN al quitar partes. Debes conservar al menos 1 boca."
	visible = true
	refresh()
	close_btn.grab_focus()


func refresh() -> void:
	dna_label.text = "ADN: %d  |  Estrato %d/5 (x%.2f)  |  Ranuras: %d / %d" % [
		GameState.dna_points,
		GameState.scale_tier,
		GameState.organism_scale,
		GameState.equipped_parts.size(),
		GameState.get_max_equipped_parts(),
	]
	close_btn.text = "¡Mutar y Emerger!" if GameState.did_mutate_in_editor_session() else "Volver al Océano"

	for child: Node in catalog_list.get_children():
		child.queue_free()
	for child: Node in equipped_list.get_children():
		child.queue_free()

	for part: CellPartData in PartCatalog.get_all_parts():
		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)

		var info: Label = Label.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var diet_txt: String = (" · " + part.get_diet_label()) if part.get_diet_label() != "" else ""
		info.text = "%s (%s%s)\n%s" % [part.display_name, part.get_category_label(), diet_txt, _format_bonuses(part)]
		info.add_theme_font_size_override("font_size", 13)
		info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		row.add_child(info)

		var eff_cost: int = GameState.get_part_effective_cost(part.id)
		var buy_btn: Button = Button.new()
		buy_btn.custom_minimum_size = Vector2(126, 38)
		buy_btn.text = "Añadir (-%d)" % eff_cost
		var can_buy: bool = GameState.can_afford(eff_cost) and GameState.equipped_parts.size() < GameState.get_max_equipped_parts()
		buy_btn.disabled = not can_buy
		buy_btn.pressed.connect(_on_buy_pressed.bind(part.id))
		row.add_child(buy_btn)
		catalog_list.add_child(row)

	var seen_counts: Dictionary[StringName, int] = {}
	for part_id: StringName in GameState.equipped_parts:
		seen_counts[part_id] = int(seen_counts.get(part_id, 0)) + 1

	for part_id: StringName in seen_counts.keys():
		var part: CellPartData = PartCatalog.get_part(part_id)
		if part == null:
			continue
		var qty: int = seen_counts[part_id]
		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)

		var info: Label = Label.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.text = "%s x%d (%s)" % [part.display_name, qty, part.get_category_label()]
		info.add_theme_font_size_override("font_size", 14)
		row.add_child(info)

		var refund_amt: int = GameState.get_last_paid_cost(part_id)
		var remove_btn: Button = Button.new()
		remove_btn.custom_minimum_size = Vector2(138, 34)
		remove_btn.text = "Quitar (+%d ADN)" % refund_amt
		var is_last_mouth: bool = part.category == CellPartData.PartCategory.MOUTH and GameState.count_equipped_mouths() <= 1
		remove_btn.disabled = is_last_mouth
		remove_btn.pressed.connect(_on_remove_pressed.bind(part_id))
		row.add_child(remove_btn)
		equipped_list.add_child(row)

	var stats: Dictionary = GameState.get_computed_stats()
	var abilities: PackedStringArray = PackedStringArray()
	if int(stats.get("toxin_level", 0)) > 0:
		abilities.append("Toxina (Q) Nv.%d" % int(stats["toxin_level"]))
	if int(stats.get("chemoreceptor_level", 0)) > 0:
		abilities.append("Guía Química")
	var ability_line: String = ("\nHabilidades: " + ", ".join(abilities)) if abilities.size() > 0 else ""

	stats_label.text = (
		"Dieta actual: %s\n" % GameState.get_diet_label()
		+ "Rasgo proyectado: %s\n" % GameState.get_consequence_trait_label()
		+ "Velocidad: %d  |  Salud máx: %d\n" % [int(roundf(stats["speed"])), int(roundf(stats["max_health"]))]
		+ "Ataque: %d  |  Visión extra: +%d%%%s" % [int(roundf(stats["attack"])), int(roundf(float(stats["vision_bonus"]) * 100.0)), ability_line]
	)


func _on_buy_pressed(part_id: StringName) -> void:
	if GameState.buy_and_equip_part(part_id):
		AudioManager.play_sfx(&"mutate")
		status_label.text = "Mutación equipada."
	else:
		status_label.text = "No se pudo equipar (ADN insuficiente o ranuras llenas)."


func _on_remove_pressed(part_id: StringName) -> void:
	if GameState.remove_and_refund_part(part_id):
		AudioManager.play_sfx(&"refund")
		status_label.text = "Parte removida con reembolso del 100% de ADN."
	else:
		status_label.text = "No puedes quitar la última boca de tu célula."


func _format_bonuses(part: CellPartData) -> String:
	var chunks: PackedStringArray = PackedStringArray()
	if part.speed_bonus > 0.0:
		chunks.append("+%d Vel" % int(roundf(part.speed_bonus)))
	if part.health_bonus > 0.0:
		chunks.append("+%d Salud" % int(roundf(part.health_bonus)))
	if part.attack_bonus > 0.0:
		chunks.append("+%d Ataque" % int(roundf(part.attack_bonus)))
	if part.vision_bonus > 0.0:
		chunks.append("+%d%% Visión" % int(roundf(part.vision_bonus * 100.0)))
	if part.dash_power_bonus > 0.0:
		chunks.append("+%d Impulso" % int(roundf(part.dash_power_bonus)))
	if part.dash_cooldown_reduction > 0.0:
		chunks.append("-%.2fs CD Impulso" % part.dash_cooldown_reduction)
	if part.grants_toxin:
		chunks.append("Habilidad: Toxina (Q)")
	if part.grants_chemoreceptor:
		chunks.append("Sensor: Guía de Comida")
	return ", ".join(chunks) if chunks.size() > 0 else part.description
