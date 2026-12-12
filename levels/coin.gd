extends Area3D

@export var coin_id: String = "coin_1"

var mesh_inst: MeshInstance3D
var time_passed: float = 0.0

func _ready() -> void:
	if coin_id in SaveData.collected_ids:
		queue_free()
		return

	collision_layer = 0
	collision_mask = 1 | 2 | 4
	body_entered.connect(_on_body_entered)

	# Создаём золотой диск монетки процедурно
	mesh_inst = MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.35
	cyl.bottom_radius = 0.35
	cyl.height = 0.08
	mesh_inst.mesh = cyl
	mesh_inst.rotation_degrees.x = 90.0

	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.82, 0.15)
	mat.metallic = 0.9
	mat.roughness = 0.2
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.75, 0.1)
	mat.emission_energy_multiplier = 1.4
	mesh_inst.material_override = mat
	add_child(mesh_inst)

func _process(delta: float) -> void:
	time_passed += delta
	if mesh_inst:
		mesh_inst.rotation_degrees.y += 140.0 * delta
		mesh_inst.position.y = sin(time_passed * 3.5) * 0.12

func _on_body_entered(body: Node3D) -> void:
	if body.is_in_group("player"):
		SaveData.collect_coin(coin_id)
		if body.has_method("update_hud"):
			body.update_hud(Color(1.0, 0.85, 0.1, 0.35))
		queue_free()
