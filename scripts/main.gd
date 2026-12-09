extends Node3D

var max_distance_m: float = 0.0

@onready var road_gen: RoadGenerator = $RoadGenerator
@onready var car: CarVehicle = $Car
@onready var player: PlayerController = $Player
@onready var hud: GameHUD = $HUD


func _ready() -> void:
	player.world_root = self
	road_gen.target_node = player

	player.stats_changed.connect(hud.update_stats)
	player.prompt_changed.connect(hud.set_prompt)
	player.held_item_changed.connect(hud.set_held_item)
	player.status_message.connect(hud.show_status)
	player.player_died.connect(_on_player_died)
	hud.restart_requested.connect(_on_restart_requested)

	hud.update_stats(player.health, player.hunger)
	hud.update_distance(0.0)
	_capture_mouse()


func _process(_delta: float) -> void:
	var ref_pos := car.global_position if player.is_in_car else player.global_position
	max_distance_m = maxf(max_distance_m, -ref_pos.z)
	hud.update_distance(max_distance_m)
	hud.update_car_hud(
		player.is_in_car,
		car.get_fuel_percent(),
		car.get_speed_kmh(),
		car.is_first_person,
		car.headlights_on
	)


func _unhandled_input(event: InputEvent) -> void:
	if player.is_dead:
		return

	if event.is_action_pressed("ui_cancel"):
		if Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
			Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
			hud.set_mouse_paused(true)
		else:
			_capture_mouse()
	elif event.is_action_pressed("toggle_help"):
		hud.toggle_help()
	elif event is InputEventMouseButton and event.pressed and Input.get_mouse_mode() != Input.MOUSE_MODE_CAPTURED:
		_capture_mouse()


func _capture_mouse() -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	hud.set_mouse_paused(false)


func _on_player_died() -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	hud.show_game_over(max_distance_m)


func _on_restart_requested() -> void:
	get_tree().reload_current_scene()
