extends Node

signal sugar_changed(new_total: int)
signal skin_changed(skin_id: String)

const SAVE_PATH := "user://save_data.json"

const SKINS: Array[Dictionary] = [
	{
		"id": "padrao",
		"name": "Padrao (Azul)",
		"price": 0,
		"color": Color(0.24, 0.56, 0.96, 1.0),
		"no_dash_color": Color(0.16, 0.36, 0.64, 1.0)
	},
	{
		"id": "massa_morango",
		"name": "Massa de Morango (Rosa)",
		"price": 10,
		"color": Color(0.96, 0.44, 0.68, 1.0),
		"no_dash_color": Color(0.68, 0.28, 0.46, 1.0)
	},
	{
		"id": "espirito_cha",
		"name": "Espirito de Cha (Verde Menta)",
		"price": 20,
		"color": Color(0.32, 0.88, 0.68, 1.0),
		"no_dash_color": Color(0.2, 0.58, 0.44, 1.0)
	},
	{
		"id": "croissant_dourado",
		"name": "Croissant Dourado (Amarelo Ouro)",
		"price": 35,
		"color": Color(0.98, 0.82, 0.18, 1.0),
		"no_dash_color": Color(0.68, 0.54, 0.12, 1.0)
	}
]

var sugar_grains: int = 0
var unlocked_skins: Array[String] = ["padrao"]
var equipped_skin: String = "padrao"


func _ready() -> void:
	load_data()


func load_data() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		save_data()
		return

	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		return

	var text := file.get_as_text()
	file.close()

	var parsed = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		return

	sugar_grains = maxi(0, int(parsed.get("sugar_grains", 0)))

	unlocked_skins.clear()
	var saved_unlocked = parsed.get("unlocked_skins", ["padrao"])
	if typeof(saved_unlocked) == TYPE_ARRAY:
		for item in saved_unlocked:
			var sid := str(item)
			if not unlocked_skins.has(sid) and _has_skin_id(sid):
				unlocked_skins.append(sid)
	if not unlocked_skins.has("padrao"):
		unlocked_skins.append("padrao")

	var saved_equipped := str(parsed.get("equipped_skin", "padrao"))
	if unlocked_skins.has(saved_equipped):
		equipped_skin = saved_equipped
	else:
		equipped_skin = "padrao"


func save_data() -> void:
	var payload := {
		"sugar_grains": sugar_grains,
		"unlocked_skins": unlocked_skins,
		"equipped_skin": equipped_skin
	}
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		return
	file.store_string(JSON.stringify(payload, "\t"))
	file.close()


func add_sugar(amount: int = 1) -> void:
	if amount <= 0:
		return
	sugar_grains += amount
	save_data()
	sugar_changed.emit(sugar_grains)


func is_skin_unlocked(skin_id: String) -> bool:
	return unlocked_skins.has(skin_id)


func buy_skin(skin_id: String) -> bool:
	if is_skin_unlocked(skin_id):
		return equip_skin(skin_id)

	var skin := get_skin_data(skin_id)
	if skin.is_empty():
		return false

	var price: int = int(skin["price"])
	if sugar_grains < price:
		return false

	sugar_grains -= price
	unlocked_skins.append(skin_id)
	equipped_skin = skin_id
	save_data()
	sugar_changed.emit(sugar_grains)
	skin_changed.emit(equipped_skin)
	return true


func equip_skin(skin_id: String) -> bool:
	if not is_skin_unlocked(skin_id):
		return false
	equipped_skin = skin_id
	save_data()
	skin_changed.emit(equipped_skin)
	return true


func get_skin_data(skin_id: String) -> Dictionary:
	for s in SKINS:
		if s["id"] == skin_id:
			return s
	return {}


func get_equipped_skin_data() -> Dictionary:
	var data := get_skin_data(equipped_skin)
	if data.is_empty():
		return SKINS[0]
	return data


func _has_skin_id(skin_id: String) -> bool:
	return not get_skin_data(skin_id).is_empty()
