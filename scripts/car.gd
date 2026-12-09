extends VehicleBody3D
class_name CarVehicle

signal exited_car(player_node: Node3D)

@export var max_engine_force: float = 2800.0
@export var max_brake_force: float = 75.0
@export var max_steer_angle: float = 0.52
@export var steer_speed: float = 3.2
@export var max_speed_kmh: float = 115.0
@export var max_fuel: float = 100.0
@export var fuel_consumption_per_sec: float = 0.42

var fuel: float = 65.0
var is_occupied: bool = false
var is_first_person: bool = true
var driver_player: Node3D = null
var headlights_on: bool = false

var _fp_yaw: float = 0.0
var _fp_pitch: float = 0.0
var _tp_yaw: float = 0.0
var _tp_pitch: float = -12.0
var _current_steer: float = 0.0

@onready var fp_pivot: Node3D = $FirstPersonPivot
@onready var fp_cam: Camera3D = $FirstPersonPivot/FirstPersonCam
@onready var tp_rig: Node3D = $ThirdPersonRig
@onready var tp_cam: Camera3D = $ThirdPersonRig/SpringArm3D/ThirdPersonCam
@onready var steering_wheel: Node3D = $ChassisVisual/SteeringWheelPivot
@onready var exit_point_left: Marker3D = $ExitPointLeft
@onready var exit_point_right: Marker3D = $ExitPointRight
@onready var headlight_left: SpotLight3D = $HeadlightLeft
@onready var headlight_right: SpotLight3D = $HeadlightRight
@onready var taillight_left: MeshInstance3D = $ChassisVisual/TaillightLeft
@onready var taillight_right: MeshInstance3D = $ChassisVisual/TaillightRight


func _ready() -> void:
	add_to_group("car")
	add_to_group("interactable")
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = Vector3(0.0, -0.35, 0.0)
	fp_cam.current = false
	tp_cam.current = false
	_update_headlights()


func enter_car(player: Node3D) -> void:
	if is_occupied:
		return
	driver_player = player
	is_occupied = true
	_fp_yaw = 0.0
	_fp_pitch = 0.0
	_tp_yaw = 0.0
	_tp_pitch = -12.0
	_apply_camera_mode()


func exit_car() -> void:
	if not is_occupied:
		return
	is_occupied = false
	engine_force = 0.0
	brake = 15.0
	fp_cam.current = false
	tp_cam.current = false
	var p := driver_player
	driver_player = null
	if p:
		var exit_pos := _find_safe_exit_position()
		exited_car.emit(p)
		p.exit_vehicle(exit_pos, global_rotation.y + PI)


func _find_safe_exit_position() -> Vector3:
	var space_state := get_world_3d().direct_space_state
	for marker in [exit_point_left, exit_point_right]:
		var query := PhysicsRayQueryParameters3D.create(
			global_position + Vector3(0, 1.0, 0),
			marker.global_position + Vector3(0, 0.5, 0),
			1
		)
		var res := space_state.intersect_ray(query)
		if res.is_empty():
			return marker.global_position
	return global_position + Vector3(0, 2.4, 0)


func toggle_camera() -> void:
	is_first_person = not is_first_person
	if is_occupied:
		_apply_camera_mode()


func _apply_camera_mode() -> void:
	fp_cam.current = is_first_person
	tp_cam.current = not is_first_person


func refuel(amount: float) -> float:
	var needed := max_fuel - fuel
	if needed <= 0.01:
		return 0.0
	var used := minf(amount, needed)
	fuel += used
	return used


func get_speed_kmh() -> float:
	return linear_velocity.length() * 3.6


func get_interact_prompt(holding_fuel: bool = false) -> String:
	if holding_fuel:
		return "[ЛКМ / F] Заправить бак (%.0f%%)  |  [E] Сесть за руль" % get_fuel_percent()
	return "[E] Сесть за руль  (Топливо: %.0f%%)" % get_fuel_percent()


func get_fuel_percent() -> float:
	return clampf((fuel / max_fuel) * 100.0, 0.0, 100.0)


