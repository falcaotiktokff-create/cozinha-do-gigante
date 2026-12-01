extends CanvasLayer

signal tempero_chosen(tempero_id: String)

var current_options: Array[Dictionary] = []

@onready var root_control: Control = $RootControl
@onready var title_label: Label = $RootControl/CenterPanel/TitleLabel
@onready var subtitle_label: Label = $RootControl/CenterPanel/SubtitleLabel
@onready var cards_box: HBoxContainer = $RootControl/CenterPanel/CardsBox


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	root_control.visible = false

	for i in range(cards_box.get_child_count()):
		var btn := cards_box.get_child(i) as Button
		if btn:
			btn.pressed.connect(_on_card_pressed.bind(i))


func open_selection(p_title: String, p_subtitle: String) -> void:
	title_label.text = p_title
	subtitle_label.text = p_subtitle
	current_options = GameState.get_random_temperos(3)

	for i in range(cards_box.get_child_count()):
		var btn := cards_box.get_child(i) as Button
		if i < current_options.size():
			var item: Dictionary = current_options[i]
			btn.visible = true
			var swatch := btn.get_node("CardVBox/ColorSwatch") as ColorRect
			var name_lbl := btn.get_node("CardVBox/NameLabel") as Label
			var desc_lbl := btn.get_node("CardVBox/DescLabel") as Label
			swatch.color = item["color"]
			name_lbl.text = item["name"]
			desc_lbl.text = item["description"]
		else:
			btn.visible = false

	root_control.visible = true
	get_tree().paused = true


func _on_card_pressed(index: int) -> void:
	if index < 0 or index >= current_options.size():
		return
	var chosen_id: String = current_options[index]["id"]
	GameState.apply_tempero(chosen_id)
	root_control.visible = false
	get_tree().paused = false
	tempero_chosen.emit(chosen_id)
