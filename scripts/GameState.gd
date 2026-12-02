extends Node

signal equipment_changed(equipment_id: String)

const EQUIP_NONE := ""
const EQUIP_BATEDOR := "batedor_gelatina"
const EQUIP_ESPATULA := "espatula_pimenta"

var active_equipment := EQUIP_NONE


func set_equipment(equipment_id: String) -> void:
	active_equipment = equipment_id
	equipment_changed.emit(active_equipment)


func has_double_jump() -> bool:
	return active_equipment == EQUIP_BATEDOR


func has_super_dash() -> bool:
	return active_equipment == EQUIP_ESPATULA


func get_equipment_label() -> String:
	match active_equipment:
		EQUIP_BATEDOR:
			return "Equipamento: Batedor de Gelatina (Pulo Duplo)"
		EQUIP_ESPATULA:
			return "Equipamento: Espatula de Pimenta (Super Dash)"
		_:
			return "Equipamento: Nenhum"
