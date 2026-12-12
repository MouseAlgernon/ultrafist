extends Area3D

@export var enemies_container: Node3D
@export var one_shot: bool = true

var is_triggered: bool = false

func _ready() -> void:
	collision_layer = 0
	collision_mask = 1 | 2 | 4
	body_entered.connect(_on_body_entered)

	call_deferred("set_enemies_active", false)

func _on_body_entered(body: Node3D) -> void:
	if is_triggered:
		return
	if body.is_in_group("player"):
		is_triggered = true
		set_enemies_active(true)
		if one_shot:
			monitoring = false

func set_enemies_active(active: bool) -> void:
	if not enemies_container:
		return
	for child in enemies_container.get_children():
		if is_instance_valid(child) and child.is_in_group("enemy"):
			if child is Node3D:
				child.visible = active
			child.process_mode = Node.PROCESS_MODE_INHERIT if active else Node.PROCESS_MODE_DISABLED
