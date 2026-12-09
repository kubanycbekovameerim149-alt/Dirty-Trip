extends CanvasLayer
class_name GameHUD

signal restart_requested

@onready var distance_label: Label = $TopCenterPanel/VBox/DistanceLabel
@onready var meters_label: Label = $TopCenterPanel/VBox/MetersLabel

@onready var health_bar: ProgressBar = $TopLeftPanel/VBox/HealthRow/HealthBar
@onready var health_value: Label = $TopLeftPanel/VBox/HealthRow/HealthValue
@onready var hunger_bar: ProgressBar = $TopLeftPanel/VBox/HungerRow/HungerBar
@onready var hunger_value: Label = $TopLeftPanel/VBox/HungerRow/HungerValue

@onready var car_panel: PanelContainer = $TopRightPanel
@onready var fuel_bar: ProgressBar = $TopRightPanel/VBox/FuelRow/FuelBar
@onready var fuel_value: Label = $TopRightPanel/VBox/FuelRow/FuelValue
@onready var speed_label: Label = $TopRightPanel/VBox/SpeedLabel
@onready var camera_label: Label = $TopRightPanel/VBox/CameraLabel

@onready var crosshair: ColorRect = $Crosshair
@onready var prompt_panel: PanelContainer = $PromptPanel
@onready var prompt_label: Label = $PromptPanel/PromptLabel
@onready var held_panel: PanelContainer = $HeldPanel
@onready var held_label: Label = $HeldPanel/HeldLabel
@onready var status_label: Label = $StatusLabel
@onready var help_panel: PanelContainer = $HelpPanel
@onready var pause_banner: PanelContainer = $PauseBanner
@onready var game_over_panel: PanelContainer = $GameOverPanel
@onready var final_dist_label: Label = $GameOverPanel/VBox/FinalDistLabel

var _status_timer: float = 0.0


func _ready() -> void:
	_style_progress_bar(health_bar, Color(0.84, 0.22, 0.22))
	_style_progress_bar(hunger_bar, Color(0.90, 0.56, 0.16))
	_style_progress_bar(fuel_bar, Color(0.24, 0.72, 0.34))
	prompt_panel.visible = false
	held_panel.visible = false
	status_label.visible = false
	car_panel.visible = false
	game_over_panel.visible = false
	pause_banner.visible = false


func _process(delta: float) -> void:
	if _status_timer > 0.0:
		_status_timer -= delta
		if _status_timer <= 0.0:
			status_label.visible = false


func update_distance(meters: float) -> void:
	var km := meters / 1000.0
	distance_label.text = "%.2f км" % km
	meters_label.text = "%d м от дома" % int(meters)


func update_stats(health: float, hunger: float) -> void:
	health_bar.value = health
	health_value.text = "%d%%" % int(round(health))
	hunger_bar.value = hunger
	hunger_value.text = "%d%%" % int(round(hunger))


func update_car_hud(in_car: bool, fuel_pct: float, speed_kmh: float, is_first_person: bool, headlights: bool) -> void:
	car_panel.visible = in_car
	crosshair.visible = not in_car
	if not in_car:
		return
	fuel_bar.value = fuel_pct
	fuel_value.text = "%d%%" % int(round(fuel_pct))
	speed_label.text = "Скорость: %d км/ч" % int(round(speed_kmh))
	var cam_txt := "1-е лицо" if is_first_person else "3-е лицо"
	var light_txt := "Фары: ВКЛ [L]" if headlights else "Фары: ВЫКЛ [L]"
	camera_label.text = "Камера: %s [C]  |  %s" % [cam_txt, light_txt]


func set_prompt(text: String) -> void:
	if text.is_empty():
		prompt_panel.visible = false
	else:
		prompt_label.text = text
		prompt_panel.visible = true


func set_held_item(item_name: String) -> void:
	if item_name.is_empty():
		held_panel.visible = false
	else:
		held_label.text = "В руках: %s" % item_name
		held_panel.visible = true


func show_status(text: String) -> void:
	status_label.text = text
	status_label.visible = true
	_status_timer = 2.6


func toggle_help() -> void:
	help_panel.visible = not help_panel.visible


func set_mouse_paused(paused: bool) -> void:
	pause_banner.visible = paused and not game_over_panel.visible


func show_game_over(meters: float) -> void:
	game_over_panel.visible = true
	pause_banner.visible = false
	final_dist_label.text = "Пройдено: %.2f км (%d м)" % [meters / 1000.0, int(meters)]


func _on_restart_pressed() -> void:
	restart_requested.emit()


func _style_progress_bar(bar: ProgressBar, fill_color: Color) -> void:
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.12, 0.12, 0.14, 0.85)
	bg.corner_radius_top_left = 4
	bg.corner_radius_top_right = 4
	bg.corner_radius_bottom_left = 4
	bg.corner_radius_bottom_right = 4
	bar.add_theme_stylebox_override("background", bg)

	var fill := StyleBoxFlat.new()
	fill.bg_color = fill_color
	fill.corner_radius_top_left = 4
	fill.corner_radius_top_right = 4
	fill.corner_radius_bottom_left = 4
	fill.corner_radius_bottom_right = 4
	bar.add_theme_stylebox_override("fill", fill)
