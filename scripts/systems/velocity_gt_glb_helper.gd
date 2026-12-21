class_name VelocityGTGlbHelper
extends RefCounted

## Instantiates and configures the CC BY 4.0 Velocity GT GLB model
## ("low poly supercar" by "the 86 guy") for PlayerCar and GarageOverlay.

const GLB_PATH: String = "res://assets/models/velocity_gt.glb"
const TARGET_LENGTH_M: float = 4.58


static func attach_or_update(
		parent_node: Node3D,
		existing_root: Node3D,
		paint_id: String,
		paint_fallback: Color,
		rim_id: String,
		rim_fallback: Color
) -> Dictionary:
	var root: Node3D = existing_root
	if root == null:
		var packed: PackedScene = load(GLB_PATH) as PackedScene
		if packed == null:
			return {}
		root = packed.instantiate() as Node3D
		root.name = "VelocityGTGlb"
		parent_node.add_child(root)
		_normalize_transform(root)

	root.visible = true

	var paint_mat: Material = VehicleMaterialLibrary.get_paint_material(paint_id, paint_fallback)
	var glass_mat: Material = VehicleMaterialLibrary.get_glass_material()
	var hl_mat: Material = VehicleMaterialLibrary.get_headlight_material()
	var tl_mat: Material = VehicleMaterialLibrary.get_taillight_material()
	var tire_mat: Material = VehicleMaterialLibrary.get_tire_material()
	var rotor_mat: Material = VehicleMaterialLibrary.get_rotor_material()
	var caliper_mat: Material = VehicleMaterialLibrary.get_caliper_material()
	var rim_col: Color = rim_fallback if rim_id == "default" else Color(CustomizationCatalog.RIMS.get(rim_id, {}).get("color", rim_fallback))
	var rim_mat: Material = VehicleMaterialLibrary.get_rim_material(rim_col)

	var wheels: Array[Node3D] = [null, null, null, null]
	_apply_recursive(root, paint_mat, glass_mat, hl_mat, tl_mat, tire_mat, rim_mat, rotor_mat, caliper_mat, wheels)

	return {
		"root": root,
		"wheels": wheels,
	}


static func _normalize_transform(root: Node3D) -> void:
	# Measure imported bounds in root-local space before rotating
	var raw_aabb: AABB = _compute_local_aabb(root, Transform3D.IDENTITY)
	if raw_aabb.size.length_squared() < 0.001:
		return

	# If imported Y-axis is the longest axis (Z-up / Y-forward), rotate -90 deg on X
	if raw_aabb.size.y > raw_aabb.size.z and raw_aabb.size.y > raw_aabb.size.x:
		root.rotation_degrees = Vector3(-90.0, 180.0, 0.0)
	else:
		# Already Y-up: orient longest horizontal axis along Z, facing -Z
		if raw_aabb.size.x > raw_aabb.size.z:
			root.rotation_degrees = Vector3(0.0, 90.0, 0.0)
		else:
			root.rotation_degrees = Vector3(0.0, 180.0, 0.0)

	var rot_aabb: AABB = _compute_local_aabb(root, Transform3D(root.basis, Vector3.ZERO))
	var length_z: float = maxf(0.1, rot_aabb.size.z)
	var s: float = TARGET_LENGTH_M / length_z
	root.scale = Vector3(s, s, s)

	# Place tires flush on y = 0.0 and center X/Z
	var final_aabb: AABB = _compute_local_aabb(root, Transform3D(root.basis, Vector3.ZERO))
	var center_x: float = final_aabb.position.x + final_aabb.size.x * 0.5
	var center_z: float = final_aabb.position.z + final_aabb.size.z * 0.5
	root.position = Vector3(-center_x, -final_aabb.position.y, -center_z)


static func _compute_local_aabb(node: Node, xform: Transform3D) -> AABB:
	var combined := AABB()
	var has_any: bool = false
	var stack: Array = [[node, xform]]
	while not stack.is_empty():
		var item: Array = stack.pop_back()
		var cur: Node = item[0]
		var xf: Transform3D = item[1]
		if cur is MeshInstance3D:
			var mi := cur as MeshInstance3D
			if mi.mesh != null:
				var aabb: AABB = xf * mi.mesh.get_aabb()
				if not has_any:
					combined = aabb
					has_any = true
				else:
					combined = combined.merge(aabb)
		for ch in cur.get_children():
			var next_xf: Transform3D = xf
			if ch is Node3D:
				next_xf = xf * (ch as Node3D).transform
			stack.append([ch, next_xf])
	return combined


static func _apply_recursive(
		node: Node,
		paint_mat: Material,
		glass_mat: Material,
		hl_mat: Material,
		tl_mat: Material,
		tire_mat: Material,
		rim_mat: Material,
		rotor_mat: Material,
		caliper_mat: Material,
		wheels: Array[Node3D]
) -> void:
	var nname: String = node.name
	if node is Node3D:
		if nname == "S.Wheel.Ft.l":
			wheels[0] = node as Node3D
		elif nname == "S.Wheel.Ft.R":
			wheels[1] = node as Node3D
		elif nname == "S.Wheel.Bk.L":
			wheels[2] = node as Node3D
		elif nname == "S.Wheel.Bk.R":
			wheels[3] = node as Node3D

	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		mi.visible = true
		if "_Body_" in nname:
			mi.material_override = paint_mat
		elif "_Glass_" in nname:
			mi.material_override = glass_mat
		elif "_Head light_" in nname:
			mi.material_override = hl_mat
		elif "_Tail light" in nname:
			mi.material_override = tl_mat
		elif "_Tire" in nname:
			mi.material_override = tire_mat
		elif "_Rim" in nname:
			mi.material_override = rim_mat
		elif "_Disk_" in nname:
			mi.material_override = rotor_mat
		elif "_Caliper_" in nname:
			mi.material_override = caliper_mat

	for ch in node.get_children():
		_apply_recursive(ch, paint_mat, glass_mat, hl_mat, tl_mat, tire_mat, rim_mat, rotor_mat, caliper_mat, wheels)
