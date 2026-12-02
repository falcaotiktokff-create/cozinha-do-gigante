extends Control

@onready var sugar_label: Label = $TopHeader/SugarLabel
@onready var btn_back: Button = $TopHeader/BtnVoltar
@onready var feedback_label: Label = $FeedbackLabel
@onready var cards_container: HBoxContainer = $CardsContainer


func _ready() -> void:
	btn_back.pressed.connect(_on_back_pressed)
	SaveManager.sugar_changed.connect(_on_state_updated)
	SaveManager.skin_changed.connect(_on_state_updated)
	_build_cards()
	_refresh_ui()


func _on_state_updated(_val = null) -> void:
	_refresh_ui()


func _build_cards() -> void:
	for child in cards_container.get_children():
		child.queue_free()

	for skin in SaveManager.SKINS:
		var card := ColorRect.new()
		card.name = "Card_" + skin["id"]
		card.custom_minimum_size = Vector2(270, 380)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.color = Color(0.12, 0.11, 0.14, 0.94)
		cards_container.add_child(card)

		var vbox := VBoxContainer.new()
		vbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 16)
		vbox.add_theme_constant_override("separation", 16)
		vbox.alignment = BoxContainer.ALIGNMENT_CENTER
		card.add_child(vbox)

		var preview_wrap := CenterContainer.new()
		preview_wrap.custom_minimum_size = Vector2(0, 130)
		vbox.add_child(preview_wrap)

		var preview_holder := Control.new()
		preview_holder.custom_minimum_size = Vector2(72, 106)
		preview_wrap.add_child(preview_holder)

		var hat := ColorRect.new()
		hat.position = Vector2(10, 0)
		hat.size = Vector2(52, 22)
		hat.color = Color(0.97, 0.96, 0.92, 1.0)
		preview_holder.add_child(hat)

		var body := ColorRect.new()
		body.position = Vector2(6, 20)
		body.size = Vector2(60, 84)
		body.color = skin["color"]
		preview_holder.add_child(body)

		var visor := ColorRect.new()
		visor.position = Vector2(40, 38)
		visor.size = Vector2(20, 14)
		visor.color = Color(0.14, 0.14, 0.18, 1.0)
		preview_holder.add_child(visor)

		var name_lbl := Label.new()
		name_lbl.text = skin["name"]
		name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		name_lbl.add_theme_font_size_override("font_size", 22)
		vbox.add_child(name_lbl)

		var price_lbl := Label.new()
		price_lbl.name = "PriceLabel"
		price_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		price_lbl.add_theme_font_size_override("font_size", 18)
		vbox.add_child(price_lbl)

		var action_btn := Button.new()
		action_btn.name = "ActionButton"
		action_btn.custom_minimum_size = Vector2(210, 62)
		action_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		action_btn.add_theme_font_size_override("font_size", 20)
		action_btn.pressed.connect(_on_skin_action_pressed.bind(skin["id"]))
		vbox.add_child(action_btn)


func _refresh_ui() -> void:
	sugar_label.text = "Graos de Acucar: %d" % SaveManager.sugar_grains

	for i in range(SaveManager.SKINS.size()):
		var skin := SaveManager.SKINS[i]
		var sid: String = skin["id"]
		var price: int = int(skin["price"])
		var card := cards_container.get_node_or_null("Card_" + sid)
		if card == null:
			continue

		var price_lbl := card.find_child("PriceLabel", true, false) as Label
		var action_btn := card.find_child("ActionButton", true, false) as Button
		var unlocked := SaveManager.is_skin_unlocked(sid)
		var equipped := SaveManager.equipped_skin == sid

		if equipped:
			card.color = Color(0.18, 0.24, 0.20, 0.96)
			price_lbl.text = "Desbloqueada"
			price_lbl.add_theme_color_override("font_color", Color(0.55, 0.95, 0.65, 1.0))
			action_btn.text = "EQUIPADO"
			action_btn.disabled = true
		elif unlocked:
			card.color = Color(0.12, 0.11, 0.14, 0.94)
			price_lbl.text = "Desbloqueada"
			price_lbl.add_theme_color_override("font_color", Color(0.75, 0.88, 1.0, 1.0))
			action_btn.text = "EQUIPAR"
			action_btn.disabled = false
		else:
			card.color = Color(0.12, 0.11, 0.14, 0.94)
			price_lbl.text = "Preco: %d Acucar" % price
			price_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.55, 1.0))
			action_btn.text = "COMPRAR (%d)" % price
			action_btn.disabled = SaveManager.sugar_grains < price


func _on_skin_action_pressed(skin_id: String) -> void:
	if SaveManager.is_skin_unlocked(skin_id):
		if SaveManager.equip_skin(skin_id):
			var data := SaveManager.get_skin_data(skin_id)
			feedback_label.text = "Skin equipada: %s" % data["name"]
	else:
		if SaveManager.buy_skin(skin_id):
			var data := SaveManager.get_skin_data(skin_id)
			feedback_label.text = "Skin comprada e equipada: %s!" % data["name"]
		else:
			feedback_label.text = "Graos de Acucar insuficientes!"


func _on_back_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/menu_inicial.tscn")
