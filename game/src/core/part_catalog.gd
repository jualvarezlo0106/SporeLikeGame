extends Node

const PART_RESOURCES: Array[CellPartData] = [
	preload("res://resources/cell_parts/mouth_filter.tres"),
	preload("res://resources/cell_parts/mouth_jaw.tres"),
	preload("res://resources/cell_parts/mouth_proboscis.tres"),
	preload("res://resources/cell_parts/flagellum.tres"),
	preload("res://resources/cell_parts/jet_nozzle.tres"),
	preload("res://resources/cell_parts/spike.tres"),
	preload("res://resources/cell_parts/toxin_gland.tres"),
	preload("res://resources/cell_parts/eyespot.tres"),
	preload("res://resources/cell_parts/chemoreceptor.tres"),
	preload("res://resources/cell_parts/cilia_band.tres"),
	preload("res://resources/cell_parts/tail_fin.tres"),
	preload("res://resources/cell_parts/armor_plate.tres"),
	preload("res://resources/cell_parts/stinger.tres"),
	preload("res://resources/cell_parts/compound_eye.tres"),
	preload("res://resources/cell_parts/electro_organ.tres"),
]

var _parts_by_id: Dictionary[StringName, CellPartData] = {}
var _ordered_parts: Array[CellPartData] = []


func _init() -> void:
	_register_parts()


func _register_parts() -> void:
	_parts_by_id.clear()
	_ordered_parts.clear()
	for part: CellPartData in PART_RESOURCES:
		if part != null and part.id != &"":
			_parts_by_id[part.id] = part
			_ordered_parts.append(part)


func get_part(part_id: StringName) -> CellPartData:
	if _parts_by_id.has(part_id):
		return _parts_by_id[part_id]
	return null


func get_all_parts() -> Array[CellPartData]:
	var out: Array[CellPartData] = []
	for part: CellPartData in _ordered_parts:
		out.append(part)
	return out


func get_parts_by_category(category: int) -> Array[CellPartData]:
	var out: Array[CellPartData] = []
	for part: CellPartData in _ordered_parts:
		if int(part.category) == category:
			out.append(part)
	return out
