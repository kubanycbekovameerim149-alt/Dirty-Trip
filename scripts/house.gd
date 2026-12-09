extends Node3D
class_name LootHouse

const PICKUP_SCENE: PackedScene = preload("res://scenes/pickup_item.tscn")

@export var is_starter_house: bool = true

@onready var spawn_points_root: Node3D = $SpawnPoints


func _ready() -> void:
	_spawn_random_loot()


func _spawn_random_loot() -> void:
	var markers: Array[Node] = spawn_points_root.get_children()
	if markers.is_empty():
		return

	markers.shuffle()

	var loot_queue: Array[PickupItem.ItemType] = []
	if is_starter_house:
		# Guarantee all 3 item types appear in the starting house, with random positions
		loot_queue.append(PickupItem.ItemType.FUEL)
		loot_queue.append(PickupItem.ItemType.FUEL)
		loot_queue.append(PickupItem.ItemType.FOOD)
		loot_queue.append(PickupItem.ItemType.FOOD)
		loot_queue.append(PickupItem.ItemType.HEALTH)
		loot_queue.append(PickupItem.ItemType.HEALTH)
		# Plus extra random items
		var extra_count := randi_range(2, 4)
		for i in extra_count:
			loot_queue.append(_pick_random_type())
	else:
		var count := randi_range(3, mini(6, markers.size()))
		for i in count:
			loot_queue.append(_pick_random_type())

	var spawn_limit := mini(loot_queue.size(), markers.size())
	for i in spawn_limit:
		var marker := markers[i] as Node3D
		var item := PICKUP_SCENE.instantiate() as PickupItem
		item.setup(loot_queue[i])
		add_child(item)
		item.global_position = marker.global_position
		item.rotation.y = randf_range(0.0, TAU)


func _pick_random_type() -> PickupItem.ItemType:
	var r := randf()
	if r < 0.38:
		return PickupItem.ItemType.FUEL
	elif r < 0.74:
		return PickupItem.ItemType.FOOD
	return PickupItem.ItemType.HEALTH
