extends Node3D
class_name RoadGenerator

const HOUSE_SCENE: PackedScene = preload("res://scenes/spawn_house.tscn")
const PICKUP_SCENE: PackedScene = preload("res://scenes/pickup_item.tscn")

const CHUNK_LENGTH: float = 80.0
const CHUNK_WIDTH: float = 260.0
const CHUNKS_BEHIND: int = 2
const CHUNKS_AHEAD: int = 8

var target_node: Node3D = null
var _chunks: Dictionary = {} # int chunk_index -> Node3D
var _last_center_chunk: int = -999999

# Shared meshes & materials for fast chunk generation
var _ground_shape: BoxShape3D
var _ground_mesh: BoxMesh
var _shoulder_mesh: BoxMesh
var _road_mesh: BoxMesh
var _dash_mesh: BoxMesh
var _edge_line_mesh: BoxMesh
var _pole_mesh: CylinderMesh
var _crossbar_mesh: BoxMesh
var _cactus_trunk_mesh: CylinderMesh
var _cactus_arm_mesh: CylinderMesh
var _rock_mesh: BoxMesh

var _mat_sand: StandardMaterial3D
var _mat_shoulder: StandardMaterial3D
var _mat_road: StandardMaterial3D
var _mat_yellow: StandardMaterial3D
var _mat_white: StandardMaterial3D
var _mat_wood: StandardMaterial3D
var _mat_cactus: StandardMaterial3D
var _mat_rock: StandardMaterial3D


func _ready() -> void:
	_init_shared_resources()
	_update_chunks(0)


func _process(_delta: float) -> void:
	if target_node == null:
		return
	# Road goes toward -Z, so chunk 0 is at z = 0, chunk 1 at z = -80, etc.
	var current_chunk := int(round(-target_node.global_position.z / CHUNK_LENGTH))
	if current_chunk != _last_center_chunk:
		_update_chunks(current_chunk)


func _init_shared_resources() -> void:
	_ground_shape = BoxShape3D.new()
	_ground_shape.size = Vector3(CHUNK_WIDTH, 1.0, CHUNK_LENGTH)

	_ground_mesh = BoxMesh.new()
	_ground_mesh.size = Vector3(CHUNK_WIDTH, 0.2, CHUNK_LENGTH)

	_shoulder_mesh = BoxMesh.new()
	_shoulder_mesh.size = Vector3(15.0, 0.02, CHUNK_LENGTH)

	_road_mesh = BoxMesh.new()
	_road_mesh.size = Vector3(10.5, 0.025, CHUNK_LENGTH)

	_dash_mesh = BoxMesh.new()
	_dash_mesh.size = Vector3(0.22, 0.01, 4.0)

	_edge_line_mesh = BoxMesh.new()
	_edge_line_mesh.size = Vector3(0.18, 0.01, CHUNK_LENGTH)

	_pole_mesh = CylinderMesh.new()
	_pole_mesh.top_radius = 0.11
	_pole_mesh.bottom_radius = 0.15
	_pole_mesh.height = 6.2

	_crossbar_mesh = BoxMesh.new()
	_crossbar_mesh.size = Vector3(1.8, 0.12, 0.12)

	_cactus_trunk_mesh = CylinderMesh.new()
	_cactus_trunk_mesh.top_radius = 0.22
	_cactus_trunk_mesh.bottom_radius = 0.26
	_cactus_trunk_mesh.height = 2.6

	_cactus_arm_mesh = CylinderMesh.new()
	_cactus_arm_mesh.top_radius = 0.14
	_cactus_arm_mesh.bottom_radius = 0.16
	_cactus_arm_mesh.height = 0.9

	_rock_mesh = BoxMesh.new()
	_rock_mesh.size = Vector3(1.8, 1.1, 1.5)

	_mat_sand = StandardMaterial3D.new()
	_mat_sand.albedo_color = Color(0.82, 0.67, 0.44)
	_mat_sand.roughness = 0.95

	_mat_shoulder = StandardMaterial3D.new()
	_mat_shoulder.albedo_color = Color(0.56, 0.47, 0.35)
	_mat_shoulder.roughness = 0.92

	_mat_road = StandardMaterial3D.new()
	_mat_road.albedo_color = Color(0.21, 0.20, 0.20)
	_mat_road.roughness = 0.88

	_mat_yellow = StandardMaterial3D.new()
	_mat_yellow.albedo_color = Color(0.92, 0.74, 0.16)
	_mat_yellow.roughness = 0.7

	_mat_white = StandardMaterial3D.new()
	_mat_white.albedo_color = Color(0.88, 0.88, 0.85)
	_mat_white.roughness = 0.7

	_mat_wood = StandardMaterial3D.new()
	_mat_wood.albedo_color = Color(0.38, 0.26, 0.16)
	_mat_wood.roughness = 0.9

	_mat_cactus = StandardMaterial3D.new()
	_mat_cactus.albedo_color = Color(0.22, 0.48, 0.20)
	_mat_cactus.roughness = 0.85

	_mat_rock = StandardMaterial3D.new()
	_mat_rock.albedo_color = Color(0.64, 0.49, 0.34)
	_mat_rock.roughness = 0.95


