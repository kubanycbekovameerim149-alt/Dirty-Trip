extends CharacterBody3D
class_name PlayerController

signal stats_changed(health: float, hunger: float)
signal prompt_changed(text: String)
signal held_item_changed(item_name: String)
signal status_message(text: String)
signal player_died

@export var walk_speed: float = 5.4
@export var sprint_speed: float = 8.4
@export var jump_velocity: float = 4.9
@export var mouse_sensitivity: float = 0.16
@export var hunger_drain_per_sec: float = 0.28
@export var starvation_damage_per_sec: float = 1.5

var health: float = 100.0
var max_health: float = 100.0
var hunger: float = 100.0
var max_hunger: float = 100.0

var is_in_car: bool = false
var current_car: CarVehicle = null
var held_item: PickupItem = null
var is_dead: bool = false
var world_root: Node3D = null

var _pitch: float = 0.0
var _gravity: float = 16.0

@onready var head: Node3D = $Head
@onready var camera: Camera3D = $Head/Camera3D
@onready var interact_ray: RayCast3D = $Head/Camera3D/InteractRay
@onready var hand_socket: Marker3D = $Head/Camera3D/HandSocket
@onready var body_col: CollisionShape3D = $CollisionShape3D


func _ready() -> void:
	add_to_group("player")
	camera.current = true
	stats_changed.emit(health, hunger)
	held_item_changed.emit("")


func _unhandled_input(event: InputEvent) -> void:
	if is_dead or is_in_car:
		return

	if event is InputEventMouseMotion and Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
		rotate_y(deg_to_rad(-event.relative.x * mouse_sensitivity))
		_pitch = clampf(_pitch - event.relative.y * mouse_sensitivity, -82.0, 82.0)
		head.rotation_degrees.x = _pitch

	if event.is_action_pressed("interact"):
		_try_interact()
	elif event.is_action_pressed("use_item"):
		_try_use_item()
	elif event.is_action_pressed("drop_item"):
		_drop_held_item()


func _physics_process(delta: float) -> void:
	if is_dead:
		return

	_update_survival(delta)

	if is_in_car:
		if current_car:
			global_position = current_car.global_position
		prompt_changed.emit("")
		return

	if not is_on_floor():
		velocity.y -= _gravity * delta
	elif Input.is_action_just_pressed("jump"):
		velocity.y = jump_velocity

	var input_dir := Input.get_vector("move_left", "move_right", "move_forward", "move_backward")
	var direction := (transform.basis * Vector3(input_dir.x, 0.0, input_dir.y)).normalized()
	var speed := sprint_speed if Input.is_action_pressed("sprint") else walk_speed

	if direction != Vector3.ZERO:
		velocity.x = direction.x * speed
		velocity.z = direction.z * speed
	else:
		velocity.x = move_toward(velocity.x, 0.0, speed * 10.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, speed * 10.0 * delta)

	move_and_slide()
	_update_interact_prompt()


func _update_survival(delta: float) -> void:
	var prev_h := health
	var prev_hu := hunger

	hunger = maxf(0.0, hunger - hunger_drain_per_sec * delta)
	if hunger <= 0.0:
		health = maxf(0.0, health - starvation_damage_per_sec * delta)

	if not is_equal_approx(prev_h, health) or not is_equal_approx(prev_hu, hunger):
		stats_changed.emit(health, hunger)

	if health <= 0.0 and not is_dead:
		is_dead = true
		if is_in_car and current_car:
			current_car.exit_car()
		player_died.emit()


func _get_ray_target() -> Object:
	if not interact_ray.is_colliding():
		return null
	return interact_ray.get_collider()


func _update_interact_prompt() -> void:
	var target := _get_ray_target()
	if target == null:
		if held_item and held_item.item_type != PickupItem.ItemType.FUEL:
			prompt_changed.emit("[ЛКМ / F] Использовать: %s  |  [G] Бросить" % held_item.item_name)
		else:
			prompt_changed.emit("")
		return

	if target is CarVehicle:
		var car := target as CarVehicle
		var holding_fuel := held_item != null and held_item.item_type == PickupItem.ItemType.FUEL
		prompt_changed.emit(car.get_interact_prompt(holding_fuel))
	elif target is PickupItem:
		var item := target as PickupItem
		prompt_changed.emit(item.get_interact_prompt())
	else:
		if held_item and held_item.item_type != PickupItem.ItemType.FUEL:
			prompt_changed.emit("[ЛКМ / F] Использовать: %s  |  [G] Бросить" % held_item.item_name)
		else:
			prompt_changed.emit("")