func _unhandled_input(event: InputEvent) -> void:
	if not is_occupied:
		return

	if event is InputEventMouseMotion and Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
		var sens := 0.16
		if is_first_person:
			_fp_yaw = clampf(_fp_yaw - event.relative.x * sens, -85.0, 85.0)
			_fp_pitch = clampf(_fp_pitch - event.relative.y * sens, -45.0, 45.0)
			fp_pivot.rotation_degrees = Vector3(_fp_pitch, 180.0 + _fp_yaw, 0.0)
		else:
			_tp_yaw = wrapf(_tp_yaw - event.relative.x * sens, -180.0, 180.0)
			_tp_pitch = clampf(_tp_pitch - event.relative.y * sens, -45.0, 10.0)
			tp_rig.rotation_degrees = Vector3(_tp_pitch, 180.0 + _tp_yaw, 0.0)

	if event.is_action_pressed("toggle_camera"):
		toggle_camera()
	elif event.is_action_pressed("interact"):
		exit_car()
	elif event.is_action_pressed("reset_car"):
		_reset_upright()
	elif event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_L:
		headlights_on = not headlights_on
		_update_headlights()


func _physics_process(delta: float) -> void:
	if not is_occupied:
		engine_force = 0.0
		brake = 10.0
		steering = move_toward(steering, 0.0, steer_speed * delta)
		return

	var throttle_in := Input.get_action_strength("move_forward") - Input.get_action_strength("move_backward")
	var steer_in := Input.get_action_strength("move_left") - Input.get_action_strength("move_right")
	var handbrake := Input.is_action_pressed("jump")

	# Speed-sensitive steering limit so high-speed driving feels stable
	var speed_kmh := get_speed_kmh()
	var speed_factor := clampf(1.0 - (speed_kmh / 160.0), 0.38, 1.0)
	var target_steer := steer_in * max_steer_angle * speed_factor
	_current_steer = move_toward(_current_steer, target_steer, steer_speed * delta)
	steering = _current_steer

	if steering_wheel:
		steering_wheel.rotation.z = -_current_steer * 2.4

	# Smoothly recenter third person camera while driving if player isn't actively looking far sideways
	if not is_first_person and speed_kmh > 12.0:
		_tp_yaw = move_toward(_tp_yaw, 0.0, 18.0 * delta)
		tp_rig.rotation_degrees = Vector3(_tp_pitch, 180.0 + _tp_yaw, 0.0)

	# Forward velocity along car's +Z axis
	var forward_dir := global_transform.basis.z
	var forward_speed := linear_velocity.dot(forward_dir)

	var braking := false
	if handbrake:
		engine_force = 0.0
		brake = max_brake_force * 1.4
		braking = true
	elif fuel <= 0.0:
		fuel = 0.0
		engine_force = 0.0
		brake = 1.5 if absf(throttle_in) < 0.1 else 0.0
	else:
		if throttle_in > 0.05:
			if forward_speed < -1.0:
				# Braking while reversing
				engine_force = 0.0
				brake = max_brake_force
				braking = true
			elif speed_kmh < max_speed_kmh:
				engine_force = throttle_in * max_engine_force
				brake = 0.0
			else:
				engine_force = 0.0
				brake = 0.0
		elif throttle_in < -0.05:
			if forward_speed > 1.0:
				# Braking while moving forward
				engine_force = 0.0
				brake = max_brake_force
				braking = true
			elif speed_kmh < 45.0:
				# Reverse
				engine_force = throttle_in * (max_engine_force * 0.65)
				brake = 0.0
			else:
				engine_force = 0.0
				brake = 0.0
		else:
			engine_force = 0.0
			brake = 2.0

		# Consume fuel proportionally when pressing gas
		if absf(throttle_in) > 0.05 and fuel > 0.0:
			fuel = maxf(0.0, fuel - fuel_consumption_per_sec * absf(throttle_in) * delta)

	_update_taillights(braking)


func _reset_upright() -> void:
	var yaw := global_rotation.y
	global_position.y += 1.4
	global_rotation = Vector3(0.0, yaw, 0.0)
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO


func _update_headlights() -> void:
	if headlight_left:
		headlight_left.visible = headlights_on
	if headlight_right:
		headlight_right.visible = headlights_on


func _update_taillights(braking: bool) -> void:
	var col := Color(1.0, 0.12, 0.08) if braking else Color(0.45, 0.05, 0.04)
	var energy := 2.2 if braking else 0.3
	for tl in [taillight_left, taillight_right]:
		if tl and tl.material_override is StandardMaterial3D:
			var mat := tl.material_override as StandardMaterial3D
			mat.albedo_color = col
			mat.emission = col
			mat.emission_energy_multiplier = energy