func _update_chunks(center_chunk: int) -> void:
	_last_center_chunk = center_chunk
	var min_idx := maxi(-2, center_chunk - CHUNKS_BEHIND)
	var max_idx := center_chunk + CHUNKS_AHEAD

	# Remove old chunks behind
	var to_remove: Array[int] = []
	for idx in _chunks.keys():
		if idx < min_idx or idx > max_idx:
			to_remove.append(idx)
	for idx in to_remove:
		var chunk: Node3D = _chunks[idx]
		_chunks.erase(idx)
		chunk.queue_free()

	# Create missing chunks ahead
	for idx in range(min_idx, max_idx + 1):
		if not _chunks.has(idx):
			var chunk := _create_chunk(idx)
			_chunks[idx] = chunk
			add_child(chunk)


func _create_chunk(chunk_index: int) -> Node3D:
	var chunk := Node3D.new()
	chunk.name = "RoadChunk_%d" % chunk_index
	chunk.position = Vector3(0.0, 0.0, -chunk_index * CHUNK_LENGTH)

	# Solid terrain collision (top face at y = 0.0)
	var ground_body := StaticBody3D.new()
	ground_body.collision_layer = 1
	ground_body.collision_mask = 0
	var ground_col := CollisionShape3D.new()
	ground_col.shape = _ground_shape
	ground_col.position = Vector3(0.0, -0.5, 0.0)
	ground_body.add_child(ground_col)
	chunk.add_child(ground_body)

	# Desert floor mesh
	var sand_mesh := MeshInstance3D.new()
	sand_mesh.mesh = _ground_mesh
	sand_mesh.material_override = _mat_sand
	sand_mesh.position = Vector3(0.0, -0.1, 0.0)
	chunk.add_child(sand_mesh)

	# Gravel shoulder
	var shoulder := MeshInstance3D.new()
	shoulder.mesh = _shoulder_mesh
	shoulder.material_override = _mat_shoulder
	shoulder.position = Vector3(0.0, 0.005, 0.0)
	chunk.add_child(shoulder)

	# Asphalt road
	var road := MeshInstance3D.new()
	road.mesh = _road_mesh
	road.material_override = _mat_road
	road.position = Vector3(0.0, 0.015, 0.0)
	chunk.add_child(road)

	# Road edge white lines
	for side_x in [-4.8, 4.8]:
		var edge := MeshInstance3D.new()
		edge.mesh = _edge_line_mesh
		edge.material_override = _mat_white
		edge.position = Vector3(side_x, 0.028, 0.0)
		chunk.add_child(edge)

	# Center dashed yellow lines
	for i in range(8):
		var z_off := -CHUNK_LENGTH * 0.5 + 5.0 + i * 10.0
		var dash := MeshInstance3D.new()
		dash.mesh = _dash_mesh
		dash.material_override = _mat_yellow
		dash.position = Vector3(0.0, 0.028, z_off)
		chunk.add_child(dash)

	# Deterministic RNG per chunk index so world looks consistent
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(chunk_index * 7919 + 42)

	# Telephone poles along left shoulder
	for pole_z in [-20.0, 20.0]:
		var pole_root := Node3D.new()
		pole_root.position = Vector3(-9.5, 0.0, pole_z)
		var pole := MeshInstance3D.new()
		pole.mesh = _pole_mesh
		pole.material_override = _mat_wood
		pole.position = Vector3(0.0, 3.1, 0.0)
		pole_root.add_child(pole)

		var bar := MeshInstance3D.new()
		bar.mesh = _crossbar_mesh
		bar.material_override = _mat_wood
		bar.position = Vector3(0.0, 5.7, 0.0)
		pole_root.add_child(bar)
		chunk.add_child(pole_root)

	# Roadside / Starter Houses
	if chunk_index == 0:
		var starter_house := HOUSE_SCENE.instantiate() as LootHouse
		starter_house.is_starter_house = true
		starter_house.position = Vector3(13.5, 0.0, 2.5)
		chunk.add_child(starter_house)
	elif chunk_index > 0 and chunk_index % 3 == 0:
		var house := HOUSE_SCENE.instantiate() as LootHouse
		house.is_starter_house = false
		var right_side := rng.randf() > 0.45
		if right_side:
			house.position = Vector3(14.5, 0.0, rng.randf_range(-15.0, 15.0))
		else:
			house.position = Vector3(-14.5, 0.0, rng.randf_range(-15.0, 15.0))
			house.rotation.y = PI
		chunk.add_child(house)
	elif chunk_index >= 2 and rng.randf() < 0.55:
		# Occasional roadside loot drop near shoulder
		var item := PICKUP_SCENE.instantiate() as PickupItem
		var roll := rng.randf()
		if roll < 0.42:
			item.setup(PickupItem.ItemType.FUEL)
		elif roll < 0.75:
			item.setup(PickupItem.ItemType.FOOD)
		else:
			item.setup(PickupItem.ItemType.HEALTH)
		var side_sign := 1.0 if rng.randf() > 0.5 else -1.0
		item.position = Vector3(side_sign * rng.randf_range(6.8, 8.8), 0.35, rng.randf_range(-25.0, 25.0))
		chunk.add_child(item)

	# Desert cacti & rocks off-road
	for i in range(14):
		var side := 1.0 if rng.randf() > 0.5 else -1.0
		var rx := side * rng.randf_range(16.0, 115.0)
		var rz := rng.randf_range(-CHUNK_LENGTH * 0.48, CHUNK_LENGTH * 0.48)
		# Keep clear around roadside house area
		if absf(rx) < 24.0 and (chunk_index == 0 or (chunk_index > 0 and chunk_index % 3 == 0)):
			continue

		if rng.randf() < 0.58:
			_add_cactus(chunk, Vector3(rx, 0.0, rz), rng)
		else:
			_add_rock(chunk, Vector3(rx, 0.0, rz), rng)

	return chunk


