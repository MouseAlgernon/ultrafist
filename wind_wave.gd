extends Area3D

var speed = 35.0
var direction = Vector3.FORWARD
var lifetime = 0.8

@onready var mesh: MeshInstance3D = $MeshInstance3D

func _ready() -> void:
	if mesh and mesh.material_override:
		var mat = mesh.material_override as ShaderMaterial
		mat.set_shader_parameter("seed", randf_range(0.0, 100.0))
		
		var tween = create_tween()
		tween.tween_property(mat, "shader_parameter/density", 0.0, lifetime)
