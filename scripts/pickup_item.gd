extends RigidBody3D
class_name PickupItem

enum ItemType {
	FOOD,
	FUEL,
	HEALTH,
}

@export var item_type: ItemType = ItemType.FOOD
@export var item_name: String = "Еда"
@export var amount: float = 35.0

var is_held: bool = false

@onready var visual_root: Node3D = $VisualRoot
@onready var collision_shape: CollisionShape3D = $CollisionShape3D


func _ready() -> void:
	add_to_group("interactable")
	add_to_group("pickup_item")
	_build_visual()


func setup(type: ItemType, custom_amount: float = -1.0) -> void:
	item_type = type
	match item_type:
		ItemType.FOOD:
			item_name = "Еда (Консервы)"
			amount = custom_amount if custom_amount > 0.0 else 35.0
		ItemType.FUEL:
			amount = custom_amount if custom_amount > 0.0 else float(randi_range(25, 45))
			item_name = "Бензин (%.0f л)" % amount
		ItemType.HEALTH:
			item_name = "Аптечка (+Здоровье)"
			amount = custom_amount if custom_amount > 0.0 else 45.0
	if is_inside_tree():
		_build_visual()


func set_held(held: bool) -> void:
	is_held = held
	freeze = held
	collision_shape.disabled = held
	if held:
		linear_velocity = Vector3.ZERO
		angular_velocity = Vector3.ZERO


func get_interact_prompt() -> String:
	match item_type:
		ItemType.FOOD:
			return "[E] Взять: %s  |  [ЛКМ] Съесть" % item_name
		ItemType.FUEL:
			return "[E] Взять: Бензин (%.0f л)" % amount
		ItemType.HEALTH:
			return "[E] Взять: %s  |  [ЛКМ] Использовать" % item_name
	return "[E] Взять предмет"


func update_fuel_label() -> void:
	if item_type == ItemType.FUEL:
		item_name = "Бензин (%.0f л)" % maxf(0.0, amount)


func _build_visual() -> void:
	for child in visual_root.get_children():
		child.queue_free()

	match item_type:
		ItemType.FOOD:
			_build_food_mesh()
		ItemType.FUEL:
			_build_fuel_mesh()
		ItemType.HEALTH:
			_build_health_mesh()


func _build_food_mesh() -> void:
	# Canned food + label stripe
	var body := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.14
	cyl.bottom_radius = 0.14
	cyl.height = 0.26
	body.mesh = cyl

	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.86, 0.56, 0.16)
	mat.roughness = 0.55
	body.material_override = mat
	visual_root.add_child(body)

	var label := MeshInstance3D.new()
	var label_cyl := CylinderMesh.new()
	label_cyl.top_radius = 0.143
	label_cyl.bottom_radius = 0.143
	label_cyl.height = 0.15
	label.mesh = label_cyl
	var lmat := StandardMaterial3D.new()
	lmat.albedo_color = Color(0.92, 0.28, 0.14)
	label.material_override = lmat
	visual_root.add_child(label)

	var box_col := BoxShape3D.new()
	box_col.size = Vector3(0.28, 0.26, 0.28)
	collision_shape.shape = box_col


func _build_fuel_mesh() -> void:
	# Red Jerrycan
	var can := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.32, 0.42, 0.18)
	can.mesh = box
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.82, 0.12, 0.10)
	mat.roughness = 0.4
	can.material_override = mat
	visual_root.add_child(can)

	# Handle bar on top
	var handle := MeshInstance3D.new()
	var hbox := BoxMesh.new()
	hbox.size = Vector3(0.18, 0.06, 0.06)
	handle.mesh = hbox
	handle.position = Vector3(-0.04, 0.24, 0.0)
	handle.material_override = mat
	visual_root.add_child(handle)

	# Yellow nozzle cap
	var cap := MeshInstance3D.new()
	var ccyl := CylinderMesh.new()
	ccyl.top_radius = 0.03
	ccyl.bottom_radius = 0.04
	ccyl.height = 0.11
	cap.mesh = ccyl
	cap.position = Vector3(0.11, 0.24, 0.0)
	cap.rotation_degrees = Vector3(0, 0, -25)
	var ymat := StandardMaterial3D.new()
	ymat.albedo_color = Color(0.95, 0.80, 0.12)
	cap.material_override = ymat
	visual_root.add_child(cap)

	var box_col := BoxShape3D.new()
	box_col.size = Vector3(0.32, 0.46, 0.18)
	collision_shape.shape = box_col


func _build_health_mesh() -> void:
	# White Medkit Box with Red Cross
	var kit := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.34, 0.14, 0.26)
	kit.mesh = box
	var wmat := StandardMaterial3D.new()
	wmat.albedo_color = Color(0.95, 0.96, 0.98)
	wmat.roughness = 0.35
	kit.material_override = wmat
	visual_root.add_child(kit)

	var rmat := StandardMaterial3D.new()
	rmat.albedo_color = Color(0.88, 0.10, 0.12)

	var cross_h := MeshInstance3D.new()
	var ch := BoxMesh.new()
	ch.size = Vector3(0.16, 0.02, 0.05)
	cross_h.mesh = ch
	cross_h.position = Vector3(0, 0.075, 0)
	cross_h.material_override = rmat
	visual_root.add_child(cross_h)

	var cross_v := MeshInstance3D.new()
	var cv := BoxMesh.new()
	cv.size = Vector3(0.05, 0.02, 0.16)
	cross_v.mesh = cv
	cross_v.position = Vector3(0, 0.075, 0)
	cross_v.material_override = rmat
	visual_root.add_child(cross_v)

	var box_col := BoxShape3D.new()
	box_col.size = Vector3(0.34, 0.16, 0.26)
	collision_shape.shape = box_col