func _add_cactus(parent: Node3D, pos: Vector3, rng: RandomNumberGenerator) -> void:
	var c := Node3D.new()
	c.position = pos
	var s := rng.randf_range(0.75, 1.45)
	c.scale = Vector3(s, s, s)
	c.rotation.y = rng.randf_range(0.0, TAU)

	var trunk := MeshInstance3D.new()
	trunk.mesh = _cactus_trunk_mesh
	trunk.material_override = _mat_cactus
	trunk.position = Vector3(0.0, 1.3, 0.0)
	c.add_child(trunk)

	var arm_l := MeshInstance3D.new()
	arm_l.mesh = _cactus_arm_mesh
	arm_l.material_override = _mat_cactus
	arm_l.position = Vector3(-0.38, 1.55, 0.0)
	arm_l.rotation_degrees = Vector3(0.0, 0.0, 35.0)
	c.add_child(arm_l)

	var arm_r := MeshInstance3D.new()
	arm_r.mesh = _cactus_arm_mesh
	arm_r.material_override = _mat_cactus
	arm_r.position = Vector3(0.38, 1.35, 0.0)
	arm_r.rotation_degrees = Vector3(0.0, 0.0, -35.0)
	c.add_child(arm_r)

	parent.add_child(c)


func _add_rock(parent: Node3D, pos: Vector3, rng: RandomNumberGenerator) -> void:
	var rock := MeshInstance3D.new()
	rock.mesh = _rock_mesh
	rock.material_override = _mat_rock
	var sx := rng.randf_range(0.7, 2.8)
	var sy := rng.randf_range(0.5, 2.2)
	var sz := rng.randf_range(0.7, 2.6)
	rock.scale = Vector3(sx, sy, sz)
	rock.position = pos + Vector3(0.0, 0.35 * sy, 0.0)
	rock.rotation = Vector3(rng.randf_range(-0.2, 0.2), rng.randf_range(0.0, TAU), rng.randf_range(-0.2, 0.2))
	parent.add_child(rock)
