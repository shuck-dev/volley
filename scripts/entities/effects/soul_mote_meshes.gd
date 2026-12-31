## Builds the quad and trail strip meshes and MultiMeshes the soul mote drawers show.

class_name SoulMoteMeshes
extends RefCounted

## Half the side of the square the motes are drawn within, far past any court.
const DRAW_REACH := 100000.0

## The corners of the square each body and halo is drawn on, centred on the mote.
const QUAD_CORNERS: Array[Vector2] = [
	Vector2(-0.5, -0.5), Vector2(0.5, -0.5), Vector2(0.5, 0.5), Vector2(-0.5, 0.5)
]


## A MultiMesh of [param capacity] quads drawn for bodies and glows, hidden by [param unused].
static func build_quad_multimesh(capacity: int, unused: SoulMoteInstance) -> MultiMesh:
	return _build_multimesh(_build_quad(), capacity, unused)


## A MultiMesh of trail strips with [param trail_points] vertices, hidden by [param unused].
static func build_strip_multimesh(
	capacity: int, trail_points: int, unused: SoulMoteInstance
) -> MultiMesh:
	return _build_multimesh(_build_strip(trail_points), capacity, unused)


static func _build_multimesh(mesh: ArrayMesh, capacity: int, unused: SoulMoteInstance) -> MultiMesh:
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_2D
	multimesh.use_colors = true
	multimesh.use_custom_data = true
	multimesh.mesh = mesh
	multimesh.instance_count = capacity

	# The transforms hold flight data rather than placements, so culling reads this square instead.
	multimesh.custom_aabb = AABB(
		Vector3(-DRAW_REACH, -DRAW_REACH, -1.0), Vector3(DRAW_REACH * 2.0, DRAW_REACH * 2.0, 2.0)
	)

	for instance_index in capacity:
		multimesh.set_instance_transform_2d(instance_index, unused.packed_transform())
		multimesh.set_instance_custom_data(instance_index, unused.packed_custom_data())

	return multimesh


static func _build_quad() -> ArrayMesh:
	var vertices := PackedVector2Array(QUAD_CORNERS)
	var uvs := PackedVector2Array()

	for corner in QUAD_CORNERS:
		uvs.append(corner + Vector2(0.5, 0.5))

	return _build_mesh(
		Mesh.PRIMITIVE_TRIANGLES, vertices, uvs, PackedInt32Array([0, 1, 2, 0, 2, 3])
	)


# Each vertex holds how far along the trail it sits in x and its side in y, for the shader.
static func _build_strip(trail_points: int) -> ArrayMesh:
	var vertices := PackedVector2Array()
	var last_point := trail_points - 1

	for point_index in trail_points:
		var along := float(point_index) / last_point

		vertices.append(Vector2(along, -1.0))
		vertices.append(Vector2(along, 1.0))

	return _build_mesh(
		Mesh.PRIMITIVE_TRIANGLE_STRIP, vertices, PackedVector2Array(), PackedInt32Array()
	)


static func _build_mesh(
	primitive: Mesh.PrimitiveType,
	vertices: PackedVector2Array,
	uvs: PackedVector2Array,
	indices: PackedInt32Array
) -> ArrayMesh:
	var colours := PackedColorArray()
	colours.resize(vertices.size())
	colours.fill(Color.WHITE)

	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_COLOR] = colours

	if not uvs.is_empty():
		arrays[Mesh.ARRAY_TEX_UV] = uvs

	if not indices.is_empty():
		arrays[Mesh.ARRAY_INDEX] = indices

	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(primitive, arrays, [], {}, Mesh.ARRAY_FLAG_USE_2D_VERTICES)

	return mesh
