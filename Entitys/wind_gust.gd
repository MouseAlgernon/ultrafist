extends Area3D

@onready var particles: GPUParticles3D = get_node_or_null("GPUParticles3D")
var is_jump_mode: bool = false

func _ready() -> void:
	if is_jump_mode:
		if particles:
			particles.emitting = false
			particles.hide()
	else:
		if particles:
			particles.emitting = true

	await get_tree().physics_frame
	await get_tree().physics_frame

	var push_dir := -global_transform.basis.z
	var flat_dir := Vector3(push_dir.x, 0.0, push_dir.z).normalized()

	if is_jump_mode:
		for body in get_overlapping_bodies():
			if not body.is_in_group("player") and "velocity" in body:
				body.velocity.x += flat_dir.x * Balance.ult_jump_enemy_nudge
				body.velocity.z += flat_dir.z * Balance.ult_jump_enemy_nudge
		queue_free()
		return

	var base_dmg := int(Balance.punch_damage * Balance.ult_base_damage_mult)
	var wall_dmg := int(Balance.punch_damage * Balance.ult_wall_slam_mult)

	for body in get_overlapping_bodies():
		if not body.is_in_group("player") and body.has_method("apply_wind_push"):
			body.apply_wind_push(push_dir, Balance.ult_push_force, base_dmg, wall_dmg)

	await get_tree().create_timer(0.4).timeout
	queue_free()
