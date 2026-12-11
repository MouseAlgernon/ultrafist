@tool
extends MeshInstance3D

@export var rebuild: bool = false:
	set(value):
		if value:
			generate_spiral()

@export var turns: float = 3.0				# количество витков
@export var height: float = 6.0				# общая высота спирали
@export var spiral_radius: float = 2.0		# радиус самой спирали
@export var tube_radius: float = 0.25		# толщина трубы/прута
@export var steps_per_turn: int = 32		# плавность по длине
@export var radial_segments: int = 12		# количество граней сечения

func _ready() -> void:
	if not mesh:
		generate_spiral()

func generate_spiral() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var total_steps := int(turns * steps_per_turn)
	var rings: Array = []

	for i in range(total_steps + 1):
		var t := float(i) / float(total_steps)
		var angle := t * turns * TAU
		var center := Vector3(cos(angle) * spiral_radius, t * height, sin(angle) * spiral_radius)

		# Касательная вдоль спирали
		var tangent := Vector3(-sin(angle) * spiral_radius, height / (turns * TAU), cos(angle) * spiral_radius).normalized()
		var normal := Vector3(cos(angle), 0.0, sin(angle)).normalized()
		var binormal := tangent.cross(normal).normalized()
		normal = binormal.cross(tangent).normalized()

		var ring: Array[Vector3] = []
		var uvs: Array[Vector2] = []
		for j in range(radial_segments + 1):
			var theta := (float(j) / float(radial_segments)) * TAU
			var offset := (normal * cos(theta) + binormal * sin(theta)) * tube_radius
			ring.append(center + offset)
			uvs.append(Vector2(float(j) / radial_segments, t * turns * 4.0))
		rings.append([ring, uvs])

	for i in range(total_steps):
		var r1: Array = rings[i][0]
		var uv1: Array = rings[i][1]
		var r2: Array = rings[i + 1][0]
		var uv2: Array = rings[i + 1][1]

		for j in range(radial_segments):
			st.set_uv(uv1[j])
			st.add_vertex(r1[j])
			st.set_uv(uv2[j])
			st.add_vertex(r2[j])
			st.set_uv(uv2[j + 1])
			st.add_vertex(r2[j + 1])

			st.set_uv(uv1[j])
			st.add_vertex(r1[j])
			st.set_uv(uv2[j + 1])
			st.add_vertex(r2[j + 1])
			st.set_uv(uv1[j + 1])
			st.add_vertex(r1[j + 1])

	st.generate_normals()
	mesh = st.commit()
