class_name Cluster
## Many model pieces joined into one mesh per material, so that a whole street is a few draw calls.

var _parts := {}  # material name -> its growing arrays


## "part" comes from Models.parts. Turns about the vertical and even sizes only.
func add(part: Dictionary, at: Transform3D, tint: Color) -> void:
	var to: Dictionary = _parts.get_or_add(part.kind, {"verts": PackedVector3Array(), "normals": PackedVector3Array(), "colours": PackedColorArray(),
			"uvs": PackedVector2Array(), "soft": PackedVector2Array(), "index": PackedInt32Array()})
	var first: int = to.verts.size()
	var turn := Transform3D(at.basis.orthonormalized(), Vector3.ZERO)
	to.verts.append_array(at * (part.verts as PackedVector3Array))
	to.normals.append_array(turn * (part.normals as PackedVector3Array))
	to.uvs.append_array(part.uvs)
	var colours := PackedColorArray()
	colours.resize(part.verts.size())
	colours.fill(tint)
	to.colours.append_array(colours)
	var soft := PackedVector2Array()
	for n in turn * (part.soft as PackedVector3Array):
		soft.append(n.octahedron_encode())
	to.soft.append_array(soft)
	var index := PackedInt32Array()
	for k: int in part.index:
		index.append(first + k)
	to.index.append_array(index)


func kinds() -> Array:
	return _parts.keys()


## Three for each triangle.
func corners(kind: String) -> PackedVector3Array:
	var out := PackedVector3Array()
	var verts: PackedVector3Array = _parts[kind].verts
	for k: int in _parts[kind].index:
		out.append(verts[k])
	return out


func node(kind: String, own: Material) -> MeshInstance3D:
	var p: Dictionary = _parts[kind]
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = p.verts
	arrays[Mesh.ARRAY_NORMAL] = p.normals
	arrays[Mesh.ARRAY_COLOR] = p.colours
	arrays[Mesh.ARRAY_TEX_UV] = p.uvs
	arrays[Mesh.ARRAY_TEX_UV2] = p.soft
	arrays[Mesh.ARRAY_INDEX] = p.index
	var m := MeshInstance3D.new()
	m.mesh = ArrayMesh.new()
	m.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	m.material_override = own
	m.name = kind
	return m
