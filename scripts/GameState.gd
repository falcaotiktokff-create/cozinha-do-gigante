extends Node

signal temperos_changed

const TEMPEROS_CATALOG: Array[Dictionary] = [
	{
		"id": "pimenta",
		"name": "Pimenta",
		"description": "+20% de velocidade e dash mais rapido",
		"color": Color(0.92, 0.24, 0.16, 1.0)
	},
	{
		"id": "gelatina",
		"name": "Gelatina",
		"description": "+1 pulo extra no ar (pulo duplo)",
		"color": Color(0.90, 0.28, 0.62, 1.0)
	},
	{
		"id": "fermento",
		"name": "Fermento",
		"description": "+20% na altura do pulo e queda mais suave",
		"color": Color(0.96, 0.84, 0.36, 1.0)
	},
	{
		"id": "sal_grosso",
		"name": "Sal Grosso",
		"description": "Escudo: salva 1 vez contra fogao quente ou abismo",
		"color": Color(0.62, 0.90, 0.98, 1.0)
	}
]

var pimenta_stacks := 0
var gelatina_stacks := 0
var fermento_stacks := 0
var sal_grosso_charges := 0

var rng := RandomNumberGenerator.new()


func _ready() -> void:
	rng.randomize()


func get_random_temperos(count: int = 3) -> Array[Dictionary]:
	var pool: Array[Dictionary] = TEMPEROS_CATALOG.duplicate()
	var result: Array[Dictionary] = []
	var picks := mini(count, pool.size())
	for _i in range(picks):
		var idx := rng.randi_range(0, pool.size() - 1)
		result.append(pool[idx])
		pool.remove_at(idx)
	return result


func apply_tempero(id: String) -> void:
	match id:
		"pimenta":
			pimenta_stacks += 1
		"gelatina":
			gelatina_stacks += 1
		"fermento":
			fermento_stacks += 1
		"sal_grosso":
			sal_grosso_charges += 1
	temperos_changed.emit()


func consume_shield() -> bool:
	if sal_grosso_charges > 0:
		sal_grosso_charges -= 1
		temperos_changed.emit()
		return true
	return false


func get_summary_text() -> String:
	var parts: Array[String] = []
	if pimenta_stacks > 0:
		parts.append("Pimenta x%d" % pimenta_stacks)
	if gelatina_stacks > 0:
		parts.append("Gelatina x%d" % gelatina_stacks)
	if fermento_stacks > 0:
		parts.append("Fermento x%d" % fermento_stacks)
	if sal_grosso_charges > 0:
		parts.append("Escudo x%d" % sal_grosso_charges)
	if parts.is_empty():
		return "Temperos: nenhum"
	return " | ".join(parts)


func reset_temperos() -> void:
	pimenta_stacks = 0
	gelatina_stacks = 0
	fermento_stacks = 0
	sal_grosso_charges = 0
	temperos_changed.emit()
