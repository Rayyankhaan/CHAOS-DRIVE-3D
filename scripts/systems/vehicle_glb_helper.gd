class_name VehicleGlbHelper
extends RefCounted

## Reusable GLB loader, normalizer, and wheel/material binder for
## Stage 9A mobile-ready GLB vehicles (apex_blue, rough_rider, monster_torque, street_mini, thunder_x, titan_suv).

const GLB_SPECS: Dictionary = {
	"apex_blue": {"path": "res://cars_optimized/2027_nissan_z_performance.glb", "length": 4.40},
	"street_mini": {"path": "res://cars/super_car.glb", "length": 3.90},
	"aero_sprint": {"path": "res://cars/mclaren_spider.glb", "length": 4.60},
	"titan_suv": {"path": "res://cars/tesla_model_y_performance_20202024.glb", "length": 4.60},
	"thunder_x": {"path": "res://cars/2020_dodge_challenger_srt_super_stock.glb", "length": 4.75},
	"shadow_zx": {"path": "res://cars/2022_lamborghini_huracan_super_trofeo_evo2_carb.glb", "length": 4.65},
	"rough_rider": {"path": "res://cars/2007_jeep_wrangler_rubicon.glb", "length": 4.66},
	"inferno_x": {"path": "res://cars/2026_ferrari_849_testarossa.glb", "length": 4.65},
	"vortex_gt": {"path": "res://cars/czinger_21c_v_max_2023__www.vecarz.com.glb", "length": 4.65},
	"phantom_rs": {"path": "res://cars/2022_bugatti_chiron_super_sport.glb", "length": 4.70},
	"monster_torque": {"path": "res://cars/monster_car_-_burnout_revenge.glb", "length": 4.82},
}


static func has_glb(vehicle_id: String) -> bool:
	return GLB_SPECS.has(vehicle_id)


static func attach_or_update(
		parent_node: Node3D,
		cache_dict: Dictionary,
		vehicle_id: String
) -> Dictionary:
	for k in cache_dict:
		var old_n: Node3D = cache_dict[k] as Node3D
		if old_n != null:
			old_n.visible = false

	if not GLB_SPECS.has(vehicle_id):
		return {}

	var spec: Dictionary = GLB_SPECS[vehicle_id]
	var root: Node3D = cache_dict.get(vehicle_id, null) as Node3D
	if root == null:
		var packed: PackedScene = load(str(spec["path"])) as PackedScene
		if packed == null:
			return {}
		root = packed.instantiate() as Node3D
		if root == null:
			return {}
		root.name = "Glb_%s" % vehicle_id
		parent_node.add_child(root)
		_normalize_transform(root, float(spec["length"]))
		cache_dict[vehicle_id] = root

	root.visible = true
	var wheels: Array[Node3D] = []
	_collect_wheels(root, wheels)
	return {"root": root, "wheels": wheels}


static func _normalize_transform(root: Node3D, target_length_m: float) -> void:
	var raw_aabb: AABB = _compute_local_aabb(root, Transform3D.IDENTITY)
	if raw_aabb.size.length_squared() < 0.001:
		return

	if raw_aabb.size.y > raw_aabb.size.z and raw_aabb.size.y > raw_aabb.size.x:
		root.rotation_degrees = Vector3(-90.0, 180.0, 0.0)
	elif raw_aabb.size.x > raw_aabb.size.z:
		root.rotation_degrees = Vector3(0.0, 90.0, 0.0)
	else:
		root.rotation_degrees = Vector3(0.0, 180.0, 0.0)

	var rot_aabb: AABB = _compute_local_aabb(root, Transform3D(root.basis, Vector3.ZERO))
	var s: float = target_length_m / maxf(0.0001, rot_aabb.size.z)
	root.scale = Vector3(s, s, s)

	var final_aabb: AABB = _compute_local_aabb(root, Transform3D(root.basis, Vector3.ZERO))
	var cx: float = final_aabb.position.x + final_aabb.size.x * 0.5
	var cz: float = final_aabb.position.z + final_aabb.size.z * 0.5
	root.position = Vector3(-cx, -final_aabb.position.y, -cz)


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


static func _collect_wheels(node: Node, wheels: Array[Node3D]) -> void:
	if node is Node3D:
		var lname: String = node.name.to_lower()
		if ("wheel" in lname or "tire" in lname) and not ("brake" in lname or "caliper" in lname or "arch" in lname):
			if node is MeshInstance3D or node.get_child_count() > 0:
				wheels.append(node as Node3D)
				return
	for ch in node.get_children():
		_collect_wheels(ch, wheels)