func _try_interact() -> void:
	var target := _get_ray_target()
	if target is CarVehicle:
		enter_vehicle(target as CarVehicle)
		return

	if target is PickupItem:
		_pickup_item(target as PickupItem)


func _try_use_item() -> void:
	var target := _get_ray_target()

	# If looking at food/health directly on the ground while hands are empty, consume immediately
	if held_item == null and target is PickupItem:
		var ground_item := target as PickupItem
		if ground_item.item_type == PickupItem.ItemType.FOOD or ground_item.item_type == PickupItem.ItemType.HEALTH:
			_consume_item(ground_item)
			return

	if held_item == null:
		return

	if held_item.item_type == PickupItem.ItemType.FUEL:
		if target is CarVehicle:
			var car := target as CarVehicle
			var used := car.refuel(held_item.amount)
			if used > 0.01:
				held_item.amount -= used
				held_item.update_fuel_label()
				status_message.emit("Заправлено +%.0f л бензина!" % used)
				if held_item.amount <= 0.5:
					held_item.queue_free()
					held_item = null
					held_item_changed.emit("")
				else:
					held_item_changed.emit(held_item.item_name)
			else:
				status_message.emit("Бак уже полный!")
		else:
			status_message.emit("Подойдите к машине, чтобы залить бензин")
	else:
		_consume_item(held_item)
		held_item = null
		held_item_changed.emit("")


func _consume_item(item: PickupItem) -> void:
	match item.item_type:
		PickupItem.ItemType.FOOD:
			hunger = minf(max_hunger, hunger + item.amount)
			health = minf(max_health, health + 10.0)
			status_message.emit("Вы поели (+%.0f голод, +10 здоровье)" % item.amount)
		PickupItem.ItemType.HEALTH:
			health = minf(max_health, health + item.amount)
			status_message.emit("Вылечено +%.0f здоровья!" % item.amount)
	stats_changed.emit(health, hunger)
	item.queue_free()


func _pickup_item(item: PickupItem) -> void:
	if held_item != null:
		_drop_held_item()

	held_item = item
	held_item.set_held(true)
	if held_item.get_parent():
		held_item.get_parent().remove_child(held_item)
	hand_socket.add_child(held_item)
	held_item.position = Vector3.ZERO
	held_item.rotation = Vector3(0, 0.4, 0)
	held_item_changed.emit(held_item.item_name)


func _drop_held_item() -> void:
	if held_item == null:
		return
	var item := held_item
	held_item = null
	held_item_changed.emit("")

	var drop_pos := camera.global_position - camera.global_transform.basis.z * 1.15
	hand_socket.remove_child(item)
	var parent_node := world_root if world_root else get_parent()
	parent_node.add_child(item)
	item.global_position = drop_pos
	item.set_held(false)
	item.linear_velocity = -camera.global_transform.basis.z * 3.0 + Vector3.UP * 1.2


func enter_vehicle(car: CarVehicle) -> void:
	if is_in_car or car.is_occupied:
		return

	# Place any held item safely into the pickup truck bed
	if held_item != null:
		var item := held_item
		held_item = null
		held_item_changed.emit("")
		hand_socket.remove_child(item)
		var parent_node := world_root if world_root else get_parent()
		parent_node.add_child(item)
		item.global_position = car.global_position + car.global_transform.basis * Vector3(0.0, 1.35, -1.35)
		item.set_held(false)

	is_in_car = true
	current_car = car
	visible = false
	body_col.disabled = true
	camera.current = false
	prompt_changed.emit("")
	car.enter_car(self)


func exit_vehicle(exit_pos: Vector3, yaw: float) -> void:
	is_in_car = false
	current_car = null
	global_position = exit_pos
	global_rotation = Vector3(0.0, yaw, 0.0)
	_pitch = 0.0
	head.rotation_degrees.x = 0.0
	velocity = Vector3.ZERO
	visible = true
	body_col.disabled = false
	camera.current = true
