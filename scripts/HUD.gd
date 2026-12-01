extends CanvasLayer

@onready var distance_label: Label = $RootControl/TopBar/DistanceLabel
@onready var best_label: Label = $RootControl/TopBar/BestLabel
@onready var dash_badge: ColorRect = $RootControl/DashBadge
@onready var dash_label: Label = $RootControl/DashBadge/DashStatusLabel

const COLOR_DASH_READY := Color(0.22, 0.72, 0.45, 0.85)
const COLOR_DASH_USED := Color(0.45, 0.25, 0.22, 0.75)


func update_distance(meters: int, best_meters: int) -> void:
	distance_label.text = "%d m" % meters
	best_label.text = "Melhor: %d m" % best_meters


func update_dash_status(available: bool) -> void:
	if available:
		dash_badge.color = COLOR_DASH_READY
		dash_label.text = "DASH: PRONTO"
	else:
		dash_badge.color = COLOR_DASH_USED
		dash_label.text = "DASH: RECARREGA NO CHAO"
