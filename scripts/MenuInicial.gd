extends Control

@onready var sugar_label: Label = $CenterBox/SugarPanel/SugarLabel
@onready var skin_preview: ColorRect = $CenterBox/SkinInfo/PreviewBody
@onready var skin_name_label: Label = $CenterBox/SkinInfo/SkinNameLabel
@onready var btn_play: Button = $CenterBox/ButtonsBox/BtnJogar
@onready var btn_shop: Button = $CenterBox/ButtonsBox/BtnLoja
@onready var btn_quit: Button = $CenterBox/ButtonsBox/BtnSair


func _ready() -> void:
	btn_play.pressed.connect(_on_play_pressed)
	btn_shop.pressed.connect(_on_shop_pressed)
	btn_quit.pressed.connect(_on_quit_pressed)
	_refresh_info()


func _refresh_info() -> void:
	sugar_label.text = "Graos de Acucar salvos: %d" % SaveManager.sugar_grains
	var skin := SaveManager.get_equipped_skin_data()
	skin_preview.color = skin["color"]
	skin_name_label.text = "Skin atual: %s" % skin["name"]


func _on_play_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/fase_1_pia.tscn")


func _on_shop_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/loja_skins.tscn")


func _on_quit_pressed() -> void:
	get_tree().quit()
