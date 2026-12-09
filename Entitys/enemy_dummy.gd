class_name EnemyDummy
extends EnemyBase

@export var hologram_color: Color = Color(0.15, 0.75, 1.0, 0.55)				# полупрозрачный голубой цвет

func _ready() -> void:
	can_move = false
	can_melee = false
	can_shoot = false
	super._ready()
	apply_hologram_material()

func apply_hologram_material() -> void:											# красим все меши манекена в прозрачный голубой
	var holo_mat = StandardMaterial3D.new()
	holo_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	holo_mat.albedo_color = hologram_color
	holo_mat.emission_enabled = true
	holo_mat.emission = Color(0.1, 0.65, 1.0)
	holo_mat.emission_energy_multiplier = 0.8
	holo_mat.roughness = 0.2

	for mesh_node in find_children("*", "MeshInstance3D", true, false):
		mesh_node.material_override = holo_mat
