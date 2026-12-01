extends CanvasLayer

@onready var level_label: Label = $RootControl/TopBar/LevelLabel
@onready var temperos_label: Label = $RootControl/TopBar/TemperosLabel
@onready var dash_badge: ColorRect = $RootControl/DashBadge
@onready var dash_label: Label = $RootControl/DashBadge/DashStatusLabel

const COLOR_DASH_READY := Color(0.22, 0.72, 0.45, 0.85)
const COLOR_DASH_USED := Color(0.45, 0.25, 0.22, 0.75)


func _ready() -> void:
	GameState.temperos_changed.connect(refresh_temperos)
	refresh_temperos()


func set_level_name(p_name: String) -> void:
	level_label.text = p_name


func refresh_temperos() -> void:
	temperos_label.text = GameState.get_summary_text()


func update_dash_status(available: bool) -> void:
	if available:
		dash_badge.color = COLOR_DASH_READY
		dash_label.text = "DASH: PRONTO"
	else:
		dash_badge.color = COLOR_DASH_USED
		dash_label.text = "DASH: RECARREGA NO CHAO"
