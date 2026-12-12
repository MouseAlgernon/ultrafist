@tool
extends EditorScript

func _run() -> void:
	var path := "res://balance.gd"
	if not FileAccess.file_exists(path):
		push_error("Файл res://balance.gd не найден! Проверь путь.")
		return

	var file := FileAccess.open(path, FileAccess.READ)
	var content := file.get_as_text()
	file.close()

	# Твои итоговые значения со скриншотов
	var updates := {
		"player_max_hp": 100,
		"player_walk_speed": 10.0,
		"player_sprint_speed": 16.0,
		"punch_damage": 20,
		"punch_delay": 0.2,
		"slam_damage": 40,
		"wind_base_damage": 10,
		"wind_wall_damage": 20,
		"shield_max_pressure": 5.0,
		"shield_recovery_rate": 2.5,
		"block_melee_mult": 0.3,
		"blood_heal_min": 3,
		"blood_heal_max": 11,
		"blood_heal_curve": 1.5,
		"trauma_duration": 0.9,
		"trauma_heal_mult": 0.35,
		"runner_hp": 60,
		"runner_speed": 13.5,
		"runner_melee_damage": 15,
		"turret_hp": 75,
		"turret_bullet_damage": 20,
		"turret_bullet_pressure": 1.5
	}

	var regex := RegEx.new()
	var updated_count := 0
	var added_count := 0

	for key in updates.keys():
		var val = updates[key]
		var val_str := ("%d" % val) if val is int else ("%.2f" % val)
		regex.compile("(?m)^(\\s*var\\s+" + key + "\\b[^=]*=\\s*)([^#\\r\\n]+)")
		var m := regex.search(content)
		if m:
			content = regex.sub(content, "${1}" + val_str + " ", false)
			updated_count += 1
		else:
			var type_hint := ": int = " if val is int else ": float = "
			content += "\nvar " + key + type_hint + val_str
			added_count += 1

	var out := FileAccess.open(path, FileAccess.WRITE)
	out.store_string(content)
	out.close()

	EditorInterface.get_resource_filesystem().scan()
	print("✅ ГОТОВО! Обновлено в res://balance.gd: %d переменных, добавлено новых: %d." % [updated_count, added_count])
