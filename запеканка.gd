extends Node3D

func _ready() -> void:															# авто-коллизия для всех мешей и CSG
	for child in find_children("*", "MeshInstance3D", true, false):
		if child.get_child_count() == 0:
			child.create_trimesh_collision()

	for child in find_children("*", "CSGShape3D", true, false):
		child.use_collision = true
