extends CanvasLayer

@onready var level_label: Label = $RootControl/TopBar/LevelLabel
@onready var equip_label: Label = $RootControl/TopBar/EquipLabel
@onready var sugar_label: Label = $RootControl/SugarBadge/SugarLabel
@onready var dash_badge: ColorRect = $RootControl/DashBadge
@onready var dash_label: Label = $RootControl/DashBadge/DashStatusLabel
@onready var toast_panel: ColorRect = $RootControl/ToastPanel
@onready var toast_label: Label = $RootControl/ToastPanel/ToastLabel
@onready var menu_button: Button = $RootControl/MenuButton
@onready var bottom_left_anchor: Control = $RootControl/BottomLeftAnchor
@onready var bottom_right_anchor: Control = $RootControl/BottomRightAnchor

const COLOR_DASH_READY := Color(0.22, 0.72, 0.45, 0.85)
const COLOR_SUPER_DASH_READY := Color(0.92, 0.26, 0.14, 0.9)
const COLOR_DASH_USED := Color(0.45, 0.25, 0.22, 0.75)

var toast_timer := 0.0
var dash_available := true


func _ready() -> void:
	toast_panel.visible = false
	var show_touch := OS.has_feature("mobile") or OS.has_feature("android") or OS.has_feature("ios")
	bottom_left_anchor.visible = show_touch
	bottom_right_anchor.visible = show_touch
	GameState.equipment_changed.connect(_on_equipment_changed)
	SaveManager.sugar_changed.connect(_on_sugar_changed)
	menu_button.pressed.connect(_on_menu_pressed)
	refresh_equipment()
	_on_sugar_changed(SaveManager.sugar_grains)


func _process(delta: float) -> void:
	if toast_timer > 0.0:
		toast_timer -= delta
		if toast_timer <= 0.0:
			toast_panel.visible = false


func set_level_name(p_name: String) -> void:
	level_label.text = p_name


func _on_sugar_changed(new_total: int) -> void:
	sugar_label.text = "Acucar: %d" % new_total


func _on_equipment_changed(_equipment_id: String) -> void:
	refresh_equipment()
	update_dash_status(dash_available)


func refresh_equipment() -> void:
	equip_label.text = GameState.get_equipment_label()


func show_toast(message: String, duration: float = 2.0) -> void:
	toast_label.text = message
	toast_panel.visible = true
	toast_timer = duration


func update_dash_status(available: bool) -> void:
	dash_available = available
	var super_mode := GameState.has_super_dash()
	if available:
		dash_badge.color = COLOR_SUPER_DASH_READY if super_mode else COLOR_DASH_READY
		dash_label.text = "SUPER DASH: PRONTO" if super_mode else "DASH: PRONTO"
	else:
		dash_badge.color = COLOR_DASH_USED
		dash_label.text = "DASH: RECARREGA NO CHAO"


func _on_menu_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/menu_inicial.tscn")
